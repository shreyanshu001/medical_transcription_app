import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

class ChunkPersistenceService {
  late Directory _chunkDir;
  final String sessionId;

  ChunkPersistenceService({required this.sessionId});

  Future<void> initialize() async {
    final appDir = await getApplicationDocumentsDirectory();
    _chunkDir = Directory('${appDir.path}/chunks/$sessionId');
    if (!_chunkDir.existsSync()) {
      _chunkDir.createSync(recursive: true);
    }
  }

  Future<void> saveChunk(int chunkIndex, Uint8List data) async {
    try {
      final file = File('${_chunkDir.path}/chunk_$chunkIndex.pcm');
      await file.writeAsBytes(data);
    } catch (e) {
      print('Error saving chunk: $e');
    }
  }

  Future<Uint8List?> loadChunk(int chunkIndex) async {
    try {
      final file = File('${_chunkDir.path}/chunk_$chunkIndex.pcm');
      if (file.existsSync()) {
        return await file.readAsBytes();
      }
    } catch (e) {
      print('Error loading chunk: $e');
    }
    return null;
  }

  Future<List<int>> getPendingChunkIndices() async {
    try {
      final files = _chunkDir.listSync();
      final indices = <int>[];
      for (var file in files) {
        if (file is File && file.path.endsWith('.pcm')) {
          final filename = file.path.split('/').last;
          final index = int.tryParse(filename.replaceAll('chunk_', '').replaceAll('.pcm', ''));
          if (index != null) {
            indices.add(index);
          }
        }
      }
      return indices..sort();
    } catch (e) {
      print('Error getting pending chunk indices: $e');
      return [];
    }
  }

  Future<void> deleteChunk(int chunkIndex) async {
    try {
      final file = File('${_chunkDir.path}/chunk_$chunkIndex.pcm');
      if (file.existsSync()) {
        await file.delete();
      }
    } catch (e) {
      print('Error deleting chunk: $e');
    }
  }

  Future<void> clearAllChunks() async {
    try {
      if (_chunkDir.existsSync()) {
        _chunkDir.deleteSync(recursive: true);
      }
    } catch (e) {
      print('Error clearing chunks: $e');
    }
  }

  Future<int> getTotalChunkSize() async {
    try {
      int totalSize = 0;
      final files = _chunkDir.listSync();
      for (var file in files) {
        if (file is File) {
          totalSize += file.lengthSync();
        }
      }
      return totalSize;
    } catch (e) {
      print('Error calculating total size: $e');
      return 0;
    }
  }
}
