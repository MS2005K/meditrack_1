import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../core/constants/app_constants.dart';
import '../modules/settings/appearance_controller.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class MediTrackApp extends StatelessWidget {
  const MediTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appearance = Get.find<AppearanceController>();
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: Routes.splash,
      getPages: AppPages.pages,
      defaultTransition: Transition.rightToLeftWithFade,
      transitionDuration: const Duration(milliseconds: 250),
      // The user's text-size preference multiplies the phone's text scale. The
      // result is capped so very large system fonts cannot break layouts, and
      // the content is centred with a maximum width so tablets stay readable.
      builder: (context, child) => Obx(() {
        final system = MediaQuery.textScalerOf(context).scale(1).clamp(0.85, 1.2).toDouble();
        final scale = (system * appearance.scale.value).clamp(0.85, 1.3).toDouble();
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          // Dark status-bar icons (time, battery) on the light app background.
          // Without this, a phone in dark mode shows white icons that vanish.
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.white,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
            child: ColoredBox(
              color: AppColors.background,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
