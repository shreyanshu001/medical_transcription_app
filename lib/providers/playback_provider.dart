import 'package:flutter/material.dart';
import 'package:medical_transcription_app/services/playback_service.dart';
import 'package:medical_transcription_app/services/api_service.dart';

class PlaybackProvider with ChangeNotifier {
  final PlaybackService playbackService;
  final ApiService apiService;

  bool _isLoading = false;
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  String? _error;

  bool get isLoading => _isLoading;
  bool get isPlaying => _isPlaying;
  Duration get duration => _duration;
  Duration get position => _position;
  String? get error => _error;

  PlaybackProvider({
    required this.playbackService,
    required this.apiService,
  }) {
    _setupListeners();
  }

  void _setupListeners() {
    playbackService.player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      Future.microtask(() => notifyListeners());
    });

    playbackService.player.durationStream.listen((duration) {
      _duration = duration ?? Duration.zero;
      Future.microtask(() => notifyListeners());
    });

    playbackService.player.positionStream.listen((position) {
      _position = position;
      Future.microtask(() => notifyListeners());
    });
  }

  Future<void> loadSession(String sessionId, String backendUrl) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await playbackService.downloadAndPlaySession(
        sessionId,
        await apiService.getToken(),
        backendUrl,
      );
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load session: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> play() async {
    await playbackService.play();
  }

  Future<void> pause() async {
    await playbackService.pause();
  }

  Future<void> seek(Duration position) async {
    await playbackService.seek(position);
  }

  @override
  void dispose() {
    playbackService.dispose();
    super.dispose();
  }
}
