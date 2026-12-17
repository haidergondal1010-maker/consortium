import 'package:material_ui/material_ui.dart';

/// Standardized refresh affordance for app bars and compact section headers.
class RefreshActionButton extends StatelessWidget {
  const RefreshActionButton({
    required this.onPressed,
    this.tooltip = 'Refresh',
    this.compact = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final String tooltip;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      padding: EdgeInsets.all(compact ? 6 : 8),
      iconSize: compact ? 19 : 21,
      icon: const Icon(Icons.refresh_rounded),
    );
  }
}
