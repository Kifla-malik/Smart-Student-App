# Smart Student

A Flutter mobile application for students to manage their tasks, notes, and subjects — all synced in real time via Firebase.

## Features

- **Authentication** — Email/password sign-up and login via Firebase Auth
- **Tasks** — Create, edit, and delete tasks with due dates and completion tracking
- **Notes** — Rich note-taking organized by subject
- **Subjects** — Add and manage subjects to group tasks and notes
- **Notifications** — Local push notifications for task reminders
- **Profile** — View and update your student profile

## Tech Stack

| Layer | Technology |
|---|---|
| UI Framework | Flutter 3.x |
| State Management | Provider |
| Backend / Auth | Firebase Auth + Cloud Firestore |
| Notifications | flutter_local_notifications |
| Fonts & Animations | Google Fonts, flutter_animate, Lottie |

---

## Setup Steps

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) `>=3.0.0`
- [Firebase CLI](https://firebase.google.com/docs/cli) installed and logged in
- Android Studio / Xcode (for running on emulator or device)

### 1. Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/smart-student-app.git
cd smart-student-app
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Configure Firebase

This project requires a Firebase project with **Authentication** and **Cloud Firestore** enabled.

1. Go to the [Firebase Console](https://console.firebase.google.com/) and create a project.
2. Enable **Email/Password** sign-in under Authentication → Sign-in method.
3. Enable **Cloud Firestore** in test mode (or set up security rules).
4. Run the FlutterFire CLI to generate `lib/firebase_options.dart`:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

> If you already have a `firebase_options.dart`, skip this step.

### 4. Run the app

```bash
# Android
flutter run

# iOS (macOS only)
flutter run -d ios
```

---

## Project Structure

```
lib/
├── core/
│   ├── constants/     # App-wide constants
│   └── theme/         # Colors, gradients, text styles
├── models/            # Task, Note, Subject data models
├── screens/           # UI screens (auth, home, tasks, notes, subjects, profile)
├── services/          # Firebase + notification service layer
├── widgets/           # Reusable UI components
└── main.dart          # App entry point
```

## Notes

- `firebase_options.dart` is excluded from version control — each developer must run `flutterfire configure` against their own Firebase project.
- Notifications use platform-specific setup; see the [flutter_local_notifications docs](https://pub.dev/packages/flutter_local_notifications) for Android/iOS permissions.
