// Stub used on non-web platforms so dart:html / package:web are never imported.
Future<String?> showWebNotification(String title, String body) async => null;
void startAlarmLoop(String title, String body) {}
void stopAlarmLoop() {}
