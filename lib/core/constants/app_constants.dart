class AppConstants {
  // Firestore Collections
  static const String usersCollection = 'users';
  static const String tasksCollection = 'tasks';
  static const String notesCollection = 'notes';

  // Task Priority
  static const String priorityHigh = 'High';
  static const String priorityMedium = 'Medium';
  static const String priorityLow = 'Low';

  // Task Status
  static const String statusPending = 'Pending';
  static const String statusCompleted = 'Completed';

  // Note Colors — light pastels for light gradient theme
  static const List<int> noteColorValues = [
    0xFFFFF9F0,
    0xFFFFEEF4,
    0xFFFFEFDD,
    0xFFEEF5FF,
    0xFFF0FFF8,
    0xFFF7F0FF,
  ];
}
