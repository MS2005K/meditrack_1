import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_top_bar.dart';
import 'notification_prefs_controller.dart';

class NotificationPrefsView extends GetView<NotificationPrefsController> {
  const NotificationPrefsView({super.key});

  static const _items = [
    (NotificationPrefsController.medicineReminders, 'Medicine reminders',
        'Alerts when it is time to take a medicine', AppIcons.reminder),
    (NotificationPrefsController.appointmentReminders, 'Appointment reminders',
        'Alerts before your doctor visits', AppIcons.calendar),
    (NotificationPrefsController.healthTips, 'Health tips',
        'Occasional wellbeing suggestions', AppIcons.tips),
    (NotificationPrefsController.push, 'Push notifications',
        'Updates sent from MediTrack', AppIcons.notifications),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Notification Preferences'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('Saved on this device.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Obx(() => Column(
                  children: [
                    for (var i = 0; i < _items.length; i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: Icon(_items[i].$4),
                        title: Text(_items[i].$2),
                        subtitle: Text(_items[i].$3),
                        value: controller.values[_items[i].$1] ?? true,
                        onChanged: (v) => controller.set(_items[i].$1, v),
                      ),
                    ],
                  ],
                )),
          ),
        ],
      ),
    );
  }
}
