import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_icons.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_top_bar.dart';

class FaqsView extends StatelessWidget {
  const FaqsView({super.key});

  static const _faqs = [
    (
      'How do I add a medicine?',
      'Open the Medicines tab and tap Add. Enter the name, dosage and start date, then save.'
    ),
    (
      'How do reminders work?',
      'Open a medicine, tap Add under Reminders, choose a time and the days to repeat.'
    ),
    (
      'Where do I keep my lab reports?',
      'Use Health Records (Profile > Health Records) to save titles, dates and notes.'
    ),
    (
      'Can the AI assistant give medical advice?',
      'No. It explains how to use MediTrack and general terms only. Ask a doctor for medical advice.'
    ),
    (
      'How do I delete my account?',
      'Go to Profile and tap Delete Account. This permanently removes your data.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'FAQs & Help'),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: _faqs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => AppCard(
          padding: EdgeInsets.zero,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              title: Text(_faqs[i].$1,
                  style: Theme.of(context).textTheme.titleSmall),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(_faqs[i].$2)],
            ),
          ),
        ),
      ),
    );
  }
}

class ContactSupportView extends StatelessWidget {
  const ContactSupportView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const AppTopBar(title: 'Contact Support'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          AppCard(
            child: Column(
              children: [
                const IconBadge(icon: AppIcons.support, size: 64),
                const SizedBox(height: 14),
                Text('We are happy to help', style: theme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  'Email us and describe your problem. Do not include passwords or sensitive medical details.',
                  textAlign: TextAlign.center,
                  style: theme.bodySmall,
                ),
                const SizedBox(height: 14),
                const SelectableText(
                  AppConstants.supportEmail,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: 'Copy email address',
                  icon: AppIcons.email,
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: AppConstants.supportEmail),
                    );
                    AppSnack.success('Email address copied.');
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
