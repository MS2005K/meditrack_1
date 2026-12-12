import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_spacing.dart';

enum AppButtonKind { primary, secondary, danger }

/// One button for the whole app: primary (filled blue), secondary (outlined)
/// and danger (light red, e.g. "Delete Account"). Shows a spinner while
/// [isLoading] and ignores taps so a form cannot be submitted twice.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final shape = RoundedRectangleBorder(borderRadius: AppRadius.card);
    const size = Size.fromHeight(54);

    final child = isLoading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: kind == AppButtonKind.primary
                  ? Colors.white
                  : AppColors.primary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    switch (kind) {
      case AppButtonKind.primary:
        return ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            minimumSize: size,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
            disabledForegroundColor: Colors.white,
            elevation: 0,
            shape: shape,
            textStyle: Theme.of(context).textTheme.labelLarge,
          ),
          child: child,
        );
      case AppButtonKind.secondary:
        return OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            minimumSize: size,
            foregroundColor: AppColors.primary,
            backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.primary, width: 1.2),
            shape: shape,
            textStyle: Theme.of(context).textTheme.labelLarge,
          ),
          child: child,
        );
      case AppButtonKind.danger:
        return ElevatedButton(
          onPressed: enabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            minimumSize: size,
            backgroundColor: AppColors.errorLight,
            foregroundColor: AppColors.error,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.card,
              side: const BorderSide(color: Color(0xFFF6C4C1)),
            ),
            textStyle: Theme.of(context).textTheme.labelLarge,
          ),
          child: child,
        );
    }
  }
}
