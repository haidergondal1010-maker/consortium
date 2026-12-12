# Consortium — System Architecture

## 1. Purpose and scope

Consortium is a Flutter application for university resource and operations management. It provides role-specific workflows for students, teachers, and the Head of Department (HOD): resource visibility and tracking, laboratory requests, teacher meetings, course feedback, teacher availability, and account administration.

The current implementation uses Firebase Authentication for identity, Cloud Firestore for shared application data, and Firebase Cloud Functions for privileged teacher-account operations. The Android application is the currently configured mobile target.

This document describes the architecture represented by the current source tree and Firebase configuration. It is intended to help contributors understand component boundaries, data ownership, authorization, and deployment.

## 2. High-level architecture

```mermaid
flowchart TD
    U[Student / Teacher / HOD] --> UI[Flutter presentation layer]
    UI --> S[Application services in lib/services]
    S --> AUTH[Firebase Authentication]
    S --> FS[Cloud Firestore]
    UI --> CF[Callable Cloud Functions]
    CF --> ADMIN[Firebase Admin SDK]
    ADMIN --> AUTH
    ADMIN --> FS
    FS --> UI
```

### Main layers

| Layer | Location | Responsibility |
|---|---|---|
| Presentation | `lib/screens/`, `lib/widgets/` | Forms, dashboards, navigation, user feedback, and screen state. |
| Application/data services | `lib/services/` | Authentication, profile access, Firestore queries and writes, logout, and calls to privileged backend functions. |
| Firebase client SDKs | Flutter packages | Authenticated identity, database access, and callable Cloud Functions communication. |
| Trusted backend | `functions/src/index.ts` | Operations that require Firebase Admin privileges, currently teacher account creation and activation/deactivation. |
| Access-control configuration | `firestore.rules` | Server-enforced authorization and data validation for client Firestore operations. |

The UI should call service classes rather than duplicating Firestore collection paths and business rules across screens. Firebase Security Rules remain the enforcement boundary; client-side role checks are for user experience and are not a security control by themselves.

## 3. Application startup and navigation

`lib/main.dart` initializes Flutter bindings, initializes Firebase with `DefaultFirebaseOptions.currentPlatform` from `lib/firebase_options.dart`, and then starts `ConsortiumApp`. The app currently opens `LoginScreen` as its home screen.

After a successful email/password sign-in, `LoginScreen`:

1. Authenticates with Firebase Authentication.
2. Reads `Users/{authenticatedUid}` from Firestore.
3. Rejects the session if the profile is missing or its status is not `active`.
4. Reads the `role` field and routes to the appropriate dashboard.

| Role stored in `Users/{uid}.role` | Destination |
|---|---|
| `student` | `StudentDashboard` |
| `teacher` | `TeacherDashboard` |
| `hod` | `HodDashboardScreen` |

The role is read from the user's Firestore profile. The app does not infer a role from the email address. All three role dashboards (`StudentDashboard`, `TeacherDashboard`, and `HodDashboardScreen`) expose a logout action in the app bar. The action uses `confirmLogout` in `lib/services/logout_service.dart`, asks for confirmation, signs out of Firebase Authentication, and clears the navigation stack back to the login screen.

## 4. Roles and account lifecycle

### 4.1 Student self-registration

The login screen links to `StudentRegistrationScreen` (`lib/screens/auth/student_registration_screen.dart`). The screen calls `AuthService.registerStudent` (`lib/services/auth_service.dart`). The service:

1. Creates a Firebase Authentication account with email and password.
2. Updates the Auth display name.
3. Creates `Users/{newUid}` with the profile fields and the fixed role `student`.
4. Sends an email-verification message on a best-effort basis.
5. Signs out the newly created account so the student can sign in through the normal login flow.

The registration form does not accept a role. Firestore Rules also require a self-created profile to use the authenticated UID, match the authenticated email, and have `role: student` and `status: active`.

**Current limitation:** email format is validated, but this implementation does not verify a university email domain or check a university enrollment/roster. An email-verification message is sent, but the login flow does not currently block sign-in when `emailVerified` is false. Add the institution's eligibility policy before a public rollout.

### 4.2 First HOD bootstrap

The first HOD is provisioned manually by the Firebase project owner:

1. Create the HOD's Firebase Authentication user in Firebase Console.
2. Copy that user's Authentication UID.
3. Create `Users/{uid}` using that exact UID as the Firestore document ID.
4. Set the profile's `role` to `hod` and `status` to `active`.

This is a one-time bootstrap step. The mobile registration flow cannot create HOD accounts, and the deployed teacher-management functions do not create additional HOD accounts.

### 4.3 Teacher account management

The HOD dashboard opens `TeacherAccountManagementScreen` (`lib/screens/hod/teacher_account_management_screen.dart`). The screen calls `AccountManagementService` (`lib/services/account_management_service.dart`), which invokes callable Cloud Functions:

- `createTeacherAccount`: verifies that the caller is an active HOD, validates the input, creates the teacher's Firebase Authentication account with a generated random temporary password, and creates the corresponding `Users/{uid}` profile with `role: teacher` and `status: active`.
- `setTeacherAccountStatus`: verifies the caller is an active HOD, then disables or re-enables the Firebase Authentication account and updates the Firestore profile status. It attempts to restore the Auth disabled state if the Firestore status update fails.

The HOD does not set or receive the teacher's permanent password. The teacher uses **Forgot password?** on the login screen to establish a private password using Firebase Authentication's password-reset flow.

These operations use the Firebase Admin SDK and must remain on the trusted backend. Never move Admin SDK credentials or privileged account-creation logic into the Flutter application.

## 5. Firestore data model

Collection names are case-sensitive. The existing user collection is intentionally named **`Users`** (capital U); do not rename it to `users` without migrating the data, client code, Cloud Functions, and rules together.

| Collection / document | Purpose | Main fields written by the current services |
|---|---|---|
| `Users/{uid}` | User profile and role | `uid`, `name`, `email`, `department`, optional `rollNumber` and `phone`, `role`, `status`, `createdAt`; teacher profiles also include `createdBy`. Profile edits may add/update `updatedAt`. |
| `Resources/{resourceId}` | University equipment/resource inventory | `name`, `category`, `location`, `notes`, `status`, `createdAt`, `updatedAt`. Status values: `Available`, `In Use`, `Maintenance`. |
| `LabRequests/{requestId}` | Student requests for lab use | `studentId`, `student`, `studentEmail`, `lab`, `date`, `timeSlot`, `course`, `purpose`, `status`, `createdAt`; HOD review adds `reviewedBy`, `reviewedAt`. Status starts as `Pending` and can become `Approved` or `Rejected`. |
| `Meetings/{meetingId}` | Student requests to meet a teacher | `studentId`, `student`, `teacherId`, `teacher`, `date`, `time`, `purpose`, `status`, `createdAt`; status changes add `updatedBy`, `updatedAt`. |
| `Feedback/{feedbackId}` | Course/instructor feedback | `studentId`, display name or `Anonymous`, `anonymous`, `teacherId`, `teacher`, `course`, `rating`, `comments`, `createdAt`. Ratings are integers from 1 to 5. |
| `TeacherAvailability/{teacherUid}` | Availability owned by a teacher | `teacherId`, `days`, `startMinutes`, `endMinutes`, `updatedAt`. The document ID is the teacher UID. |

Timestamps written by services use Firestore server timestamps. Service methods convert timestamps to ISO-8601 strings when returning records to screens where needed. Firestore document IDs are returned as each record's `id` field in service results.

### 5.1 Data access by service

| Service | Responsibility |
|---|---|
| `AuthService` | Student Auth account creation and student profile creation. |
| `UserProfileService` | Read/update the signed-in user's profile and query the teacher directory. |
| `ResourceService` | Read, create, update, and delete resource records. |
| `LabRequestService` | Create student lab requests, retrieve role-scoped requests, and apply HOD decisions. |
| `MeetingService` | Create student meeting requests, retrieve role-scoped meetings, and update meeting status. |
| `FeedbackService` | Create student feedback and retrieve feedback for its author, the relevant teacher, or HOD. |
| `TeacherAvailabilityService` | Read and save the signed-in teacher's availability. |
| `AccountManagementService` | Call the trusted teacher-account Cloud Functions. |
| `confirmLogout` | Sign out through Firebase Authentication and return to login. |

## 6. Authorization model

Firestore Security Rules in `firestore.rules` derive the signed-in user's role and active status from `Users/{request.auth.uid}`. A profile must exist and be active before the corresponding user can use protected application data.

| Data / operation | Student | Teacher | HOD |
|---|---|---|---|
| Own user profile | Read; update permitted profile fields | Read; update permitted profile fields | Read; update permitted profile fields |
| Teacher directory | Read active teachers | Read active teachers | Read active and disabled teachers |
| Resources | Read | Read | Read, create, update, delete |
| Lab requests | Create and read own | No access | Read and approve/reject pending requests |
| Meetings | Create and read own | Read assigned meetings and update allowed statuses | Read all and update allowed statuses |
| Feedback | Create and read own | Read feedback for that teacher | Read all feedback |
| Teacher availability | Read | Read; create/update own document | Read |
| Create Teacher Auth account / disable or reactivate teacher | No | No | Through callable Cloud Functions only |

The rules also validate document fields and status transitions. For example, a student cannot write a lab request on behalf of another UID, change its initial status, or modify a role field in their profile. Teacher meeting updates are limited to the assigned teacher. Feedback is create-only from the client.

Anonymous feedback hides the student's display name from ordinary feedback display, but the document retains `studentId`; it is therefore not anonymous to privileged HOD users with access to the feedback records.

**Important:** Firestore rules evaluate the query and each document operation. Queries in the app must remain compatible with the rules' filters; do not loosen rules to make a failing query work. Update the query and rules together when changing access requirements.

## 7. Current screen organization

| Area | Key screens |
|---|---|
| Authentication | `login_screen.dart`, `auth/student_registration_screen.dart` |
| Student | `student/student_dashboard.dart`, `student/meeting_request_screen.dart`, `student/lab_requests_screen.dart`, `student/course_feedback_screen.dart`, `student/profile_screen.dart` |
| Teacher | `teacher/teacher_dashboard.dart`, `teacher/teacher_meetings_screen.dart`, `teacher/teacher_availability_screen.dart`, `teacher/teacher_feedback_screen.dart` |
| HOD | `hod/hod_dashboard_screen.dart`, `hod/hod_lab_requests_screen.dart`, `hod/hod_ratings_screen.dart`, `hod/hod_engagement_screen.dart`, `hod/teacher_account_management_screen.dart` |
| Shared | `shared/resources_screen.dart`, `shared/user_profile_screen.dart` |
| Reusable UI | `widgets/profile_avatar.dart` |

The screens contain presentation and interaction logic; Firestore read/write behavior is concentrated in the services listed above.

## 8. Local storage and migration notes

The application retains `shared_preferences` because `lib/widgets/profile_avatar.dart` stores the selected profile-avatar image locally on the device. The operational services for resources, lab requests, meetings, feedback, teacher availability, and profile details use Firestore in the current implementation.

Records that existed only in an earlier prototype's SharedPreferences storage are **not automatically migrated** to Firestore. If old test data must be retained, export and review it before clearing app data or uninstalling the old build. Avatar images remain device-local; use Firebase Storage if cross-device avatar synchronization is required.

## 9. Configuration and deployment

### Flutter client

- Firebase project: `consortium-4e3c6` (configured by `.firebaserc`).
- Firebase initialization: `lib/main.dart` and `lib/firebase_options.dart`.
- Relevant Flutter packages: `firebase_core`, `firebase_auth`, `cloud_firestore`, `cloud_functions`.
- Install/resolve dependencies with `flutter pub get`.
- Format and analyze with `dart format lib` and `flutter analyze`.

### Firestore rules and indexes

The paths are configured in `firebase.json`:

```powershell
firebase.cmd deploy --only firestore:rules,firestore:indexes
```

### Cloud Functions

The Functions source is in `functions/`, uses TypeScript and the Firebase Admin SDK, and is configured for Node.js 22. Build and deploy from the repository root:

```powershell
cd functions
npm.cmd install
npm.cmd run build
cd ..
firebase.cmd deploy --only functions
```

Deploying Cloud Functions requires the Firebase project to be on the Blaze (pay-as-you-go) plan. The Firebase project owner should review billing and approve the plan before deployment. Do not deploy functions from an untrusted developer account.

### First-time environment checklist

1. Confirm the CLI is signed into an account with access to `consortium-4e3c6`.
2. Confirm `.firebaserc` selects the intended project.
3. Ensure Email/Password is enabled in Firebase Authentication.
4. Create Firestore in the intended region; the region cannot be changed after database creation.
5. Bootstrap the first HOD Authentication user and matching `Users/{uid}` profile.
6. Deploy Firestore rules and indexes.
7. Obtain project-owner approval for Blaze billing, then deploy Cloud Functions.
8. Run the Flutter app and verify the student, teacher, and HOD workflows with separate test accounts.

## 10. Verification scenarios

Use dedicated test accounts and non-production data.

1. Register a student; confirm an Auth user and `Users/{uid}` profile are created with `role: student`.
2. Attempt a student profile write that changes `role` or `status`; confirm Firestore Rules reject it.
3. Sign in with the first HOD account; confirm the HOD dashboard loads.
4. From HOD Teacher Accounts, create a teacher; confirm both the Auth account and `Users/{teacherUid}` profile are created.
5. Use the password-reset flow for the new teacher; sign in and confirm the teacher dashboard loads.
6. Disable a teacher as HOD; confirm the teacher cannot sign in and the profile status becomes `disabled`. Reactivate and test again.
7. Submit a lab request and meeting request as a student; confirm the HOD and assigned teacher can see only the records permitted by their roles.
8. Submit feedback as a student; confirm the author, relevant teacher, and HOD see the appropriate feedback records.
9. Save teacher availability as a teacher; confirm active users can read it while only that teacher can modify it.
10. Confirm a disabled or missing-profile account cannot access protected Firestore data.

## 11. Design constraints and future work

- Add university-specific student eligibility validation (approved email domain, student number, or roster check) before opening registration broadly.
- Decide whether unverified student email addresses should be prevented from signing in; the current code sends verification email but does not enforce verification at login.
- Consider an explicit privileged-admin bootstrap/rotation procedure and a recovery procedure for a disabled HOD.
- Add automated Firestore Rules tests using the Firebase Emulator Suite before production changes to authorization rules.
- Add data export/import tooling if legacy SharedPreferences records need migration.
- Use Firebase Storage for avatars or other uploaded files that need to synchronize across devices.
- Add monitoring, backups, and a reviewed production data-retention policy before real university deployment.

---

**Architecture ownership note:** Update this document whenever collection names, service responsibilities, role permissions, account provisioning, or Firebase deployment configuration changes.
