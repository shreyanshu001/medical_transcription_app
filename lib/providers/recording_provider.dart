import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:medical_transcription_app/services/recording_service.dart';
import 'package:medical_transcription_app/services/chunk_upload_manager.dart';
import 'package:medical_transcription_app/services/call_handler_service.dart';
import 'package:medical_transcription_app/services/api_service.dart';

class RecordingProvider with ChangeNotifier {
  final RecordingService recordingService;
  final ApiService apiService;
  final CallHandlerService callHandlerService;

  ChunkUploadManager? _uploadManager;
  String _currentSessionId = '';
  Timer? _timerUpdates;

  bool _isRecording = false;
  bool _isPaused = false;
  bool _isCallActive = false;
  int _elapsedSeconds = 0;
  int _pendingChunks = 0;
  int _uploadedChunks = 0;

  bool get isRecording => _isRecording;
  bool get isPaused => _isPaused;
  bool get isCallActive => _isCallActive;
  int get elapsedSeconds => _elapsedSeconds;
  int get pendingChunks => _pendingChunks;
  int get uploadedChunks => _uploadedChunks;
  String get currentSessionId => _currentSessionId;

  RecordingProvider({
    required this.recordingService,
    required this.apiService,
    required this.callHandlerService,
  });

  Future<void> initialize() async {
    final initialized = await recordingService.initialize();
    if (initialized) {
      _setupRecordingCallbacks();
      _setupCallHandling();
    }
  }

  void _setupRecordingCallbacks() {
    recordingService.onChunkReady = (Uint8List chunk) {
      if (_uploadManager != null && !_isPaused) {
        _uploadManager!.addChunk(chunk);
      }
    };

    recordingService.onError = (RecordingException error) {
      print('Recording error: $error');
    };
  }

  void _setupCallHandling() {
    callHandlerService.onCallStateChanged = (CallState state) {
      switch (state) {
        case CallState.incoming:
        case CallState.outgoing:
        case CallState.connected:
          _onCallStarted();
          break;
        case CallState.disconnected:
          _onCallEnded();
          break;
      }
    };
  }

  Future<void> startRecording(String sessionId, String userId, String patientId) async {
    try {
      _currentSessionId = sessionId;
      _isRecording = true;
      _isPaused = false;
      _elapsedSeconds = 0;
      notifyListeners();

      _uploadManager = ChunkUploadManager(
        apiService: apiService,
        sessionId: sessionId,
      );

      await _uploadManager!.initialize();

      _uploadManager!.onPendingChunksChanged = (count) {
        _pendingChunks = count;
        Future.microtask(() => notifyListeners());
      };

      _uploadManager!.onChunkUploaded = (index, filename) {
        _uploadedChunks++;
        Future.microtask(() => notifyListeners());
      };

      await recordingService.startRecording();
      await callHandlerService.startMonitoring();

      _startTimerUpdates();
    } catch (e) {
      _isRecording = false;
      print('Error starting recording: $e');
      notifyListeners();
    }
  }

  void _startTimerUpdates() {
    _timerUpdates?.cancel();
    _timerUpdates = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isRecording && !_isPaused) {
        _elapsedSeconds++;
        Future.microtask(() => notifyListeners());
      }
    });
  }

  Future<void> stopRecording() async {
    try {
      _isRecording = false;
      _isPaused = false;
      _timerUpdates?.cancel();
      _timerUpdates = null;
      
      await recordingService.stopRecording();
      await callHandlerService.stopMonitoring();

      if (_uploadManager != null) {
        await _uploadManager!.resumeFailedUploads();

        final totalChunks = _uploadManager!.getTotalChunksUploaded();
        await apiService.finalizeSession(_currentSessionId, totalChunks);
      }

      notifyListeners();
    } catch (e) {
      print('Error stopping recording: $e');
    }
  }

  void _onCallStarted() {
    if (_isRecording && !_isPaused) {
      _pauseRecording();
      _isCallActive = true;
      Future.microtask(() => notifyListeners());
    }
  }

  void _onCallEnded() {
    if (_isRecording && _isPaused && _isCallActive) {
      _resumeRecording();
      _isCallActive = false;
      Future.microtask(() => notifyListeners());
    }
  }

  Future<void> pauseRecording() async {
    await _pauseRecording();
  }

  Future<void> _pauseRecording() async {
    if (!_isPaused && _isRecording) {
      _isPaused = true;
      await recordingService.pauseRecording();
      notifyListeners();
    }
  }

  Future<void> resumeRecording() async {
    await _resumeRecording();
  }

  Future<void> _resumeRecording() async {
    if (_isPaused && _isRecording) {
      _isPaused = false;
      await recordingService.resumeRecording();
      notifyListeners();
    }
  }

  @override
  Future<void> dispose() async {
    _timerUpdates?.cancel();
    _timerUpdates = null;
    await stopRecording();
    await recordingService.dispose();
    await callHandlerService.dispose();
    super.dispose();
  }
}
