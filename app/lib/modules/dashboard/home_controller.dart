import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/app_icons.dart';
import '../../data/models/appointment.dart';
import '../../data/models/medicine.dart';
import '../appointments/appointment_controller.dart';
import '../health_records/record_controller.dart';
import '../medicines/medicine_controller.dart';
import '../reminders/reminder_controller.dart';

/// One line in "Recent Activity" (built from the user's real data).
class ActivityItem {
  const ActivityItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.time,
    required this.route,
    required this.arguments,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final DateTime time;
  final String route;
  final Object? arguments;
}

/// One medicine to take today. [time] is "HH:mm", or null when the medicine
/// has no reminder times (take it any time today).
class TodayDose {
  const TodayDose(this.medicine, this.time);

  final Medicine medicine;
  final String? time;
}

/// Read-only summary of the other controllers; owns no data itself.
class HomeController extends GetxController {
  final MedicineController medicines = Get.find();
  final AppointmentController appointments = Get.find();
  final RecordController records = Get.find();
  final ReminderController reminders = Get.find();

  int get activeMedicines => medicines.activeCount;
  int get recordCount => records.items.length;
  Appointment? get nextAppointment => appointments.next;

  /// Everything to take today: active medicines, one entry per enabled
  /// reminder time that repeats on today's weekday (ISO: Monday = 1). A
  /// medicine with no reminders at all is listed once without a time; a
  /// medicine whose reminders do not include today is left out.
  List<TodayDose> get todaysDoses {
    final now = DateTime.now();
    final doses = <TodayDose>[];
    for (final medicine in medicines.items) {
      if (!medicine.isActiveOn(now)) continue;
      final all = reminders.forMedicine(medicine.id!);
      if (all.isEmpty) {
        doses.add(TodayDose(medicine, null));
        continue;
      }
      for (final r in all) {
        if (r.enabled && r.days.contains(now.weekday)) {
          doses.add(TodayDose(medicine, r.time));
        }
      }
    }
    doses.sort((a, b) {
      if (a.time == null && b.time == null) {
        return a.medicine.name.compareTo(b.medicine.name);
      }
      if (a.time == null) return 1;
      if (b.time == null) return -1;
      return a.time!.compareTo(b.time!);
    });
    return doses;
  }

  List<ActivityItem> get recentActivity {
    final all = <ActivityItem>[
      for (final m in medicines.items)
        ActivityItem(
          title: m.name,
          subtitle: 'Medicine · ${m.dosage}',
          icon: AppIcons.medicine,
          time: m.updatedAt,
          route: Routes.medicineDetails,
          arguments: m,
        ),
      for (final a in appointments.items)
        ActivityItem(
          title: 'Appointment with ${a.doctorName}',
          subtitle: 'Appointment',
          icon: AppIcons.calendar,
          time: a.updatedAt,
          route: Routes.appointmentForm,
          arguments: a,
        ),
      for (final r in records.items)
        ActivityItem(
          title: r.title,
          subtitle: 'Health record · ${r.type}',
          icon: AppIcons.records,
          time: r.updatedAt,
          route: Routes.recordDetails,
          arguments: r,
        ),
    ]..sort((a, b) => b.time.compareTo(a.time));
    return all.take(4).toList();
  }

  /// Generic wellbeing reminders (static content, not user data).
  static const tips = [
    ('Stay hydrated', 'Keep a water bottle nearby and sip through the day.'),
    ('Keep a routine', 'Taking medicines at the same time helps you remember.'),
    ('Bring your records', 'Carry your latest records to every appointment.'),
    ('Sleep well', 'Regular sleep supports your overall health.'),
  ];
}
