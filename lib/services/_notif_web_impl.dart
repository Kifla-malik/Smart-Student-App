// Web-only — compiled only when dart.library.html is available (Flutter Web).
import 'dart:js_interop';
import 'package:web/web.dart';

void _showNotif(String title, String body) {
  if (Notification.permission != 'granted') return;
  Notification(title, NotificationOptions(body: body));
}

/// Shows a single browser notification — fired once per class per day.
void startAlarmLoop(String title, String body) => _showNotif(title, body);

void stopAlarmLoop() {}

/// One-shot notification used by the manual "Test Alarm" button.
Future<String?> showWebNotification(String title, String body) async {
  String permission = Notification.permission;
  if (permission != 'granted') {
    permission = (await Notification.requestPermission().toDart).toDart;
  }
  if (permission != 'granted') {
    return 'Notification permission blocked in browser.\n\n'
        'Click the 🔒 icon in the address bar → Notifications → Allow';
  }
  _showNotif(title, body);
  return null;
}
