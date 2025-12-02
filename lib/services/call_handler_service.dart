import 'package:flutter/services.dart';

class CallHandlerService {
  static const platform = MethodChannel('com.medicalscribe/calls');

  Function(CallState state)? onCallStateChanged;

  Future<void> initialize() async {
    platform.setMethodCallHandler(_handleMethodCall);
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'callStateChanged':
        final stateString = call.arguments as String?;
        if (stateString != null) {
          final state = _parseCallState(stateString);
          onCallStateChanged?.call(state);
        }
        break;
    }
  }

  CallState _parseCallState(String state) {
    switch (state) {
      case 'incoming':
        return CallState.incoming;
      case 'outgoing':
        return CallState.outgoing;
      case 'connected':
        return CallState.connected;
      case 'disconnected':
        return CallState.disconnected;
      default:
        return CallState.disconnected;
    }
  }

  Future<bool> startMonitoring() async {
    try {
      await platform.invokeMethod('startCallMonitoring');
      return true;
    } catch (e) {
      print('Error starting call monitoring: $e');
      return false;
    }
  }

  Future<bool> stopMonitoring() async {
    try {
      await platform.invokeMethod('stopCallMonitoring');
      return true;
    } catch (e) {
      print('Error stopping call monitoring: $e');
      return false;
    }
  }

  Future<void> dispose() async {
    await stopMonitoring();
  }
}

enum CallState {
  incoming,
  outgoing,
  connected,
  disconnected,
}
