import 'package:material_ui/material_ui.dart';

/// Consistent compact bottom navigation for the primary role dashboards.
/// Labels are shown only for the selected destination to prevent crowding on
/// narrow phones while preserving accessible destination names.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      height: 72,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFDCE6F5),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      destinations: destinations,
    );
  }
}
