import 'dart:async';

import 'package:get/get.dart';

/// Countdown for "Resend" on the verify-email screen. The timer is cancelled
/// in [onClose] so it cannot leak after the screen is closed.
class VerifyEmailController extends GetxController {
  static const cooldownSeconds = 30;

  final secondsLeft = cooldownSeconds.obs;
  Timer? _timer;

  bool get canResend => secondsLeft.value == 0;

  @override
  void onInit() {
    super.onInit();
    startCooldown();
  }

  void startCooldown() {
    _timer?.cancel();
    secondsLeft.value = cooldownSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsLeft.value <= 1) {
        secondsLeft.value = 0;
        timer.cancel();
      } else {
        secondsLeft.value--;
      }
    });
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
