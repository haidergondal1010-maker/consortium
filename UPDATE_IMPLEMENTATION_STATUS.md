# Consortium update implementation status

This archive includes a first implementation pass for the requested update.

## Implemented in this pass
- Student timetable lookup now normalizes semester labels (for example `5`, `5th`, `Semester 5`) and scopes results to the student's academic session when the profile has one. If multiple sessions exist and the profile has no session, it reports that the HOD must assign the session instead of mixing cohorts.
- HOD student-application cards now provide an edit dialog for name, roll number, semester, academic session, and department.
- Student/teacher self-profile name is read-only; the settings/profile screen includes a Firebase password-reset email action. The HOD is the intended owner of name changes.
- Meeting requests require a non-empty reason in both the request UI and MeetingService.
- Meeting time choices are filtered by the teacher's configured meeting days/time window and exclude overlapping timetable classes. A teacher without configured availability has no selectable slots.
- Timetable screen already includes filters for academic session, subject, teacher, and semester; those filters apply to HOD/teacher timetable views as relevant.
- Persistent dismissible modal popup component is retained for app messages.

## Still requires implementation / verification
- Local scheduled class notifications with configurable 5–30 minute lead time, opt-out, notification channel/icon, and delivery while the app is terminated are not yet implemented in this pass. Closed-app reminders require native Android/iOS scheduling configuration and device permission testing; a server push approach additionally needs a trusted scheduler/backend.
- The HOD five-destination adaptive bottom/left navigation rail and a full IndexedStack navigation/back-stack refactor are not yet implemented.
- HOD analytics still need richer activity/meeting detail views beyond existing summary counts.
- Dedicated meeting history/archive screen and additional per-section filters outside the timetable still need implementation.
- Teacher-name editing should be added to HOD teacher account management; student-name editing is available in Student Applications.
- Back-button behavior needs native Android/iOS verification and platform-specific backgrounding implementation.

## Important data setup
For reliable student timetable results, each student `Users/{uid}` document should include `semester` and, where multiple cohorts share a semester, `session` (or `academicSession`) matching the timetable rows. HODs can set this with the new Edit application action. Timetable rows should include `semester`, `session`, `teacherId`, `courseTitle`/`courseCode`, `day`, `startTime`, and `endTime`.

## Validation
The source archive was inspected and updated, and the ZIP structure is checked. Flutter/Dart SDK is not installed in the packaging environment, so `flutter pub get`, `dart format`, `flutter analyze`, `flutter test`, Android build, and iOS build must be run on the developer machine before deployment.
