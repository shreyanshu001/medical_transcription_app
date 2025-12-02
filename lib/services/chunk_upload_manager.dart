import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'api_service.dart';
import 'chunk_persistence_service.dart';

class PendingChunk {
  final int chunkIndex;
  final Uint8List data;
  int retryCount = 0;
  String? presignedUrl;
  String? filename;

  PendingChunk({
    required this.chunkIndex,
    required this.data,
  });

  String getChecksum() {
    return sha256.convert(data).toString();
  }
}

class ChunkUploadManager {
  final ApiService apiService;
  final String sessionId;

  late Queue<PendingChunk> _pendingChunks;
  late Map<int, String> _successfulChunks;
  late ChunkPersistenceService _persistenceService;

  int _currentChunkIndex = 0;
  bool _isUploading = false;
  int _maxRetries = 3;

  Function(int chunkIndex, String filename)? onChunkUploaded;
  Function(int chunkIndex, String error)? onChunkError;
  Function(int totalPending)? onPendingChunksChanged;

  ChunkUploadManager({
    required this.apiService,
    required this.sessionId,
  }) {
    _pendingChunks = Queue();
    _successfulChunks = {};
  }

  Future<void> initialize() async {
    try {
      _persistenceService = ChunkPersistenceService(sessionId: sessionId);
      await _persistenceService.initialize();

      final uploadedChunksResponse =
          await apiService.getUploadedChunks(sessionId);

      if (uploadedChunksResponse.containsKey('uploadedChunks')) {
        final chunks = uploadedChunksResponse['uploadedChunks'] as List;
        for (var chunk in chunks) {
          if (chunk is int) {
            _successfulChunks[chunk] = 'success';
            await _persistenceService.deleteChunk(chunk);
          }
        }
      }

      final pendingIndices = await _persistenceService.getPendingChunkIndices();
      for (var index in pendingIndices) {
        if (!_successfulChunks.containsKey(index)) {
          final data = await _persistenceService.loadChunk(index);
          if (data != null) {
            final chunk = PendingChunk(
              chunkIndex: index,
              data: data,
            );
            _pendingChunks.add(chunk);
          }
        }
      }
    } catch (e) {
      print('Error initializing upload manager: $e');
    }
  }

  void addChunk(Uint8List audioData) {
    final chunk = PendingChunk(
      chunkIndex: _currentChunkIndex,
      data: audioData,
    );
    _pendingChunks.add(chunk);
    
    _persistenceService.saveChunk(_currentChunkIndex, audioData);
    
    _currentChunkIndex++;
    onPendingChunksChanged?.call(_pendingChunks.length);
    _processQueue();
  }

  Future<void> _processQueue() async {
    if (_isUploading || _pendingChunks.isEmpty) return;

    _isUploading = true;

    while (_pendingChunks.isNotEmpty) {
      final chunk = _pendingChunks.first;

      if (_successfulChunks.containsKey(chunk.chunkIndex)) {
        _pendingChunks.removeFirst();
        onPendingChunksChanged?.call(_pendingChunks.length);
        continue;
      }

      if (chunk.retryCount >= _maxRetries) {
        _pendingChunks.removeFirst();
        onChunkError?.call(chunk.chunkIndex, 'Max retries exceeded');
        onPendingChunksChanged?.call(_pendingChunks.length);
        continue;
      }

      final success = await _uploadChunk(chunk);

      if (success) {
        _successfulChunks[chunk.chunkIndex] = 'success';
        _pendingChunks.removeFirst();
        onChunkUploaded?.call(chunk.chunkIndex, chunk.filename ?? '');
        onPendingChunksChanged?.call(_pendingChunks.length);
      } else {
        chunk.retryCount++;
        await Future.delayed(Duration(milliseconds: 500 * chunk.retryCount));
      }
    }

    _isUploading = false;
  }

  Future<bool> _uploadChunk(PendingChunk chunk) async {
    try {
      final filename = '${sessionId}_${chunk.chunkIndex}.pcm';

      final presignedResponse = await apiService.getPresignedUrl(sessionId, chunk.chunkIndex);
      final presignedUrl = presignedResponse['presignedUrl'] as String;

      chunk.presignedUrl = presignedUrl;
      chunk.filename = filename;

      await apiService.uploadChunk(presignedUrl, chunk.data.toList());

      await apiService.notifyChunkUploaded(
        sessionId,
        chunk.chunkIndex,
        chunk.getChecksum(),
      );

      await _persistenceService.deleteChunk(chunk.chunkIndex);

      return true;
    } catch (e) {
      print('Error uploading chunk ${chunk.chunkIndex}: $e');
      return false;
    }
  }

  Future<void> resumeFailedUploads() async {
    await initialize();
    _processQueue();
  }

  Map<int, String> getSuccessfulChunks() => _successfulChunks;
  int getPendingChunksCount() => _pendingChunks.length;
  int getTotalChunksUploaded() => _successfulChunks.length;
}

class Queue<T> {
  final List<T> _items = [];

  void add(T item) => _items.add(item);
  T get first => _items.first;
  void removeFirst() => _items.removeAt(0);
  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;
  int get length => _items.length;
}
