# Consortium — System Architecture

## 1. Purpose

Consortium is a Flutter-based university resource and operations platform for students, teachers, and the Head of Department (HOD). It supports student registration and HOD approval, courses, timetable import and viewing, resource tracking, lab requests, teacher meetings, feedback, teacher availability, and user profiles.

The client uses Firebase Authentication and Cloud Firestore. This merged edition is designed to run on the Firebase Spark plan: teacher accounts are created from the HOD interface through a secondary Firebase app instance, and no Cloud Functions service is used.

## 2. Main components

| Layer | Location | Responsibility |
|---|---|---|
| Presentation | `lib/screens/`, `lib/widgets/` | Login, registration, role dashboards, forms, timetable screens, popups, and profile UI. |
| Application/data services | `lib/services/` | Authentication, profile updates, course data, timetable import and queries, resources, lab requests, meetings, feedback, teacher availability, and logout. |
| Firebase client | `lib/firebase_options.dart` and Flutter Firebase packages | Connects the app to the existing `consortium-4e3c6` project. |
| Authorization | `firestore.rules` | Enforces role access, ownership, student approval, roll-number reservations, and data validation. |
| Index configuration | `firestore.indexes.json` | Defines composite indexes required by the app's Firestore queries. |
| Branding | `assets/branding/`, Android and iOS asset catalogs | Stores the Consortium logo, launcher icon, and light/dark splash assets. |

## 3. Startup and login

`lib/main.dart` preserves the native splash screen while Flutter and Firebase initialize, then removes it after the first Flutter frame. `ConsortiumApp` applies the Material 3 theme and opens `LoginScreen`.

Login authenticates with Firebase Authentication, reads `Users/{uid}`, and routes by the stored role. Student accounts with `pending`, `unverified`, or `rejected` status are not allowed into the student dashboard. A user must have an active profile to enter the application.

| `Users/{uid}.role` | Destination |
|---|---|
| `student` | `StudentDashboard` |
| `teacher` | `TeacherDashboard` |
| `hod` | `HodDashboardScreen` |

All three dashboards provide logout through `lib/services/logout_service.dart`.

## 4. Account lifecycle

### Students

Students register with name, email, semester, roll number, and password. `AuthService.registerStudent` creates a Firebase Auth account and atomically writes a `Users/{uid}` profile with `status: pending` plus a normalized roll-number reservation in `StudentRollNumbers/{rollNumber}`. The HOD reviews the application in **Student Applications** and changes its status to `active` or `rejected`. Email verification is not part of this edition.

### HOD

The first HOD remains a manually provisioned account. The Firebase Auth UID must match the document ID in `Users/{uid}`, where `role` is `hod` and `status` is `active`. Keep the existing HOD account when updating this project.

### Teachers

The HOD creates teacher accounts from **Teacher Accounts**. `AccountManagementService` creates the Auth account using a secondary Firebase app, then creates the teacher's `Users/{uid}` profile through the primary HOD session. This keeps the HOD signed in. The teacher password is sent to Firebase Authentication and is not saved in Firestore. The HOD can activate or disable teacher profiles.

## 5. Main Firestore collections

| Collection | Purpose |
|---|---|
| `Users` | Student, teacher, and HOD profiles, status, department, and bounded Base64 profile image. |
| `StudentRollNumbers` | Unique normalized roll-number claims created during student registration. |
| `Courses` | Course code/title, credit hours, and assigned teacher UIDs/names. |
| `TimetableImports` | HOD timetable import metadata by session/semester. |
| `TimetableEntries` | Individual class timetable entries, queried for student semester or teacher UID. |
| `Resources` | Shared university equipment and resource status. |
| `LabRequests` | Student laboratory requests and HOD decisions. |
| `Meetings` | Student requests to meet a teacher and subsequent status. |
| `Feedback` | Student course/instructor feedback. |
| `TeacherAvailability` | Availability configured by each teacher. |

Collection names are case-sensitive. In particular, retain the existing `Users` collection with a capital U.

## 6. Feature areas

- **Student:** today's schedule preview, weekly/day timetable, lab requests, teacher meeting requests, teacher/course feedback, resources, and profile.
- **Teacher:** today's schedule preview, assigned timetable, meeting requests, availability, feedback, resources, and profile.
- **HOD:** student application approval, teacher account management, course creation/assignment, CSV timetable import and timetable viewing, lab requests, resources, ratings, and engagement information.
- **Profile pictures:** selected images are compressed and stored as a bounded Base64 field on the user's Firestore profile. This avoids a Firebase Storage dependency; the Firestore rules restrict changes to the account owner.

## 7. CSV timetable import

The HOD imports timetable CSV files from **Timetable Import**. The importer validates session/semester, course data, active teacher matches, time slots, duplicates, and row limits before writing entries. The supported format and detailed validation behavior are documented in `FEATURES_SETUP.md`.

## 8. Security and deployment

Firestore Rules are the security boundary; UI role checks are not a replacement for server-enforced authorization. Do not use permissive rules such as `allow read, write: if true`. Student status changes are reserved for the HOD. Student roll-number claims cannot be updated or deleted by clients.

After reviewing the rules for the existing project, deploy the merged Firestore rules and indexes:

```powershell
firebase use
firebase deploy --only firestore:rules,firestore:indexes
```

No Cloud Functions deployment or Blaze upgrade is required by this edition. Keep the existing Firebase client configuration; do not run `flutterfire configure` unless intentionally changing projects.

## 9. Local verification

From the project root:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Test with dedicated accounts for each role. Check student pending/approval/rejection, teacher account creation, course assignment, CSV import, role-filtered timetable display, and the existing resource/request/feedback workflows.
