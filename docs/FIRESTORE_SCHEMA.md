# Firestore data model

Collection names are case-sensitive. In particular, the user profile collection is `Users` with a capital U. The collection names below are taken from the app services and the checked-in Firestore rules; fields may vary by workflow and should be validated against the service and rule before changing a schema.

| Collection | Purpose |
|---|---|
| `Users` | User profiles for students, teachers, and HOD accounts. Document IDs match Firebase Authentication UIDs. |
| `StudentRollNumbers` | Unique normalized roll-number reservations for student applications. |
| `Resources` | Department equipment and shared resource records. |
| `LabRequests` | Student requests for labs/equipment, reviewed by the HOD. |
| `Meetings` | Student-to-teacher meeting requests and their status. |
| `TeacherMeetingBlocks` | Reserved teacher time blocks associated with meeting requests. |
| `TeacherAvailability` | Availability windows configured by teachers. |
| `Feedback` | Student feedback associated with courses and teachers. |
| `Courses` | Course catalogue and teacher UID assignments. |
| `SemesterCourseAssignments` | Semester/session course assignment records used by timetable and feedback workflows. |
| `TimetableImports` | Metadata for imported timetable batches, keyed by session/semester. |
| `TimetableEntries` | Individual class schedule entries. |

## Access-control principles

- Authentication alone does not grant application access; a matching active profile in `Users` is required.
- Student self-registration creates a pending student profile. Only the HOD can approve or reject it.
- Students can access their own protected records and role-appropriate timetable/feedback workflows.
- Teachers access assigned teaching and meeting workflows.
- HOD-only operations include account administration, application review, course management, resource management, and timetable import.
- Profile role, status, and identity fields must not be writable by an ordinary user.

## Indexes

The checked-in `firestore.indexes.json` currently defines composite indexes for:

- `Users`: role + status.
- `Courses`: status + `teacherIds` array membership.
- `TeacherMeetingBlocks`: teacherId + date + status.

When Firestore reports a missing composite index, verify that the query is intentional, add the required index to `firestore.indexes.json`, and deploy it with the Firestore indexes command in [Firebase setup](FIREBASE_SETUP.md).
