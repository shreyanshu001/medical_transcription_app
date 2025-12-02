import 'package:flutter/material.dart';
import 'package:medical_transcription_app/services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService authService;

  bool _isAuthenticated = false;
  String? _userId;
  String? _token;
  String? _error;
  bool _isLoading = false;
  bool _initialized = false;

  AuthProvider({required this.authService});

  bool get isAuthenticated => _isAuthenticated;
  String? get userId => _userId;
  String? get token => _token;
  String? get error => _error;
  bool get isLoading => _isLoading;
  bool get initialized => _initialized;

  Future<void> checkAuthentication() async {
    if (_initialized) return;
    
    _isLoading = true;
    _initialized = true;

    final token = await authService.getToken();
    final userId = await authService.getUserId();

    _isAuthenticated = token != null && userId != null;
    _token = token;
    _userId = userId;

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final success = await authService.authenticate(userId);
      if (success) {
        _isAuthenticated = true;
        _userId = userId;
        _token = await authService.getToken();
        _error = null;
      } else {
        _error = 'Authentication failed';
      }
    } catch (e) {
      _error = 'Error: $e';
    }

    _isLoading = false;
    notifyListeners();
    return _isAuthenticated;
  }

  Future<void> logout() async {
    await authService.logout();
    _isAuthenticated = false;
    _userId = null;
    _token = null;
    notifyListeners();
  }
}
