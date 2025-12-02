import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:medical_transcription_app/providers/playback_provider.dart';
import 'package:medical_transcription_app/services/playback_service.dart';
import 'package:medical_transcription_app/services/api_service.dart';
import 'package:medical_transcription_app/services/auth_service.dart';

class PlaybackScreen extends StatefulWidget {
  final String sessionId;
  final String patientName;

  const PlaybackScreen({
    required this.sessionId,
    required this.patientName,
    Key? key,
  }) : super(key: key);

  @override
  State<PlaybackScreen> createState() => _PlaybackScreenState();
}

class _PlaybackScreenState extends State<PlaybackScreen> {
  late PlaybackProvider _playbackProvider;

  @override
  void initState() {
    super.initState();
    final authService = AuthService();
    final apiService = ApiService(authService: authService);
    final playbackService = PlaybackService();
    
    _playbackProvider = PlaybackProvider(
      playbackService: playbackService,
      apiService: apiService,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playbackProvider.loadSession(widget.sessionId, 'http://10.0.2.2:5000');
    });
  }

  @override
  void dispose() {
    _playbackProvider.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _playbackProvider,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Playback - ${widget.patientName}'),
          backgroundColor: Colors.blue,
        ),
        body: Consumer<PlaybackProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading recording...'),
                  ],
                ),
              );
            }

            if (provider.error != null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(
                      'Error: ${provider.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.blue.shade100,
                    ),
                    padding: const EdgeInsets.all(32),
                    child: Icon(
                      Icons.music_note,
                      size: 64,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Recording Duration',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    _formatDuration(provider.duration),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 24),
                  Slider(
                    value: provider.position.inSeconds.toDouble(),
                    max: provider.duration.inSeconds.toDouble(),
                    onChanged: (value) {
                      provider.seek(Duration(seconds: value.toInt()));
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_formatDuration(provider.position)),
                        Text(_formatDuration(provider.duration)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FloatingActionButton(
                        onPressed: provider.isPlaying
                            ? () => provider.pause()
                            : () => provider.play(),
                        child: Icon(
                          provider.isPlaying ? Icons.pause : Icons.play_arrow,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
