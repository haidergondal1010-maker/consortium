# Popup stability and HOD teacher-account creation

This update removes the `material_ui` widget package from the app's Dart imports and uses Flutter's standard `material.dart` widgets throughout. The reported exception originated inside `material_ui`'s custom text-field implementation (`TextEditingController was used after being disposed`). Using Flutter's standard TextField/TextFormField implementation consistently avoids that package-specific controller/listener lifecycle path.

The resource editor was also changed to use `TextFormField.initialValue` and `FormState.save()` instead of controllers created and disposed around a dialog route. Course and teacher forms use separated fields, explicit vertical spacing, constrained dialog widths, and scrollable content.

## HOD creates a teacher login (Spark plan)

The HOD can now create the teacher's Authentication account from **HOD → Teacher Accounts → Add Teacher**. The form asks for:

- Full name
- Email address
- Department
- Temporary password
- Confirm password

The account is created through a secondary Firebase app instance. This is important: creating a user with the primary `FirebaseAuth.instance` would sign the HOD out and sign the new teacher in. The secondary instance keeps the HOD's session intact.

After Authentication creates the teacher UID, the app writes the matching `Users/{uid}` profile using the HOD's primary Firestore session. The password is never written to Firestore, preferences, or another app data field. The HOD must share the temporary password privately with the teacher. The teacher can sign in with that email and password and can later use the app's password-reset flow.

This client-side approach is compatible with Firebase Spark and does not require Cloud Functions. It requires the Email/Password provider to be enabled in Firebase Authentication. The HOD must already have a `Users/{hodUid}` profile with `role: hod` and `status: active`.

## Required commands

From the project root:

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
```

The `material_ui` dependency has been removed from `pubspec.yaml`; `flutter pub get` updates `pubspec.lock` accordingly.

Deploy the updated teacher-profile creation rule before creating teachers:

```powershell
firebase use
firebase deploy --only firestore:rules
```

No Functions deployment or Blaze upgrade is needed.

## Security notes

- Teacher passwords are sent only to Firebase Authentication over its SDK. They are not stored in Firestore.
- Firestore rules allow only an active HOD to create a teacher profile, and require the profile UID to equal its document ID.
- The app verifies the signed-in HOD's active `hod` profile before beginning account creation.
- If profile creation fails after Firebase Authentication succeeds, the app attempts to delete the newly created Authentication user to avoid leaving an orphaned login.
- The HOD should share temporary credentials privately and should not send them in a public chat or store them in the course/teacher profile.
