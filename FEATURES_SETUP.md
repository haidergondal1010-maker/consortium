# Consortium feature setup and deployment

This update adds course management, teacher-specific course selection for feedback, CSV timetable import, student applications requiring HOD approval, and role-filtered timetable viewing.

## Deploy Firebase changes

Run these commands from the project root after installing the Firebase CLI and logging in with an account that has deployment permission:

```powershell
cd C:\Drive\Projects\consortium
flutter pub get
firebase deploy --only firestore:rules,firestore:indexes
```

Run `flutter pub get` once before building the Flutter app so the CSV file-picker dependency is resolved. The project alias remains the existing `consortium-4e3c6` configuration. Do not run `flutterfire configure` or replace the existing Firebase client configuration for this update.

## Student application lifecycle

1. A student registers with full name, semester, roll number, email, and password.
2. The app creates a `pending` student profile and atomically reserves the normalized roll number. No email verification is required.
3. The application appears in HOD → Student Applications.
4. HOD approval changes the profile status to `active`; the app's login and Firestore rules then permit student access. Rejection changes it to `rejected` and the app blocks access after authentication.

The HOD's Student Applications screen lists all student profiles, not just pending applications. Use the status filters to distinguish pending, active, and rejected records. This is useful for identifying older student records created before the application workflow was introduced. Only `pending` records can be approved or rejected.

Existing active student and staff profiles are not automatically changed by this deployment. The new approval requirement applies to new self-registrations.

## Courses

Use HOD → Courses to create a course, enter its unique course code/title/credit hours, and assign one or more active teacher accounts. Relationships are stored using teacher UIDs. The student feedback form loads only courses assigned to the selected teacher.

Teachers must exist as active teacher accounts before importing timetable CSVs. The teacher name in the CSV must uniquely match an active teacher account. Existing courses are matched by course code and must have matching titles/credit hours and include the listed teacher. Missing courses are created automatically from the CSV course code, title, credit hours, and all teachers listed for that course.

## Timetable viewing

Students see timetable entries matching their semester. Teachers see entries assigned to their Firebase UID. The HOD can see the full department timetable. The viewer supports a full-week overview and a day-by-day mode with a selector for each weekday. Each role dashboard also previews the current day's classes.

## Timetable CSV format

A CSV may contain multiple sessions and semesters. Each distinct session/semester combination is validated and imported separately within the same import operation. Required header row (column order may vary):

```csv
Session,Semester,Day,Course Code,Course Title,Credit Hours,Students,Teacher,Start Time,End Time,Room
2026,1st,Monday,CS-111,Programming Fundamentals,3,50,Mr. Wasi Haider,08:00,09:30,"Room # 2, 1st Floor"
```

Use 24-hour `HH:MM` times. The importer supports quoted CSV fields, commas inside quoted values, UTF-8 BOM, and Windows/Unix line endings. It rejects unknown or ambiguous teachers, conflicting course metadata, inactive existing courses, unassigned teachers for existing courses, invalid rows, duplicate timetable slots, and mixed session/semester files. Missing courses are included in the preview and created atomically with timetable entries when the import is committed. It previews validation issues and saves nothing if any issue exists. Each import is capped at 450 rows to stay within Firestore batch limits.

Importing a session/semester combination that already exists requires explicit confirmation. Only the existing combinations present in the CSV are replaced; sessions and semesters omitted from the CSV are untouched.

## Important deployment notes

- Firebase Authentication must have Email/Password enabled. Email verification templates are not used by this app.
- This project is designed for Firebase Spark and does not require Cloud Functions or a Blaze upgrade.
- The first HOD profile must continue to be provisioned using the existing trusted/manual bootstrap process.
- `StudentRollNumbers` is protected by Firestore Rules. Do not create or edit its documents manually.
- Review Firestore rules and test with the Firebase Emulator Suite before production use.
