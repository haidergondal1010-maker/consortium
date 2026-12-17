# Consortium

**Consortium** is a Flutter-based university resource and operations platform for students, teachers, and the Head of Department (HOD). It uses Firebase Authentication and Cloud Firestore with role-based access rules.

## Requirements

- Flutter 3.47.0 or later (the project was prepared for a Dart 3.14-compatible toolchain)
- Firebase project `consortium-4e3c6` with Email/Password Authentication and Cloud Firestore enabled

## Run locally

```powershell
flutter pub get
dart format lib
flutter analyze
flutter test
flutter run
```

## Main workflows

- **Students:** registration and HOD approval, session/semester-matched timetable, lab requests, teacher meeting requests, feedback only for assigned semester courses, shared resources, meeting history, account settings and class reminders.
- **Teachers:** assigned timetable with session/subject filters, meeting requests, availability windows, feedback, resources, meeting history, account settings and class reminders.
- **HOD:** five primary navigation sections (Dashboard, Applications, Timetable, Activity, Manage), student application editing/approval, teacher account management, course assignments, CSV timetable import, teacher/session/subject schedule filters, detailed activity monitoring, meeting history, resources and ratings.
- **Meetings:** students only see 60-minute slots inside a teacher's published availability window, excluding timetable class conflicts and reserved meetings. Meeting reasons are required and the service validates the selected slot again before saving.
- **Student feedback:** the form is built from the student's actual timetable; Firestore rules also check the exact semester/course/teacher/session assignment.
- **Account security:** students and teachers cannot edit their own names. The HOD manages names; students and teachers can change their passwords in Settings.
- **Navigation:** student/HOD tabs are preserved with an `IndexedStack`; landscape layouts use an icon-only left navigation rail. Android system Back on a root dashboard moves the task to the background.

## Class reminders

Class reminders are local scheduled notifications. Student and teacher users can enable/disable them and select 5, 10, 15, 20, 25 or 30 minutes before class in Settings. Android restores scheduled notifications after device reboot. On Android, force-stopping the app through system App Info may suppress scheduled alarms until the app is opened again; ordinary app closure/swiping it away is different from force-stop. If a timetable is changed while the user's app is not running, the device refreshes reminders the next time the user opens/resumes the app. Notification and alarm permissions remain controlled by the device OS. These are not remote Firebase Cloud Messaging pushes.

## Firebase setup

See [FIREBASE_SETUP.md](FIREBASE_SETUP.md), [SPARK_PLAN_SETUP.md](SPARK_PLAN_SETUP.md), [FEATURES_SETUP.md](FEATURES_SETUP.md), and [FINAL_IMPLEMENTATION_GUIDE.md](FINAL_IMPLEMENTATION_GUIDE.md). Deploy the included rules and indexes to the existing project before testing:

```powershell
firebase.cmd use
firebase.cmd deploy --only firestore:rules,firestore:indexes
```

Confirm that the active Firebase project is `consortium-4e3c6`. The existing Firebase client configuration is retained; do not run `flutterfire configure` unless intentionally switching projects.
