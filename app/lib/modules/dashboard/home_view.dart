import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/profile_widgets.dart';
import '../authentication/auth_controller.dart';
import '../notifications/notification_controller.dart';
import '../shell/shell_controller.dart';
import 'home_controller.dart';
import 'today_medicines.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const _Header(),
            const SizedBox(height: 18),
            AppCard(
              onTap: () => Get.toNamed(Routes.search),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(AppIcons.search, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Search medicines, appointments, records',
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _HeroCard(),
            const SizedBox(height: 18),
            _Summary(controller: controller),
            const SizedBox(height: 22),
            TodayMedicines(controller: controller),
            const SizedBox(height: 22),
            const _QuickActions(),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Health Tips'),
            const SizedBox(height: 8),
            const _TipsStrip(),
            const SizedBox(height: 18),
            const SectionHeader(title: 'Recent Activity'),
            const SizedBox(height: 8),
            _RecentActivity(controller: controller),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  static String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning!';
    if (hour < 17) return 'Good afternoon!';
    return 'Good evening!';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final notifications = Get.find<NotificationController>();
    final theme = Theme.of(context).textTheme;
    return Row(
      children: [
        GestureDetector(
          onTap: () => Get.toNamed(Routes.profile),
          child: Obx(() =>
              UserAvatar(name: auth.currentUser.value?.name ?? '', radius: 24)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Obx(() => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_greeting(), style: theme.bodySmall),
                  const SizedBox(height: 2),
                  Text('Hello, ${auth.currentUser.value?.firstName ?? ''}! 👋',
                      style: theme.titleLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              )),
        ),
        Obx(() {
          final unread = notifications.unreadCount;
          return IconButton(
            tooltip: 'Notifications',
            onPressed: () => Get.toNamed(Routes.notifications),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(AppIcons.notificationsOutline,
                  color: AppColors.primary, size: 28),
            ),
          );
        }),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: AppRadius.large,
        boxShadow: AppShadows.card,
      ),
      child: LayoutBuilder(
        builder: (context, box) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Health,\nOur Priority',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text('Stay Healthy, Stay Happy',
                    style: TextStyle(color: Color(0xE6FFFFFF))),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () => Get.toNamed(Routes.medicineForm),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Add Medicine'),
                ),
              ],
            ),
          ),
          // The logo is decoration: drop it on narrow screens to give the text room.
          if (box.maxWidth >= 300) const Opacity(opacity: 0.9, child: AppLogo(size: 64)),
        ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<ShellController>();
    return Obx(() {
      final next = controller.nextAppointment;
      return Row(
        children: [
          _StatCard(
            icon: AppIcons.medicine,
            value: '${controller.activeMedicines}',
            label: 'Active medicines',
            accent: AppColors.primary,
            onTap: () => shell.goTo(ShellController.medicines),
          ),
          const SizedBox(width: 12),
          _StatCard(
            icon: AppIcons.calendar,
            value: next == null ? '—' : Fmt.date(next.scheduledAt),
            label: 'Next appointment',
            accent: AppColors.secondary,
            compact: next != null,
            onTap: () => shell.goTo(ShellController.appointments),
          ),
          const SizedBox(width: 12),
          _StatCard(
            icon: AppIcons.records,
            value: '${controller.recordCount}',
            label: 'Health records',
            accent: AppColors.warning,
            onTap: () => shell.goTo(ShellController.records),
          ),
        ],
      );
    });
  }
}

/// Modern stat tile: tinted gradient surface, solid icon chip, bold number, tap-through arrow.
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [accent.withValues(alpha: 0.14), AppColors.surface],
          ),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.10),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: Colors.white, size: 20),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_outward_rounded,
                          size: 16, color: accent.withValues(alpha: 0.7)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 32,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        style: TextStyle(
                          fontSize: compact ? 18 : 28,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(label,
                      style: theme.bodySmall?.copyWith(fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final shell = Get.find<ShellController>();
    return Row(
      children: [
        _Action(
          icon: AppIcons.medicine,
          label: 'Medicines',
          onTap: () => shell.goTo(ShellController.medicines),
        ),
        _Action(
          icon: AppIcons.calendar,
          label: 'Visits',
          onTap: () => shell.goTo(ShellController.appointments),
        ),
        _Action(
          icon: AppIcons.records,
          label: 'Records',
          onTap: () => shell.goTo(ShellController.records),
        ),
        _Action(
          icon: AppIcons.reminder,
          label: 'Reminders',
          onTap: () => Get.toNamed(Routes.reminders),
        ),
        _Action(
          icon: AppIcons.bot,
          label: 'AI Chat',
          onTap: () => shell.goTo(ShellController.assistant),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: AppColors.primary),
              ),
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11.5, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipsStrip extends StatelessWidget {
  const _TipsStrip();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: HomeController.tips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final (title, body) = HomeController.tips[i];
          return SizedBox(
            width: 230,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(AppIcons.tips,
                          color: AppColors.warning, size: 20),
                      const SizedBox(width: 6),
                      Text(title, style: theme.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(body, style: theme.bodySmall, maxLines: 3),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = controller.recentActivity;
      if (items.isEmpty) {
        return const AppCard(
          child: Text(
            'Nothing yet. Add a medicine, appointment or record and it will show up here.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        );
      }
      return Column(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => Get.toNamed(item.route, arguments: item.arguments),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconBadge(icon: item.icon, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall),
                          Text(
                            '${item.subtitle} · ${Fmt.relative(item.time)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(AppIcons.chevron,
                        color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}
