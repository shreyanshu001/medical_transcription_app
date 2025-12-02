import 'dart:async';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class RecordingService {
  static const platform = MethodChannel('com.medicalscribe/recording');
  Timer? _chunkTimer;

  final List<int> _audioBuffer = [];
  final int _sampleRate = 44100;
  final int _chunkDurationMs = 1000;
  late String _recordingPath;

  bool _isRecording = false;
  bool _isPaused = false;

  Function(Uint8List chunk)? onChunkReady;
  Function(RecordingException error)? onError;

  Future<bool> initialize() async {
    try {
      try {
        final result = await platform.invokeMethod<bool>(
          'checkMicrophonePermission',
        );
        if (result == false) {
          onError?.call(RecordingException('Microphone permission denied'));
          return false;
        }
      } catch (e) {
        print('Platform method failed, will request permission at runtime');
      }

      final tempDir = await getTemporaryDirectory();
      _recordingPath =
          '${tempDir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.wav';
      return true;
    } catch (e) {
      onError?.call(RecordingException('Initialization failed: $e'));
      return false;
    }
  }

  Future<void> startRecording() async {
    try {
      if (_isRecording) return;

      _audioBuffer.clear();
      _isRecording = true;
      _isPaused = false;

      await platform.invokeMethod('startRecording', {
        'outputPath': _recordingPath,
        'sampleRate': _sampleRate,
      });

      _startChunkTimer();
    } catch (e) {
      _isRecording = false;
      onError?.call(RecordingException('Failed to start recording: $e'));
    }
  }

  void _startChunkTimer() {
    _chunkTimer = Timer.periodic(Duration(milliseconds: _chunkDurationMs), (
      _,
    ) async {
      if (!_isPaused && _isRecording) {
        try {
          final chunk = await platform.invokeMethod<Uint8List>('getAudioChunk');
          if (chunk != null && chunk.isNotEmpty) {
            _audioBuffer.addAll(chunk);
            _processChunk();
          }
        } catch (e) {
          print('Error getting audio chunk: $e');
        }
      }
    });
  }

  void _processChunk() {
    if (_audioBuffer.isNotEmpty) {
      final chunkData = Uint8List.fromList(_audioBuffer);
      _audioBuffer.clear();
      onChunkReady?.call(chunkData);
    }
  }

  Future<void> pauseRecording() async {
    if (_isRecording && !_isPaused) {
      _isPaused = true;
      try {
        await platform.invokeMethod('pauseRecording');
      } catch (e) {
        onError?.call(RecordingException('Failed to pause: $e'));
      }
    }
  }

  Future<void> resumeRecording() async {
    if (_isRecording && _isPaused) {
      _isPaused = false;
      try {
        await platform.invokeMethod('resumeRecording');
      } catch (e) {
        onError?.call(RecordingException('Failed to resume: $e'));
      }
    }
  }

  Future<void> stopRecording() async {
    if (!_isRecording) return;

    _chunkTimer?.cancel();
    _isRecording = false;
    _isPaused = false;

    try {
      _processChunk();
      await platform.invokeMethod('stopRecording');
    } catch (e) {
      onError?.call(RecordingException('Failed to stop recording: $e'));
    }
  }

  Future<void> dispose() async {
    _chunkTimer?.cancel();
    await stopRecording();
  }

  bool isRecording() => _isRecording;
  bool isPaused() => _isPaused;
  int getBufferSize() => _audioBuffer.length;
}

class RecordingException implements Exception {
  final String message;
  RecordingException(this.message);

  @override
  String toString() => 'RecordingException: $message';
}
