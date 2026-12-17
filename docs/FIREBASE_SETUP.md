# Firebase setup and deployment

## Firebase project

The repository's default Firebase alias is defined in `.firebaserc`. At the time this project snapshot was prepared, the alias points to `consortium-4e3c6`. Always verify the selected project before deploying.

The Flutter platform configuration is generated in `lib/core/config/firebase_options.dart`. Keep it aligned with the Firebase project used by `.firebaserc`. Do not run `flutterfire configure` unless intentionally changing or regenerating the Firebase app configuration.

## Required Firebase products

- Firebase Authentication with Email/Password sign-in enabled.
- Cloud Firestore.

This app's current account-creation flow is designed to work without Cloud Functions and without Firebase Storage. Profile photos are stored as bounded Base64 data in the Firestore user profile. Class reminders are local device notifications, not FCM messages.

## First HOD account bootstrap

The first HOD must be provisioned manually by the project owner:

1. In Firebase Console, open **Authentication → Users** and create the HOD Email/Password account.
2. Copy its Authentication UID.
3. In **Firestore Database → Data**, create/open `Users` and create a document whose ID is exactly that UID.
4. Add `uid` (same UID), `name`, `email`, `department`, `role: hod`, and `status: active`. A `createdAt` timestamp may also be stored.
5. Sign in with this account and verify HOD access before creating other accounts.

Do not let a client-created profile assign itself the HOD role. Firestore rules are the authorization boundary.

## Student registration and approval

Student registration creates an Authentication account and a matching `Users/{uid}` profile with `role: student` and `status: pending`. The registration workflow also reserves the normalized roll number in `StudentRollNumbers`. Email verification is not part of the current flow. A student can use protected app features after the HOD approves the application and changes its status to `active`. Rejected applications remain blocked by the app and rules.

## Teacher account creation on Spark

The HOD teacher-account workflow uses a secondary Firebase Authentication app instance so the HOD's current session is not replaced while creating the teacher login. The teacher profile is written to `Users/{teacherUid}` with `role: teacher` and active status. The password is managed by Firebase Authentication and must not be written to Firestore.

The repository contains a `functions/` source directory, but the current app workflow does not require Cloud Functions deployment. Deploying Cloud Functions generally requires the Firebase Blaze plan; do not deploy them as part of the Spark-only setup.

## Firestore rules and indexes

The source of truth is:

- `firestore.rules`
- `firestore.indexes.json`
- `firebase.json`

After confirming the target project, deploy only the Firestore rules and indexes:

```powershell
firebase.cmd projects:list
firebase.cmd use
firebase.cmd deploy --only firestore:rules,firestore:indexes
```

Never replace production rules with permissive rules such as `allow read, write: if true`. Review rule changes before deployment, particularly changes to user roles, application status, timetable data, meetings, and student records.

## Verification checklist

1. Confirm the intended Firebase project is selected.
2. Confirm Email/Password Authentication and Firestore are enabled.
3. Confirm the first HOD has a matching active `Users/{uid}` document.
4. Deploy the current Firestore rules and indexes.
5. Register a student and verify its profile is pending.
6. Approve the student as HOD and confirm the student can sign in.
7. Create a teacher account and verify the HOD remains signed in.
8. Import a timetable and verify student semester/session and teacher assignments.
9. Test meetings, lab requests, feedback, resources, profile updates, and role restrictions with separate test accounts.
