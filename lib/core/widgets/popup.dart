import 'package:material_ui/material_ui.dart';

/// Displays app feedback in a modal that remains visible until the user taps OK.
Future<void> showPopup(BuildContext context, SnackBar message) async {
  if (!context.mounted)
  {
    return;
  }
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.info_outline_rounded),
      content: message.content,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
