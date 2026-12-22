import 'package:flutter/material.dart';

import '../../widgets/driver/driver_bottom_nav.dart';
import '../../widgets/driver/driver_ui.dart';
import 'driver_assignment_view.dart';
import 'driver_home_view.dart';
import 'driver_operation_view.dart';
import 'driver_profile_view.dart';

/// Driver shell: the four bottom-navigation tabs.
/// Same pattern as the student HomeView (IndexedStack + bottom nav).
class DriverMainView extends StatefulWidget {
  const DriverMainView({super.key});

  @override
  State<DriverMainView> createState() => _DriverMainViewState();
}

class _DriverMainViewState extends State<DriverMainView> {
  int currentIndex = 0;

  void _goToTab(int index) {
    setState(() {
      currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DriverColors.background,
      body: IndexedStack(
        index: currentIndex,
        children: [
          DriverHomeView(onNavigate: _goToTab),
          DriverAssignmentView(onNavigate: _goToTab),
          const DriverOperationView(),
          DriverProfileView(onNavigate: _goToTab),
        ],
      ),
      bottomNavigationBar: DriverBottomNav(
        currentIndex: currentIndex,
        onTap: _goToTab,
      ),
    );
  }
}
