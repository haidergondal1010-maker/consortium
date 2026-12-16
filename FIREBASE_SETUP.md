# Consortium Firebase setup and deployment

This project uses the existing Firebase project `consortium-4e3c6` and the existing `Users` collection (capital U).

## 1. Install Flutter dependencies

From the project root:

```powershell
flutter pub get
```

This Spark-plan edition uses Firebase Core, Authentication, and Cloud Firestore. It does not use Cloud Functions.

## 2. Firestore collection layout

The app uses these collections:

- `Users/{uid}` — user profile; roles are `student`, `teacher`, or `hod`.
- `Resources/{resourceId}` — department equipment and resource records.
- `LabRequests/{requestId}` — student lab requests reviewed by the HOD.
- `Meetings/{meetingId}` — student meeting requests assigned to a teacher.
- `Feedback/{feedbackId}` — course/instructor feedback.
- `TeacherAvailability/{teacherUid}` — a teacher's available days and hours.
- `Courses/{courseId}` — HOD-managed course catalogue with `teacherIds` UID assignments.
- `TimetableImports/{session_semester}` and `TimetableEntries/{entryId}` — imported timetable metadata and class rows.
- `StudentRollNumbers/{normalizedRoll}` — server-managed unique roll-number reservations.

Do not rename `Users` to `users`: Firestore collection names are case-sensitive, and the current project already uses `Users`.

## 3. Bootstrap the first HOD account manually

This is a one-time setup because there must be a trusted administrator before the app can create teacher accounts.

1. In Firebase Console, open **Authentication > Users** and add the first HOD account with an email address the HOD controls.
2. Copy that account's Authentication UID.
3. Open **Firestore Database > Data**. Create/open collection `Users`.
4. Add a document whose **Document ID is exactly that UID** (not Auto-ID).
5. Add these fields:

| Field | Type | Example |
|---|---|---|
| `uid` | string | exact Authentication UID |
| `name` | string | Head of Department |
| `email` | string | HOD's email |
| `department` | string | Computer Science |
| `role` | string | `hod` |
| `status` | string | `active` |

You may also add `createdAt` as a timestamp. The Firestore rules prevent ordinary app users from creating or changing privileged roles.

## 4. Deploy Firestore security rules

The included `firestore.rules` replaces the prototype rules. It restricts profile creation to self-registered student accounts, protects role fields, scopes student/teacher data, and reserves resource/approval operations for the HOD or assigned teacher.

From the project root, ensure Firebase CLI is logged in and the default project is `consortium-4e3c6`, then run:

```powershell
firebase.cmd projects:list
firebase.cmd deploy --only firestore:rules,firestore:indexes
```

Check that the deployed rules are published before testing student registration or Firestore writes.

## 5. Teacher account creation on the Spark plan

Cloud Functions are not used because deploying them requires the Blaze plan. The HOD creates a teacher login through a secondary Firebase Authentication app instance. The HOD remains signed in to the primary app. The teacher profile is written to `Users/{teacherUid}` with role `teacher` and active status. The teacher password is used only by Firebase Authentication and is never stored in Firestore.

This client-side approach requires Email/Password authentication to be enabled. The HOD must already have a `Users/{hodUid}` profile with `role: hod` and `status: active`. See `POPUP_AND_TEACHER_SETUP.md` and `SPARK_PLAN_SETUP.md`.

## 6. Student self-registration and HOD approval

The registration form collects full name, semester, roll number, email, and password. It creates a Firebase Authentication account and a restricted `Users/{uid}` profile with `role: student` and `status: unverified`. A verification email is sent. After verifying the address, the student signs in again; the app submits the verified application through Firestore writes protected by Security Rules and reserves the roll number atomically with the profile transition. The profile then becomes `pending` and appears under HOD → Student Applications.

The HOD can approve or reject the application. Approval sets the profile to `active` and enables the Auth account. Rejection sets the profile to `rejected` and disables sign-in. Firestore rules prevent a client from promoting its own profile to pending or active. Existing active student accounts are not automatically migrated and remain active.

The first HOD account is created manually by the project owner in Firebase Console. An active HOD can create teacher logins directly from the app using the Spark-compatible secondary-authentication flow. No Cloud Functions are deployed.

## 6.1 Courses and timetable import

Use HOD → Courses to create/edit/delete courses and assign one or more active teachers. Course-to-teacher relationships are stored as teacher UID values in `teacherIds`. The student feedback form loads courses dynamically after a teacher is selected.

Use HOD → Import Timetable to select a CSV file. Required columns are `Session, Semester, Day, Course Code, Course Title, Credit Hours, Students, Teacher, Start Time, End Time, Room`. Import one session/semester per file. The importer validates all rows against active teacher accounts. Existing courses must match their CSV title and credit hours and already include the listed teacher. Missing courses are previewed and created automatically from the CSV during the same atomic batch as timetable entries. Unknown teachers and invalid rows are rejected; no changes are saved unless the complete file is valid. Re-importing a session/semester requires explicit replacement confirmation.

See `FEATURES_SETUP.md` for the full CSV example, validation behavior, and combined deployment commands.

## 7. Data migration notes

The resource, lab-request, meeting, feedback, teacher-availability, and profile-detail services now read/write Firestore. New records are shared across signed-in users according to the rules.

Old data that existed only in a device's SharedPreferences is **not automatically uploaded**. Review any prototype records on the old device before clearing app data. The profile-avatar image remains device-local; image files should use Firebase Storage rather than being stored inside Firestore documents.

## 8. Recommended verification sequence

1. Create/confirm the first HOD account and its `Users/{uid}` document.
2. Deploy `firestore.rules`.
3. Run the app and register a new student.
4. Confirm Authentication contains the student and Firestore has `Users/{studentUid}` with role `student`.
5. Sign in as the HOD and create a teacher from HOD → Teacher Accounts, entering the teacher password.
6. Sign out and sign in as the teacher using the credentials created by the HOD.
7. As the student, submit a lab request, meeting request, and feedback.
8. Confirm the HOD and assigned teacher see only the records authorized for their role.
9. Add initial resources from the HOD's Resource Tracking screen.

Do not use open `allow read, write: if true` rules in production.
