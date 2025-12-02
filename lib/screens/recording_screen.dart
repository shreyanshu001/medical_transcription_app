import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:medical_transcription_app/providers/recording_provider.dart';
import 'package:medical_transcription_app/providers/auth_provider.dart';
import 'package:medical_transcription_app/l10n/app_strings.dart';
import 'package:medical_transcription_app/models/models.dart';
import 'package:uuid/uuid.dart';
import 'package:vibration/vibration.dart';

class RecordingScreen extends StatefulWidget {
  final Patient patient;

  const RecordingScreen({Key? key, required this.patient}) : super(key: key);

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen> {
  late RecordingProvider _recordingProvider;
  String _sessionId = '';
  double _gainLevel = 1.0;

  @override
  void initState() {
    super.initState();
    _recordingProvider = context.read<RecordingProvider>();
    _sessionId = const Uuid().v4();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (context.read<RecordingProvider>().isRecording) {
          return await _showExitConfirmation(context) ?? false;
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.patient.name),
          automaticallyImplyLeading: !context.watch<RecordingProvider>().isRecording,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildPatientInfo(),
              const SizedBox(height: 48),
              _buildRecordingStatus(),
              const SizedBox(height: 32),
              _buildMicrophoneLevel(),
              const SizedBox(height: 32),
              _buildGainControl(),
              const SizedBox(height: 32),
              _buildTimerDisplay(),
              const SizedBox(height: 32),
              _buildChunkStatus(),
              const SizedBox(height: 48),
              _buildRecordingControls(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPatientInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.person, size: 40),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.patient.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Age: ${widget.patient.meta['age'] ?? "N/A"}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingStatus() {
    return Consumer<RecordingProvider>(
      builder: (context, provider, _) {
        String status = 'Ready';
        Color statusColor = Colors.blue;

        if (provider.isCallActive) {
          status = AppStrings.get(context, 'on_call');
          statusColor = Colors.orange;
        } else if (provider.isPaused) {
          status = AppStrings.get(context, 'paused');
          statusColor = Colors.yellow;
        } else if (provider.isRecording) {
          status = AppStrings.get(context, 'recording');
          statusColor = Colors.red;
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.2),
            border: Border.all(color: statusColor, width: 2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                status,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
              if (provider.isRecording)
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                )
            ],
          ),
        );
      },
    );
  }

  Widget _buildMicrophoneLevel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.get(context, 'microphone_level'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: 0.65,
            minHeight: 24,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(
              _getLevelColor(0.65),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Low', style: Theme.of(context).textTheme.bodySmall),
              Text('65%', style: Theme.of(context).textTheme.bodySmall),
              Text('High', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGainControl() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.get(context, 'gain_control'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(Icons.volume_down, size: 20),
            Expanded(
              child: Slider(
                value: _gainLevel,
                min: 0.5,
                max: 2.0,
                divisions: 3,
                label: '${(_gainLevel * 100).toStringAsFixed(0)}%',
                onChanged: (value) {
                  setState(() => _gainLevel = value);
                  Vibration.vibrate(duration: 10);
                },
              ),
            ),
            Icon(Icons.volume_up, size: 20),
            const SizedBox(width: 12),
            Text('${(_gainLevel * 100).toStringAsFixed(0)}%'),
          ],
        ),
      ],
    );
  }

  Widget _buildTimerDisplay() {
    return Consumer<RecordingProvider>(
      builder: (context, provider, _) {
        final minutes = provider.elapsedSeconds ~/ 60;
        final seconds = provider.elapsedSeconds % 60;
        final timeStr = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                AppStrings.get(context, 'duration'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                timeStr,
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChunkStatus() {
    return Consumer<RecordingProvider>(
      builder: (context, provider, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Column(
              children: [
                Text(
                  AppStrings.get(context, 'pending_chunks'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${provider.pendingChunks}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
            Column(
              children: [
                Text(
                  AppStrings.get(context, 'uploaded_chunks'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${provider.uploadedChunks}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecordingControls() {
    return Consumer<RecordingProvider>(
      builder: (context, provider, _) {
        return Column(
          children: [
            if (!provider.isRecording)
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => _startRecording(context),
                  icon: const Icon(Icons.mic),
                  label: Text(AppStrings.get(context, 'start_recording')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              )
            else ...[
              if (!provider.isPaused)
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () => _pauseRecording(context),
                    icon: const Icon(Icons.pause),
                    label: Text(AppStrings.get(context, 'pause_recording')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () => _resumeRecording(context),
                    icon: const Icon(Icons.play_arrow),
                    label: Text(AppStrings.get(context, 'resume_recording')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => _stopRecording(context),
                  icon: const Icon(Icons.stop),
                  label: Text(AppStrings.get(context, 'stop_recording')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _startRecording(BuildContext context) async {
    final userId = context.read<AuthProvider>().userId ?? '';
    try {
      await _recordingProvider.startRecording(
        _sessionId,
        userId,
        widget.patient.id,
      );
      await Vibration.vibrate(duration: 100);
    } catch (e) {
      _showError(context, 'Failed to start recording: $e');
    }
  }

  Future<void> _pauseRecording(BuildContext context) async {
    try {
      await _recordingProvider.pauseRecording();
      await Vibration.vibrate(duration: 50);
    } catch (e) {
      _showError(context, 'Failed to pause: $e');
    }
  }

  Future<void> _resumeRecording(BuildContext context) async {
    try {
      await _recordingProvider.resumeRecording();
      await Vibration.vibrate(duration: 50);
    } catch (e) {
      _showError(context, 'Failed to resume: $e');
    }
  }

  Future<void> _stopRecording(BuildContext context) async {
    try {
      await _recordingProvider.stopRecording();
      await Vibration.vibrate(duration: 200);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.get(context, 'recording_stopped'))),
        );
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) Navigator.pop(context);
        });
      }
    } catch (e) {
      _showError(context, 'Error stopping recording: $e');
    }
  }

  Future<bool?> _showExitConfirmation(BuildContext context) {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recording in Progress'),
        content: const Text('Stop recording before leaving?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.get(context, 'cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              _recordingProvider.stopRecording();
              Navigator.pop(context, true);
            },
            child: const Text('Stop and Exit'),
          ),
        ],
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Color _getLevelColor(double level) {
    if (level < 0.33) return Colors.green;
    if (level < 0.66) return Colors.yellow;
    return Colors.red;
  }
}
