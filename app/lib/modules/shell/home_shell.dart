import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../ai_assistant/assistant_view.dart';
import '../appointments/appointments_view.dart';
import '../dashboard/home_view.dart';
import '../medicines/medicines_view.dart';
import '../health_records/records_view.dart';
import 'shell_controller.dart';

/// Main screen after login: five tabs with a bottom navigation bar.
/// The profile is not a tab; it opens from the avatar on the Home screen.
/// Tabs are built the first time they are opened and then kept alive.
class HomeShell extends GetView<ShellController> {
  const HomeShell({super.key});

  static const _pages = <Widget>[
    HomeView(),
    MedicinesView(),
    AppointmentsView(),
    RecordsView(),
    AssistantView(),
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final index = controller.index.value;
      return PopScope(
        // Back from another tab returns to Home before leaving the app.
        canPop: index == ShellController.home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.goTo(ShellController.home);
        },
        child: Scaffold(
          body: IndexedStack(
            index: index,
            children: [
              for (var i = 0; i < _pages.length; i++)
                controller.visited.contains(i) ? _pages[i] : const SizedBox.shrink(),
            ],
          ),
          // Labels never grow with the font size, so they stay on one line.
          bottomNavigationBar: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.0,
            child: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: controller.goTo,
            destinations: const [
              NavigationDestination(
                icon: Icon(AppIcons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(AppIcons.medicine),
                label: 'Medicines',
              ),
              NavigationDestination(
                icon: Icon(AppIcons.calendar),
                label: 'Visits',
              ),
              NavigationDestination(
                icon: Icon(AppIcons.records),
                label: 'Records',
              ),
              NavigationDestination(
                icon: Icon(AppIcons.chat),
                label: 'AI Chat',
              ),
            ],
          ),
          ),
        ),
      );
    });
  }
}
