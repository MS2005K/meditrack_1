import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/state_views.dart';
import 'record_controller.dart';

class RecordsView extends GetView<RecordController> {
  const RecordsView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const AppTopBar(title: 'Health Records'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.recordForm),
        icon: const Icon(AppIcons.add),
        label: const Text('Add'),
      ),
      body: Obx(() => StatusBody(
            status: controller.status.value,
            error: controller.errorText.value,
            isEmpty: controller.items.isEmpty,
            onRetry: controller.load,
            empty: EmptyView(
              icon: AppIcons.records,
              title: 'No health records yet',
              message: 'Keep lab reports, prescriptions and notes in one place.',
              actionLabel: 'Add record',
              onAction: () => Get.toNamed(Routes.recordForm),
            ),
            child: RefreshIndicator(
              onRefresh: () => controller.load(silent: true),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                itemCount: controller.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final record = controller.items[i];
                  return AppCard(
                    onTap: () =>
                        Get.toNamed(Routes.recordDetails, arguments: record),
                    child: Row(
                      children: [
                        const IconBadge(icon: AppIcons.records, size: 48),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(record.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.titleMedium),
                              Text(
                                  '${record.type} · ${Fmt.date(record.recordDate)}',
                                  style: theme.bodySmall),
                            ],
                          ),
                        ),
                        const Icon(AppIcons.chevron),
                      ],
                    ),
                  );
                },
              ),
            ),
          )),
    );
  }
}
