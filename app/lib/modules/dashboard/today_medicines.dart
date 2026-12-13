import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/dose_state.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/dose_log.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/profile_widgets.dart';
import '../shell/shell_controller.dart';
import '../notifications/notification_controller.dart';
import 'dose_controller.dart';
import 'home_controller.dart';

/// "Today's Medicines" on the Home screen: what to take today, in time order.
/// Each dose can be marked Taken or Skipped; a dose left unmarked for 30
/// minutes after its time shows as Missed (it can still be marked as taken).
class TodayMedicines extends StatefulWidget {
  const TodayMedicines({super.key, required this.controller});

  final HomeController controller;

  @override
  State<TodayMedicines> createState() => _TodayMedicinesState();
}

class _TodayMedicinesState extends State<TodayMedicines> {
  final _doses = Get.find<DoseController>();
  late final Stream<DateTime> _clock =
      Stream.periodic(const Duration(seconds: 5), (_) => DateTime.now())
          .asBroadcastStream();
  StreamSubscription<DateTime>? _sub;
  final _announced = <String>{};

  @override
  void initState() {
    super.initState();
    _sub = _clock.listen(_announceDue);
    // Also check right away: the user may open the app just after a dose time.
    WidgetsBinding.instance.addPostFrameCallback((_) => _announceDue(DateTime.now()));
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// App is open: show an in-app banner the moment a dose becomes due, so the
  /// user sees it even if the phone's notification is hidden or muted.
  void _announceDue(DateTime now) {
    for (final d in widget.controller.todaysDoses) {
      final time = d.time;
      if (time == null) continue;
      final key = '${d.medicine.id}|${Fmt.dateKey(now)}|$time';
      if (_announced.contains(key)) continue;
      if (_doses.logFor(d.medicine.id!, time) != null) continue;
      final parts = time.split(':');
      final at = DateTime(now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
      final late = now.difference(at);
      if (late.isNegative) continue;
      _announced.add(key);
      // Alarm time has passed: keep it in the Notifications list (even if the
      // phone fired it while the app was closed).
      Get.find<NotificationController>().record(
          'Time for ${d.medicine.name}', '${d.medicine.dosage} at $time');
      if (late > const Duration(minutes: 5)) continue;
      AppSnack.banner(
        'Time to take ${d.medicine.name}',
        '${d.medicine.dosage} at $time. Tap to mark it taken.',
        onTap: () => _doses.mark(d.medicine.id!, time, DoseStatus.taken),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DateTime>(
      stream: _clock,
      initialData: DateTime.now(),
      builder: (context, snapshot) => Obx(() {
        final now = snapshot.data!;
        final doses = widget.controller.todaysDoses;
        final states = [
          for (final d in doses)
            doseState(
              time: d.time,
              logged: _doses.logFor(d.medicine.id!, d.time)?.status,
              now: now,
            ),
        ];
        final nextIndex = states.indexWhere(
            (s) => s == DoseState.upcoming || s == DoseState.due);
        final missed = states.where((s) => s == DoseState.missed).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: "Today's Medicines",
              actionLabel: 'See all',
              onAction: () =>
                  Get.find<ShellController>().goTo(ShellController.medicines),
            ),
            const SizedBox(height: 8),
            if (missed > 0) ...[
              _MissedBanner(count: missed),
              const SizedBox(height: 10),
            ],
            if (doses.isEmpty)
              _EmptyToday(
                  hasMedicines: widget.controller.medicines.items.isNotEmpty)
            else
              for (var i = 0; i < doses.length; i++) ...[
                _DoseTile(
                  dose: doses[i],
                  state: states[i],
                  isNext: i == nextIndex,
                  log: _doses.logFor(doses[i].medicine.id!, doses[i].time),
                  doses: _doses,
                ),
                if (i != doses.length - 1) const SizedBox(height: 10),
              ],
          ],
        );
      }),
    );
  }
}

class _MissedBanner extends StatelessWidget {
  const _MissedBanner({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(AppIcons.error, color: AppColors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              count == 1
                  ? 'You missed 1 dose today. Mark it if you took it.'
                  : 'You missed $count doses today. Mark them if you took them.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoseTile extends StatelessWidget {
  const _DoseTile({
    required this.dose,
    required this.state,
    required this.isNext,
    required this.log,
    required this.doses,
  });

  final TodayDose dose;
  final DoseState state;
  final bool isNext;
  final DoseLog? log;
  final DoseController doses;

  Color get _accent => switch (state) {
        DoseState.taken => AppColors.success,
        DoseState.missed => AppColors.error,
        DoseState.skipped => AppColors.textSecondary,
        DoseState.anytime => AppColors.secondary,
        DoseState.due || DoseState.upcoming => AppColors.primary,
      };

  String get _label => switch (state) {
        DoseState.taken => 'Taken',
        DoseState.skipped => 'Skipped',
        DoseState.missed => 'Missed',
        DoseState.due => 'Due now',
        DoseState.upcoming => isNext ? 'Next' : '',
        DoseState.anytime => '',
      };

  /// Taken/Skip buttons are offered while a dose is due, missed or untimed.
  bool get _canMark =>
      state == DoseState.due || state == DoseState.missed || state == DoseState.anytime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final medicine = dose.medicine;
    final time = dose.time;
    final timeText =
        time == null ? 'Any time' : Fmt.time(context, Fmt.parseTimeKey(time));
    final highlighted = state == DoseState.due || (isNext && state == DoseState.upcoming);
    final detail = [
      medicine.dosage,
      if (medicine.instructions != null) medicine.instructions!,
    ].join(' · ');
    final finished = state == DoseState.taken || state == DoseState.skipped;

    return Opacity(
      opacity: finished ? 0.7 : 1,
      child: AppCard(
        color: state == DoseState.missed
            ? AppColors.errorLight
            : highlighted
                ? AppColors.primaryLight
                : AppColors.surface,
        onTap: () => Get.toNamed(Routes.medicineDetails, arguments: medicine),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 74,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: highlighted || state == DoseState.missed
                        ? _accent
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    timeText,
                    textAlign: TextAlign.center,
                    style: theme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: highlighted || state == DoseState.missed
                          ? Colors.white
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(medicine.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.titleMedium),
                      const SizedBox(height: 2),
                      Text(detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.bodySmall),
                    ],
                  ),
                ),
                if (_label.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (state == DoseState.taken)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(AppIcons.check, size: 18, color: AppColors.success),
                        ),
                      Text(_label,
                          style: theme.labelMedium?.copyWith(
                              color: _accent, fontWeight: FontWeight.w700)),
                    ],
                  )
                else
                  const Icon(AppIcons.chevron, color: AppColors.textSecondary),
              ],
            ),
            if (_canMark) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          doses.mark(medicine.id!, time, DoseStatus.skipped),
                      child: const Text('Skip'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          doses.mark(medicine.id!, time, DoseStatus.taken),
                      icon: const Icon(AppIcons.check, size: 18),
                      label: Text(state == DoseState.missed ? 'I took it' : 'Taken'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyToday extends StatelessWidget {
  const _EmptyToday({required this.hasMedicines});

  final bool hasMedicines;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: hasMedicines ? null : () => Get.toNamed(Routes.medicineForm),
      child: Row(
        children: [
          const IconBadge(icon: AppIcons.medicine, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              hasMedicines
                  ? 'Nothing to take today. Enjoy your day!'
                  : 'No medicines yet. Tap to add your first one.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
