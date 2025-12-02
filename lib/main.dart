import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:medical_transcription_app/providers/auth_provider.dart';
import 'package:medical_transcription_app/providers/theme_provider.dart';
import 'package:medical_transcription_app/providers/language_provider.dart';
import 'package:medical_transcription_app/providers/recording_provider.dart';
import 'package:medical_transcription_app/services/auth_service.dart';
import 'package:medical_transcription_app/services/api_service.dart';
import 'package:medical_transcription_app/services/recording_service.dart';
import 'package:medical_transcription_app/services/call_handler_service.dart';
import 'package:medical_transcription_app/screens/login_screen.dart';
import 'package:medical_transcription_app/screens/home_screen.dart';
import 'package:medical_transcription_app/screens/recording_screen.dart';
import 'package:medical_transcription_app/screens/playback_screen.dart';
import 'package:medical_transcription_app/screens/sessions_screen.dart';
import 'package:medical_transcription_app/models/models.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AuthService _authService;
  late final ThemeProvider _themeProvider;
  late final LanguageProvider _languageProvider;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _themeProvider = ThemeProvider();
    _languageProvider = LanguageProvider();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await _themeProvider.loadTheme();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _themeProvider),
        ChangeNotifierProvider.value(value: _languageProvider),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService: _authService),
        ),
        ChangeNotifierProvider(
          create: (context) {
            final provider = RecordingProvider(
              recordingService: RecordingService(),
              apiService: ApiService(authService: _authService),
              callHandlerService: CallHandlerService(),
            );
            provider.initialize();
            return provider;
          },
        ),
      ],
      child: Consumer2<ThemeProvider, LanguageProvider>(
        builder: (context, themeProvider, languageProvider, _) {
          return MaterialApp(
            title: 'Medical Scribe',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.blue,
                brightness: Brightness.light,
              ),
              useMaterial3: true,
            ),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: Colors.blue,
                brightness: Brightness.dark,
              ),
              useMaterial3: true,
            ),
            themeMode: themeProvider.themeMode,
            locale: languageProvider.locale,
            supportedLocales: const [
              Locale('en'),
              Locale('hi'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Consumer<AuthProvider>(
              builder: (context, authProvider, _) {
                if (!authProvider.initialized) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    authProvider.checkAuthentication();
                  });
                }
                
                if (!authProvider.initialized) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                return authProvider.isAuthenticated
                    ? const HomeScreen()
                    : const LoginScreen();
              },
            ),
            routes: {
              '/login': (context) => const LoginScreen(),
              '/home': (context) => const HomeScreen(),
              '/sessions': (context) => const SessionsScreen(),
              '/recording': (context) {
                final patient =
                    ModalRoute.of(context)?.settings.arguments as Patient?;
                return patient != null
                    ? RecordingScreen(patient: patient)
                    : const LoginScreen();
              },
              '/playback': (context) {
                final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
                return args != null
                    ? PlaybackScreen(
                        sessionId: args['sessionId'] as String,
                        patientName: args['patientName'] as String,
                      )
                    : const LoginScreen();
              },
            },
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _themeProvider.dispose();
    _languageProvider.dispose();
    super.dispose();
  }
}
