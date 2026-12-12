import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_top_bar.dart';
import 'appearance_controller.dart';

class AppearanceView extends GetView<AppearanceController> {
  const AppearanceView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Text Size'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('Choose a comfortable reading size.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          Obx(() => Column(
                children: [
                  for (final option in AppearanceController.options.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        onTap: () => controller.setScale(option.value),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                option.key,
                                style: TextStyle(
                                  fontSize: 16 * option.value,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (controller.scale.value == option.value)
                              const Icon(AppIcons.check,
                                  color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                ],
              )),
        ],
      ),
    );
  }
}
