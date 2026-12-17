# Consortium implementation update

## Delivered in this source tree

- Added a role-aware timetable service. Students are queried by semester, teachers by Firebase Auth UID, and the HOD can view the full timetable.
- Added a timetable screen with a full-week view and a day-by-day selector for all seven days.
- Added today's schedule previews to student, teacher, and HOD dashboards.
- Added timetable entry points to the student navigation, teacher dashboard, and HOD management dashboard.
- Removed the student email-verification flow. New student registrations atomically create a `pending` profile and a unique roll-number claim. The HOD remains responsible for approval or rejection.
- Kept compatibility for legacy `unverified` student profiles: the HOD sees them as pending, and approval reserves the roll number before activating the profile.
- Added specific Firebase Authentication login errors and Firestore profile-loading errors.
- Updated Firestore rules for the new registration and approval flow, unique roll-number claims, and account-owned profile photo updates.
- Moved profile pictures from device-only preferences to compressed Base64 data on the user's Firestore profile. This avoids a Firebase Storage / Blaze dependency.
- Updated the global Material 3 theme and input, card, button, and navigation styling.
- Removed the unused Cloud Functions source directory. The Firebase deployment remains Firestore rules and indexes only.

## Backend collections used

- `Users/{uid}` — account role, status, profile, and profile picture.
- `StudentRollNumbers/{normalizedRoll}` — unique student roll-number claims.
- `Courses/{courseId}` — courses and teacher UID assignments.
- `TimetableImports/{session_semester}` — import metadata.
- `TimetableEntries/{entryId}` — individual classes.
- Existing `Resources`, `LabRequests`, `Meetings`, `Feedback`, and `TeacherAvailability` collections remain in use by their existing Firestore-backed services.

## Required deployment

Deploy the updated Firestore rules and indexes to the existing Firebase project before testing the new registration, avatar, and timetable flows:

```powershell
firebase use
firebase deploy --only firestore:rules,firestore:indexes
```

No Cloud Functions deployment or Blaze upgrade is required.

## Local verification

Run on a development machine with Flutter 3.47.0+ and Dart 3.14.0+:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

The packaging environment used for this update does not contain the Flutter/Dart SDK or Firebase Emulator, so a Flutter build, analyzer run, widget test run, and live Firebase integration test could not be executed here. The source tree was checked for missing relative Dart imports, balanced delimiters, valid YAML, and valid Firebase JSON configuration.
