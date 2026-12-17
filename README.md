# Consortium

Consortium is a Flutter application for university resource and operations management. It provides separate workflows for students, teachers, and the Head of Department (HOD), backed by Firebase Authentication and Cloud Firestore.

## Requirements

- Flutter SDK compatible with the Dart constraint in `pubspec.yaml`.
- Firebase project configured in `lib/core/config/firebase_options.dart` and `.firebaserc`.
- Firebase Email/Password Authentication and Cloud Firestore enabled.

## Run locally

```powershell
flutter pub get
dart format lib
flutter analyze
flutter test
flutter run
```

## Main capabilities

- **Students:** registration and HOD approval, semester/session timetable, lab and teacher meeting requests, course feedback, shared resources, meeting history, profile settings, and local class reminders.
- **Teachers:** assigned timetable, meeting requests, availability, feedback, shared resources, meeting history, profile settings, and local class reminders.
- **HOD:** student application review, teacher accounts, courses and teacher assignments, timetable CSV import, activity monitoring, resources, ratings, and request management.

## Project structure

Application code is organized by feature under `lib/features/`. New workflows use Clean Architecture layers (`presentation`, `domain`, and `data`); `lib/core/` contains application composition, platform configuration, theme, and shared widgets. The timetable and current-user profile flows are migrated to repository contracts and use cases. See [Architecture](docs/ARCHITECTURE.md).

Material widgets use the standalone `material_ui` package (`package:material_ui/material_ui.dart`).

## Firebase

Firebase project setup, account bootstrap, Firestore deployment, Spark-plan constraints, and verification steps are documented in [Firebase setup](docs/FIREBASE_SETUP.md). The Firestore collection layout is documented in [Firestore data model](docs/FIRESTORE_SCHEMA.md).

The active Firebase project alias is stored in `.firebaserc`. Review the target project before deploying rules or indexes.

```powershell
firebase.cmd use
firebase.cmd deploy --only firestore:rules,firestore:indexes
```

## Class reminders

Class reminders are scheduled locally on the device. They are not Firebase Cloud Messaging push notifications. Android may suppress scheduled alarms after the app is force-stopped through system settings; reopening the app allows the reminder schedule to be synchronized again.
