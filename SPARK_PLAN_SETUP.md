# Consortium — Spark-plan backend setup

This build removes all callable Cloud Functions dependencies. Student application submission and HOD approval are performed through authenticated Firestore writes, with Firestore Security Rules enforcing the allowed transitions.

## 1. Keep the existing Firebase project

The project remains configured for `consortium-4e3c6`. Do not run `flutterfire configure` or replace `google-services.json` / `firebase_options.dart` unless you intentionally change Firebase projects.

## 2. Deploy Firestore rules and indexes

From the project root:

```powershell
firebase use
firebase deploy --only firestore:rules,firestore:indexes
```

Do **not** run `firebase deploy --only functions`; this build has no Functions code and does not require Blaze.

## 3. Confirm Firebase Authentication settings

In Firebase Console > Authentication > Sign-in method:
- Enable Email/Password.
- Keep the email verification template enabled.
- Configure the authorized domains used by your app if required.

## 4. Student registration flow

1. Student registers with full name, semester, roll number, email, and password.
2. Firebase creates the Auth user and the app creates a Firestore profile with `status: unverified`.
3. Firebase sends the verification email.
4. Student verifies the email, then signs in and submits the application.
5. The app refreshes the ID token and atomically reserves the normalized roll number and changes the profile to `pending`.
6. HOD sees the application in Student Applications and approves or rejects it.
7. Only `active` profiles can access protected application data.

If the student verifies the email while the app is still open, sign out and sign in again before submitting so the refreshed token contains `email_verified: true`.

## 5. Existing HOD account

Keep the existing HOD profile and role. Do not delete or recreate it. The HOD profile in `Users/{uid}` must have:
- `role: hod`
- `status: active`

## 6. HOD teacher-account creation on Spark

This edition creates teacher Authentication accounts from HOD → Teacher Accounts → Add Teacher using a secondary Firebase app instance. The HOD enters the teacher's name, email, department, and password. The HOD remains signed in to the primary app. The matching `Users/{teacherUid}` profile is created with role `teacher` and status `active`; the password is never stored in Firestore. Email/Password sign-in must be enabled. See `POPUP_AND_TEACHER_SETUP.md` for details.

No Cloud Functions or Blaze upgrade are required. If teacher profile creation fails after Authentication account creation, the app attempts to remove the newly created Auth account to avoid an orphaned login.

## 7. Roll-number policy

A normalized uppercase roll number is reserved when the application is submitted. A rejected application retains its reservation. This avoids duplicate claims, but a correction/release process would need to be performed by an administrator in Firestore Console.

## 8. Build and verify locally

```powershell
flutter pub get
flutter analyze
flutter test
```

The build environment used to prepare this archive did not have the Flutter SDK or Firebase Emulator available, so run these checks on your Windows development machine. Then test the full registration and approval flow with a dedicated test student account before using it with real student data.

## 9. Important security notes

- Do not loosen Firestore Rules to `allow read, write: if true`.
- Do not manually change an unverified student's status to active.
- Do not delete the existing HOD profile.
- Pending/rejected users may still sign in to Firebase Auth; their Firestore access and app routing must remain blocked by the profile status.
