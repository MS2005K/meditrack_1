import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/health_record.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/profile_widgets.dart';
import '../../widgets/state_views.dart';
import 'record_controller.dart';

class RecordDetailsView extends StatelessWidget {
  const RecordDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RecordController>();
    final id = (Get.arguments as HealthRecord).id;

    return Scaffold(
      appBar: const AppTopBar(title: 'Health Record'),
      body: Obx(() {
        final record = controller.byId(id);
        if (record == null) {
          return const EmptyView(
            icon: AppIcons.records,
            title: 'Record not found',
            message: 'It may have been deleted.',
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IconBadge(icon: AppIcons.records, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(record.title,
                            style: Theme.of(context).textTheme.titleLarge),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  InfoRow(
                      icon: AppIcons.info, label: 'Type', value: record.type),
                  InfoRow(
                      icon: AppIcons.calendarOutline,
                      label: 'Date',
                      value: Fmt.date(record.recordDate)),
                  if (record.provider != null)
                    InfoRow(
                        icon: AppIcons.doctor,
                        label: 'Doctor / lab',
                        value: record.provider!),
                  if (record.notes != null)
                    InfoRow(
                        icon: AppIcons.bio,
                        label: 'Notes',
                        value: record.notes!),
                ],
              ),
            ),
            if (record.hasImage) ...[
              const SizedBox(height: 16),
              _RecordPhoto(record: record),
            ],
            const SizedBox(height: 20),
            AppButton(
              label: 'Edit Record',
              icon: AppIcons.edit,
              onPressed: () => Get.toNamed(Routes.recordForm, arguments: record),
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Delete Record',
              icon: AppIcons.delete,
              kind: AppButtonKind.danger,
              onPressed: () async {
                final ok = await confirmDialog(
                  title: 'Delete record?',
                  message: 'This cannot be undone.',
                  confirmLabel: 'Delete',
                  icon: AppIcons.delete,
                  destructive: true,
                );
                if (ok && await controller.remove(record.id!)) {
                  Get.back();
                  AppSnack.success('Record deleted.');
                }
              },
            ),
          ],
        );
      }),
    );
  }
}

/// Authenticated photo of a record; tap to zoom and pinch.
class _RecordPhoto extends StatelessWidget {
  const _RecordPhoto({required this.record});
  final HealthRecord record;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: Get.find<RecordController>().photoOf(record),
      builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const SizedBox(
              height: 160, child: Center(child: CircularProgressIndicator()));
        }
        final bytes = snap.data;
        if (bytes == null) {
          return const Text('The photo could not be loaded. Check your connection.');
        }
        return GestureDetector(
          onTap: () => Get.to<void>(() => Scaffold(
                backgroundColor: Colors.black,
                appBar: AppBar(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    title: Text(record.title)),
                body: Center(
                    child: InteractiveViewer(
                        maxScale: 6, child: Image.memory(bytes))),
              )),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(bytes, fit: BoxFit.cover),
          ),
        );
      },
    );
  }
}
