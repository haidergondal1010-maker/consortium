# Consortium Firebase setup and deployment

This project uses the existing Firebase project `consortium-4e3c6` and the existing `Users` collection (capital U).

## 1. Install Flutter dependencies

From the project root:

```powershell
flutter pub get
```

This installs Firebase Core, Authentication, Firestore, and Cloud Functions for Flutter.

## 2. Firestore collection layout

The app uses these collections:

- `Users/{uid}` — user profile; roles are `student`, `teacher`, or `hod`.
- `Resources/{resourceId}` — department equipment and resource records.
- `LabRequests/{requestId}` — student lab requests reviewed by the HOD.
- `Meetings/{meetingId}` — student meeting requests assigned to a teacher.
- `Feedback/{feedbackId}` — course/instructor feedback.
- `TeacherAvailability/{teacherUid}` — a teacher's available days and hours.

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

## 5. Deploy the trusted teacher-account functions

Teacher accounts are created by Firebase Admin SDK on the server, not by the mobile client. The HOD callable functions verify the caller's `Users/{uid}` profile has role `hod` and active status.

The Functions project uses Node.js 22. Install and build it from the `functions` folder:

```powershell
cd functions
npm.cmd install
npm.cmd run build
cd ..
```

Deploy the functions:

```powershell
firebase.cmd deploy --only functions
```

**Billing note:** Deploying Cloud Functions requires the Firebase project to use the Blaze (pay-as-you-go) plan. Review Firebase pricing and enable billing only with the project owner's approval. Firestore rules deployment and ordinary Firebase Authentication/Firestore usage do not require deploying these functions.

After deployment, sign in to the app with the first HOD account. The HOD Dashboard will show **Teacher Accounts**. The HOD can create a teacher by entering name, email, and department. The backend creates the Auth user with a random temporary password. The teacher then uses **Forgot password?** on the login screen to set a private password. The HOD can disable or reactivate teacher accounts from the same screen.

Only an HOD can call these functions. They cannot create another HOD account.

## 6. Student self-registration

The login page now has **Create student account**. Registration creates:

1. A Firebase Authentication user.
2. A `Users/{newUid}` Firestore profile with `role: student` and `status: active`.

The role is hard-coded by the registration service and enforced by Firestore rules. The registration form does not accept a role field. A verification email is sent, but this starter flow does not yet block sign-in pending verification. The first HOD account is created manually by the project owner in Firebase Console. An active HOD can create and disable/reactivate Teacher accounts through the callable Cloud Functions. The teacher receives no password from the HOD; the teacher uses Forgot password on the sign-in screen to set a private password. If your university requires a specific email domain or student-number/roster verification, configure that policy before public rollout; this starter implementation validates email format but does not know the university's approved domain or student roster.

## 7. Data migration notes

The resource, lab-request, meeting, feedback, teacher-availability, and profile-detail services now read/write Firestore. New records are shared across signed-in users according to the rules.

Old data that existed only in a device's SharedPreferences is **not automatically uploaded**. Review any prototype records on the old device before clearing app data. The profile-avatar image remains device-local; image files should use Firebase Storage rather than being stored inside Firestore documents.

## 8. Recommended verification sequence

1. Create/confirm the first HOD account and its `Users/{uid}` document.
2. Deploy `firestore.rules`.
3. Run the app and register a new student.
4. Confirm Authentication contains the student and Firestore has `Users/{studentUid}` with role `student`.
5. Sign in as the HOD after deploying Functions; create a teacher.
6. Use Forgot Password with the teacher email, set the teacher's password, and sign in as the teacher.
7. As the student, submit a lab request, meeting request, and feedback.
8. Confirm the HOD and assigned teacher see only the records authorized for their role.
9. Add initial resources from the HOD's Resource Tracking screen.

Do not use open `allow read, write: if true` rules in production.
