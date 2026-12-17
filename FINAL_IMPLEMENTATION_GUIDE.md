# Consortium – full feature update

This build includes the requested app UI and backend changes in the project source.

## Student and teaching backend

- Student registrations are stored as pending records in `Users/{uid}` with a normalized semester key, optional academic session and unique roll-number claim.
- Student timetables match semester and academic session. Existing records are repaired by the HOD when the HOD dashboard is opened. If several sessions share one semester, the HOD must set the correct session on that student's application.
- Student feedback choices are derived from the student's own published timetable; Firestore rules additionally validate the exact semester/course/teacher/session assignment.
- HOD can edit a submitted student's name, semester, academic session and roll number. Roll-number changes use a Firestore transaction to protect uniqueness. HOD can also edit teacher name and department. Student and teacher settings do not expose name editing. Password changes remain available through Settings.

## Filters and records

- Timetable filters: academic session, subject, teacher and semester. HOD can select a teacher to inspect that teacher's schedule.
- Student applications: status and search. Teacher accounts: search and active/disabled status. Courses/resources/lab requests: search/status filters. Teacher meetings and meeting history: status tabs/search/date range. Teacher feedback and HOD ratings: search and minimum-rating filters. HOD monitoring includes meeting, lab and feedback detail tabs with shared search, teacher/date filters and per-section status filters.
- Meeting history is a separate screen for pending, upcoming, completed and rejected records.

## Meetings

- A student can request a slot only inside the teacher's configured availability days and hours. The picker excludes overlapping published classes and already reserved slots.
- The service validates the same conditions again before creating the booking, and Firestore rules enforce student ownership and paired slot/block creation. A reason is required.

## Class reminders

- Reminders are opt-in for student and teacher accounts. Settings allow disabling them or choosing 5, 10, 15, 20, 25 or 30 minutes before class.
- The app schedules repeating local OS notifications from each signed-in user's timetable. Existing alarms can be delivered after ordinary app closure or when the app is swiped away; Android boot restoration is configured. Android force-stop from system App Info can suppress alarms until the app is opened again. Reminder schedules are refreshed on login, dashboard entry and app resume.
- These are **local scheduled notifications**, not remote Firebase Cloud Messaging pushes. If the HOD changes a timetable while a user's app is closed, the device refreshes its schedule the next time that user opens/resumes the app. Android/iOS notification permissions and battery/alarms settings are controlled by the device OS.
- Android uses the simplified monochrome Consortium notification icon. The Consortium foreground/app icon is also used in the app's navigation rail.

## Navigation

- HOD has five primary sections: Dashboard, Applications, Timetable, Activity and Manage. Student navigation has five primary sections including Settings. Navigation switches to an icon-only left rail in landscape layouts, with the app mark and divider at the top.
- Student and HOD main sections use an `IndexedStack` to preserve parent tabs. Teacher's dashboard uses pushed child routes, so Back returns to the dashboard. Android system Back on a root dashboard/login uses the platform channel to move the task to the background rather than exit the app.
- App-wide status/error messages use a modal popup that remains until dismissed.

## Setup and verification

1. Run `flutter pub get` to resolve the added `flutter_local_notifications`, `flutter_timezone`, and `timezone` dependencies and update `pubspec.lock`.
2. Run `dart format lib`, `flutter analyze`, and `flutter test`.
3. Run on a real Android device. Enable reminders in Settings, allow notification permission and (if offered) exact-alarm access, close the app, and verify a scheduled reminder. Also test after device reboot.
4. Verify the Firebase project is `consortium-4e3c6`, then deploy `firebase.cmd deploy --only firestore:rules,firestore:indexes`.

The packaging environment has no Flutter/Dart SDK or Firebase Emulator, so a Flutter compilation, analyzer run, device notification test and live Firebase integration test cannot be certified here.
