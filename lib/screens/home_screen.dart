import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:medical_transcription_app/providers/auth_provider.dart';
import 'package:medical_transcription_app/providers/theme_provider.dart';
import 'package:medical_transcription_app/providers/language_provider.dart';
import 'package:medical_transcription_app/l10n/app_strings.dart';
import 'package:medical_transcription_app/models/models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late List<Patient> _patients = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    setState(() => _isLoading = true);
    try {
      final userId = context.read<AuthProvider>().userId;
      if (userId != null) {
        await Future.delayed(const Duration(milliseconds: 500));
        _patients = [
          Patient(
            id: 'p1',
            userId: userId,
            name: 'Ravi Kumar',
            meta: {'age': 34},
          ),
          Patient(
            id: 'p2',
            userId: userId,
            name: 'Priya Singh',
            meta: {'age': 28},
          ),
        ];
      }
    } catch (e) {
      print('Error loading patients: $e');
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get(context, 'patients')),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'View Recordings',
            onPressed: () => Navigator.pushNamed(context, '/sessions'),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showSettingsMenu(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _handleLogout(context),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _patients.isEmpty
              ? Center(
                  child: Text(AppStrings.get(context, 'no_permission')),
                )
              : ListView.builder(
                  itemCount: _patients.length,
                  itemBuilder: (context, index) {
                    final patient = _patients[index];
                    return PatientCard(
                      patient: patient,
                      onTap: () => _navigateToRecording(patient),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddPatientDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _navigateToRecording(Patient patient) {
    Navigator.of(context).pushNamed(
      '/recording',
      arguments: patient,
    );
  }

  void _showSettingsMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppStrings.get(context, 'theme'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildThemeButton(context, 'light', Icons.light_mode),
                _buildThemeButton(context, 'dark', Icons.dark_mode),
                _buildThemeButton(context, 'system', Icons.brightness_auto),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              AppStrings.get(context, 'language'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildLanguageButton(context, 'en', 'English'),
                _buildLanguageButton(context, 'hi', 'हिंदी'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeButton(BuildContext context, String mode, IconData icon) {
    final themeProvider = context.read<ThemeProvider>();
    return ElevatedButton.icon(
      onPressed: () {
        if (mode == 'light') themeProvider.setLightMode();
        if (mode == 'dark') themeProvider.setDarkMode(true);
        if (mode == 'system') themeProvider.setSystemTheme();
        Navigator.pop(context);
      },
      icon: Icon(icon),
      label: Text(mode.toUpperCase()),
    );
  }

  Widget _buildLanguageButton(BuildContext context, String code, String label) {
    return ElevatedButton(
      onPressed: () {
        context.read<LanguageProvider>().setLanguage(code);
        Navigator.pop(context);
        setState(() {});
      },
      child: Text(label),
    );
  }

  void _showAddPatientDialog(BuildContext context) {
    final nameController = TextEditingController();
    final ageController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.get(context, 'add_patient')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: AppStrings.get(context, 'patient_name'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ageController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: AppStrings.get(context, 'patient_age'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.get(context, 'cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final newPatient = Patient(
                id: 'p${_patients.length + 1}',
                userId: context.read<AuthProvider>().userId ?? '',
                name: nameController.text,
                meta: {'age': int.tryParse(ageController.text) ?? 0},
              );
              setState(() => _patients.add(newPatient));
              Navigator.pop(context);
            },
            child: Text(AppStrings.get(context, 'ok')),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.get(context, 'logout')),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppStrings.get(context, 'cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppStrings.get(context, 'ok')),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    }
  }
}

class PatientCard extends StatelessWidget {
  final Patient patient;
  final VoidCallback onTap;

  const PatientCard({
    Key? key,
    required this.patient,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final age = patient.meta['age'] ?? 'N/A';
    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        leading: const Icon(Icons.person),
        title: Text(patient.name),
        subtitle: Text('Age: $age'),
        trailing: const Icon(Icons.arrow_forward),
        onTap: onTap,
      ),
    );
  }
}
