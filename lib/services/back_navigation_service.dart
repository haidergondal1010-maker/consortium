import 'package:flutter/services.dart';

class BackNavigationService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.consortium/navigation',
  );

  static Future<void> sendToBackground() async {
    try {
      await _channel.invokeMethod<void>('moveTaskToBack');
    } on PlatformException {
      // Unsupported platform or Android rejected the request; leave app open.
    } on MissingPluginException {
      // Native host not available (for example, a widget test).
    }
  }
}
