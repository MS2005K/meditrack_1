import 'package:flutter/material.dart';

import '../../widgets/app_card.dart';
import '../../widgets/app_top_bar.dart';

/// Privacy policy and terms of use (plain text; review before publishing).
class PrivacyView extends StatelessWidget {
  const PrivacyView({super.key});

  static const _sections = [
    (
      'What we store',
      'Your account details (name, email, optional phone and bio) and the '
          'medicines, reminders, appointments and health records you enter.'
    ),
    (
      'How it is protected',
      'Sign-in is handled by Firebase Authentication. Your data is only '
          'accessible to your own account, and passwords are never stored by '
          'MediTrack.'
    ),
    (
      'AI assistant',
      'Messages you send to the assistant are processed by an AI service to '
          'produce a reply. Do not enter emergency situations or sensitive '
          'identifiers in the chat.'
    ),
    (
      'Not medical advice',
      'MediTrack helps you organise health information. It does not diagnose, '
          'prescribe or replace a doctor. In an emergency, call your local '
          'emergency number.'
    ),
    (
      'Your control',
      'You can edit your information at any time and permanently delete your '
          'account and data from Profile > Delete Account.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const AppTopBar(title: 'Privacy & Terms'),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: _sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_sections[i].$1, style: theme.titleMedium),
              const SizedBox(height: 6),
              Text(_sections[i].$2, style: theme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
