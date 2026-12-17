Consortium – Student Application Edit Dialog Fix

This update changes:
  lib/screens/hod/student_applications_screen.dart

The HOD "Edit student application" dialog now uses AlertDialog's scrollable
layout, explicit safe-area handling, responsive dialog insets, and extra field
scroll padding. When the Android keyboard opens, the form can scroll rather than
forcing the popup off-screen or overflowing. Cancel and Save remain in the
AlertDialog actions area.

Apply the full ZIP by extracting it to a new folder, or apply the small patch
ZIP by copying its lib folder into your existing project and replacing the
file when prompted.

After applying, run:
  dart format lib/screens/hod/student_applications_screen.dart
  flutter analyze
  flutter run -d <your-device-id>

This environment does not have Flutter/Dart installed, so the changed file has
not been compiled or tested on a physical device here.
