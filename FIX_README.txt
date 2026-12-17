Consortium HOD student application fix

Replace these files in the existing project:
- lib/screens/hod/student_applications_screen.dart
- lib/services/user_profile_service.dart
- firestore.rules

Then run from the project root:
flutter pub get
dart format lib/screens/hod/student_applications_screen.dart lib/services/user_profile_service.dart
flutter analyze
firebase.cmd use
(confirm active project is consortium-4e3c6)
firebase.cmd deploy --only firestore:rules
flutter run -d RF8Y91C3KDB

Changes:
- Text controllers are now owned/disposed by a dedicated StatefulWidget dialog, avoiding use-after-dispose during route teardown.
- The edited session value is returned before the dialog closes.
- StudentRollNumbers is not read or written when the roll number is unchanged.
- HOD role checks accept lowercase/title-case/uppercase values to match the login screen's case-normalized role routing.
- HOD reservation creation for changed roll numbers is limited to existing student profiles and valid roll IDs.

Keep a backup of the existing three files before replacing them.
