import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:medical_transcription_app/providers/auth_provider.dart';
import 'package:medical_transcription_app/services/api_service.dart';
import 'package:medical_transcription_app/services/auth_service.dart';
import 'package:intl/intl.dart';

class SessionsScreen extends StatefulWidget {
  const SessionsScreen({Key? key}) : super(key: key);

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  late ApiService _apiService;
  List<Map<String, dynamic>> _sessions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final authService = AuthService();
    _apiService = ApiService(authService: authService);
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final userId = context.read<AuthProvider>().userId;
      if (userId == null) throw Exception('User not authenticated');

      final sessions = await _apiService.getSessions(userId);
      setState(() {
        _sessions = List<Map<String, dynamic>>.from(sessions);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load sessions: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Previous Recordings'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(_error!),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _loadSessions,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _sessions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.mic_none, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text('No recordings yet'),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _sessions.length,
                      itemBuilder: (context, index) {
                        final session = _sessions[index];
                        return _buildSessionCard(context, session);
                      },
                    ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadSessions,
        tooltip: 'Refresh',
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildSessionCard(BuildContext context, Map<String, dynamic> session) {
    final sessionId = session['id'] as String?;
    final patientId = session['patient_id'] as String?;
    final status = session['status'] as String? ?? 'unknown';
    final totalChunks = session['total_chunks'] as int? ?? 0;
    final createdAt = session['created_at'] as String?;

    DateTime? parsedDate;
    if (createdAt != null) {
      try {
        parsedDate = DateTime.parse(createdAt);
      } catch (e) {
        // Ignore parse errors
      }
    }

    final dateStr = parsedDate != null
        ? DateFormat('MMM dd, yyyy HH:mm').format(parsedDate)
        : 'Unknown date';

    final duration = '${totalChunks}s';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Icon(
          Icons.mic_none,
          color: status == 'completed' ? Colors.green : Colors.orange,
        ),
        title: Text('Patient: $patientId'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(dateStr),
            Text(
              'Duration: $duration',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        trailing: Icon(
          status == 'completed' ? Icons.check_circle : Icons.schedule,
          color: status == 'completed' ? Colors.green : Colors.orange,
        ),
        onTap: sessionId != null
            ? () => _playSession(context, sessionId, patientId ?? 'Unknown')
            : null,
      ),
    );
  }

  void _playSession(BuildContext context, String sessionId, String patientName) {
    Navigator.pushNamed(
      context,
      '/playback',
      arguments: {
        'sessionId': sessionId,
        'patientName': patientName,
      },
    );
  }
}
