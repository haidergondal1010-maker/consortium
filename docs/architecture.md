# Consortium architecture (Spark-plan edition)

Consortium uses Flutter, Firebase Authentication, and Cloud Firestore. There is no Cloud Functions dependency in this edition.

- `lib/screens/`: role-specific user interfaces.
- `lib/services/`: Firebase Auth and Firestore operations.
- `firestore.rules`: server-enforced access control and validation.
- `firestore.indexes.json`: Firestore composite indexes.
- `lib/firebase_options.dart`: existing Firebase client configuration.

Student registration creates an `unverified` profile. Firebase email verification is required before the student can atomically reserve a roll number and submit an application as `pending`. Only an active HOD can move a pending application to `active` or `rejected`. Application data access is restricted by Firestore Rules to active users.

Teacher accounts that already exist are preserved. The Spark plan cannot create or disable another user's Firebase Authentication account from the app. HOD activation/deactivation therefore changes the teacher's Firestore profile status only. To add a teacher, create the Auth account in Firebase Console and then create its matching `Users/{uid}` profile in Firestore. See `SPARK_PLAN_SETUP.md`.

Deploy with:

```powershell
firebase deploy --only firestore:rules,firestore:indexes
```
