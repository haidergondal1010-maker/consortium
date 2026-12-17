# Consortium – new feature setup

## After replacing the project files

Run `flutter pub get`, `dart format lib`, `flutter analyze`, `flutter test`, then `flutter run` on an Android device. The app's notification plugin requires a recent Android SDK; if Gradle reports that the compile SDK is too old, install the API level required by the plugin in Android Studio SDK Manager and rebuild.

## Firebase deployment

Confirm the active project is `consortium-4e3c6`, then deploy the updated Firestore rules and indexes:

```powershell
firebase.cmd use
firebase.cmd deploy --only firestore:rules,firestore:indexes
```

The HOD dashboard runs a one-time data repair for existing student semester keys and semester/course/teacher assignment records. Existing students' timetables are then matched against normalized semester values; legacy feedback eligibility records are backfilled from previously imported timetable rows.

## Class reminders

Reminders are opt-in in Settings. Each student/teacher device asks for notification permission and schedules reminders locally with the operating system based on its signed-in account's timetable and chosen 5/10/15/20/25/30-minute lead time. Already scheduled alarms can be delivered while the app is closed and are restored after reboot by the Android notification receiver. These are local scheduled notifications, not remote server push messages; each user's device schedules its own reminders. Android notification permission and exact-alarm access are controlled by the device OS.

## Teacher/student names

Student and teacher names are read-only in their own Settings/Profile screens. The HOD can edit student names/semesters in Student Applications and teacher names/departments in Teacher Accounts. Users can change their own passwords through Settings.
