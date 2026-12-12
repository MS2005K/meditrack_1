import 'package:flutter/material.dart';

import '../../core/services/maps_launcher.dart';
import '../../widgets/app_snack.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/appointment.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/state_views.dart';
import 'appointment_controller.dart';

class AppointmentsView extends StatefulWidget {
  const AppointmentsView({super.key});

  @override
  State<AppointmentsView> createState() => _AppointmentsViewState();
}

class _AppointmentsViewState extends State<AppointmentsView> {
  final _controller = Get.find<AppointmentController>();
  bool _showPast = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Appointments', showBack: false),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.appointmentForm),
        icon: const Icon(AppIcons.add),
        label: const Text('Add'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Upcoming')),
                  ButtonSegment(value: true, label: Text('Past')),
                ],
                selected: {_showPast},
                onSelectionChanged: (s) => setState(() => _showPast = s.first),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              final list = _showPast ? _controller.past : _controller.upcoming;
              return StatusBody(
                status: _controller.status.value,
                error: _controller.errorText.value,
                isEmpty: list.isEmpty,
                onRetry: _controller.load,
                empty: EmptyView(
                  icon: AppIcons.calendarOutline,
                  title: _showPast ? 'No past appointments' : 'No upcoming appointments',
                  message: _showPast
                      ? 'Completed and cancelled visits appear here.'
                      : 'Add a doctor visit so you never miss it.',
                  actionLabel: _showPast ? null : 'Add appointment',
                  onAction: () => Get.toNamed(Routes.appointmentForm),
                ),
                child: RefreshIndicator(
                  onRefresh: () => _controller.load(silent: true),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _AppointmentCard(appointment: list[i]),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final when = appointment.scheduledAt;
    final details = [appointment.specialty, appointment.location]
        .whereType<String>()
        .join(' · ');
    return AppCard(
      onTap: () => Get.toNamed(Routes.appointmentForm, arguments: appointment),
      child: Row(
        children: [
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Text(DateFormat('MMM').format(when).toUpperCase(),
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary)),
                Text('${when.day}', style: theme.titleLarge),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(appointment.doctorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.titleMedium),
                if (details.isNotEmpty)
                  Text(details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(AppIcons.time,
                        size: 15, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(Fmt.time(context, TimeOfDay.fromDateTime(when)),
                        style: theme.bodySmall),
                    if (appointment.status != Appointment.upcoming) ...[
                      const SizedBox(width: 8),
                      Text(
                        appointment.status == Appointment.cancelled
                            ? 'Cancelled'
                            : 'Completed',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: appointment.status == Appointment.cancelled
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (appointment.location != null &&
              appointment.status == Appointment.upcoming)
            IconButton(
              tooltip: 'Directions',
              icon: const Icon(AppIcons.directions, color: AppColors.primary),
              onPressed: () async {
                if (!await MapsLauncher.directions(appointment.location!)) {
                  AppSnack.error('No maps app found to open directions.');
                }
              },
            )
          else
            const Icon(AppIcons.chevron, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
