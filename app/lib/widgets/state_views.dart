import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../core/constants/app_icons.dart';
import '../core/utils/load_status.dart';
import 'app_button.dart';
import 'app_card.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _CenteredMessage(
      icon: icon,
      iconColor: AppColors.primary,
      iconBackground: AppColors.primaryLight,
      title: title,
      message: message,
      actionLabel: actionLabel,
      actionIcon: AppIcons.add,
      onAction: onAction,
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _CenteredMessage(
      icon: AppIcons.error,
      iconColor: AppColors.error,
      iconBackground: AppColors.errorLight,
      title: 'Something went wrong',
      message: message,
      actionLabel: 'Try again',
      actionIcon: AppIcons.retry,
      onAction: onRetry,
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    required this.actionIcon,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final IconData actionIcon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(
              icon: icon,
              color: iconColor,
              background: iconBackground,
              size: 72,
            ),
            const SizedBox(height: 20),
            Text(title, style: theme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: theme.bodySmall, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 200,
                child: AppButton(
                  label: actionLabel!,
                  icon: actionIcon,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Chooses loading / error / empty / content from a [LoadStatus].
/// Put it inside an `Obx` so it rebuilds only when those values change.
class StatusBody extends StatelessWidget {
  const StatusBody({
    super.key,
    required this.status,
    required this.isEmpty,
    required this.onRetry,
    required this.empty,
    required this.child,
    this.error,
  });

  final LoadStatus status;
  final String? error;
  final bool isEmpty;
  final VoidCallback onRetry;
  final Widget empty;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case LoadStatus.loading:
        return const LoadingView();
      case LoadStatus.error:
        return ErrorView(
          message: error ?? 'Please check your connection and try again.',
          onRetry: onRetry,
        );
      case LoadStatus.success:
        return isEmpty ? empty : child;
    }
  }
}
