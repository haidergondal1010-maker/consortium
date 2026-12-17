# Consortium — Spark-plan backend setup

This build removes all callable Cloud Functions dependencies. Student registration, unique roll-number reservation, and HOD approval are performed through authenticated Firestore transactions/writes, with Firestore Security Rules enforcing the allowed transitions. Email verification is removed.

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

In Firebase Console > Authentication > Sign-in method, enable Email/Password. Email verification is not required by this app.

## 4. Student registration and HOD approval

1. Student registers with full name, semester, roll number, email, and password.
2. Firebase creates the Auth user. The app atomically creates `Users/{uid}` with `status: pending` and reserves the normalized roll number in `StudentRollNumbers/{rollNumber}`.
3. The application immediately appears in HOD → Student Applications.
4. The HOD approves or rejects the application. Only an approved (`active`) student can access protected application data.
5. The student signs in after approval. Pending and rejected accounts receive distinct login messages.

No email-verification message or intermediate verification screen is used.

## 5. Existing HOD account

Keep the existing HOD profile and role. Do not delete or recreate it. The HOD profile in `Users/{uid}` must have:
- `role: hod`
- `status: active`

## 6. HOD teacher-account creation on Spark

This edition creates teacher Authentication accounts from HOD → Teacher Accounts → Add Teacher using a secondary Firebase app instance. The HOD enters the teacher's name, email, department, and password. The HOD remains signed in to the primary app. The matching `Users/{teacherUid}` profile is created with role `teacher` and status `active`; the password is never stored in Firestore. Email/Password sign-in must be enabled. See `POPUP_AND_TEACHER_SETUP.md` for details.

No Cloud Functions or Blaze upgrade are required. If teacher profile creation fails after Authentication account creation, the app attempts to remove the newly created Auth account to avoid an orphaned login.

## 7. Roll-number policy

A normalized uppercase roll number is reserved atomically during registration. A rejected application retains its reservation. Legacy `unverified` profiles from the previous flow are shown as pending to the HOD; approving one also reserves its roll number before activating the profile. This avoids duplicate claims, but a correction/release process would need to be performed by an administrator in Firestore Console.

## 8. Build and verify locally

```powershell
flutter pub get
flutter analyze
flutter test
```

The build environment used to prepare this archive did not have the Flutter SDK or Firebase Emulator available, so run these checks on your Windows development machine. Then test the full registration and approval flow with a dedicated test student account before using it with real student data.

## 9. Important security notes

- Do not loosen Firestore Rules to `allow read, write: if true`.
- Do not allow students to change their own `status`; only the HOD can approve or reject applications.
- Do not delete the existing HOD profile.
- Pending/rejected users may still sign in to Firebase Auth; their Firestore access and app routing must remain blocked by the profile status.
