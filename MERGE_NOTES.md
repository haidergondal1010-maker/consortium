# Merge notes

This package combines the branded Consortium build with the feature update.

Included from the branded project:
- Consortium logo and requested login tagline, `Academic Collaboration Platform`.
- Android and iOS app icons and native splash-screen resources (light and dark).
- Existing Firebase Android/client configuration.

Included from the feature update:
- Student applications with pending/approved/rejected status and unique roll-number reservations.
- HOD course management and teacher/course assignment.
- Timetable CSV import, role-filtered timetable viewing, and dashboard schedule previews.
- Spark-compatible HOD teacher account creation, popup helper, synced profile photos, and updated UI/theme.
- Updated Firestore security rules, indexes, and setup documentation.

Backend change: this merged version intentionally removes the earlier Cloud Functions implementation and its dependency. Teacher accounts are created by the HOD through the app's secondary Firebase Auth instance. No Cloud Functions deployment is required.

Before testing, run `flutter pub get`, `flutter analyze`, and `flutter test`. Review `FIREBASE_SETUP.md`, `SPARK_PLAN_SETUP.md`, and `FEATURES_SETUP.md`. The new registration, courses, timetable, profile-picture, and teacher-management features require the merged Firestore rules and indexes to be deployed to the existing Firebase project.

The archive was merged and statically checked in this environment, but Flutter/Dart are not installed here, so a fresh Android build, analyzer run, widget test run, and live Firebase integration test were not performed.
