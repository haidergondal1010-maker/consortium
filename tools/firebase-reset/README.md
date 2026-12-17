# Consortium Firebase reset

This utility removes existing application data from the configured Firebase project while preserving teacher and HOD accounts.

## What it preserves

- `Users/{uid}` documents whose `role` is `teacher` or `hod`
- The Firebase Authentication accounts whose UIDs match those preserved profiles

## What it deletes

- All other Firebase Authentication accounts
- All other `Users` profiles
- Every other top-level Firestore collection, recursively including nested subcollections

This intentionally clears resources, requests, feedback, availability, courses, timetable imports/entries, roll-number reservations, and any additional application collections. Teachers and HODs will remain, but their course assignments, availability, and other operational records will be cleared.

## Requirements

- Node.js 18 or newer
- A Firebase Admin service-account credential for the correct project
- Permission to list/delete Firebase Authentication users and read/delete Firestore data

Never put the service-account JSON in source control or share it.

## 1. Configure credentials (PowerShell)

Download a service-account key from Firebase Console > Project settings > Service accounts. Store it outside this project, then run:

```powershell
$env:GOOGLE_APPLICATION_CREDENTIALS="C:\secure\consortium-admin-key.json"
$env:FIREBASE_PROJECT_ID="consortium-4e3c6"
npm install
```

Run these commands from this folder (`tools/firebase-reset`).

## 2. Preview first (no changes)

```powershell
npm run reset:preview
```

Check the project ID, preserved teacher/HOD profile count, Auth deletion count, and collections listed. The default mode never deletes anything.

## 3. Execute the reset

Only after confirming the preview is for the intended Firebase project:

```powershell
npm run reset:execute
```

This is destructive and cannot be undone by the script. Export/backup Firestore data first if you may need it later.

## 4. Verify

In Firebase Console:

1. Authentication > Users: only the HOD and teacher accounts should remain.
2. Firestore > Data > `Users`: only teacher/HOD profile documents should remain.
3. Other application collections should be empty/absent.

Then reopen Consortium and create fresh student accounts. Student registration should go directly to HOD approval without email verification.
