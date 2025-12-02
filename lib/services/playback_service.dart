import 'package:just_audio/just_audio.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

class PlaybackService {
  late AudioPlayer _audioPlayer;
  String? _currentSessionId;
  
  PlaybackService() {
    _audioPlayer = AudioPlayer();
  }

  AudioPlayer get player => _audioPlayer;
  String? get currentSessionId => _currentSessionId;

  Future<void> downloadAndPlaySession(String sessionId, String authToken, String backendUrl) async {
    try {
      _currentSessionId = sessionId;
      final tempDir = await getTemporaryDirectory();
      final outputPath = '${tempDir.path}/${sessionId}_merged.pcm';

      final response = await http.get(
        Uri.parse('$backendUrl/v1/session/$sessionId/download-all'),
        headers: {'Authorization': 'Bearer $authToken'},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to download session: ${response.statusCode}');
      }

      final file = File(outputPath);
      await file.writeAsBytes(response.bodyBytes);

      await _audioPlayer.setFilePath(outputPath);
    } catch (e) {
      print('Error downloading/playing session: $e');
      rethrow;
    }
  }

  Future<void> downloadChunk(String filename, String authToken, String backendUrl) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final outputPath = '${tempDir.path}/$filename';

      final response = await http.get(
        Uri.parse('$backendUrl/v1/download/$filename'),
        headers: {'Authorization': 'Bearer $authToken'},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to download chunk: ${response.statusCode}');
      }

      final file = File(outputPath);
      await file.writeAsBytes(response.bodyBytes);

      await _audioPlayer.setFilePath(outputPath);
    } catch (e) {
      print('Error downloading chunk: $e');
      rethrow;
    }
  }

  Future<void> play() async {
    await _audioPlayer.play();
  }

  Future<void> pause() async {
    await _audioPlayer.pause();
  }

  Future<void> stop() async {
    await _audioPlayer.stop();
  }

  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }

  void dispose() {
    _audioPlayer.dispose();
  }
}
