import 'package:get/get.dart';

import '../../core/services/prefs_service.dart';

/// Text size preference (accessibility). Applied app-wide in MediTrackApp.
class AppearanceController extends GetxController {
  AppearanceController(this._prefs);

  final PrefsService _prefs;

  static const options = {'Small': 0.9, 'Default': 1.0, 'Large': 1.15};

  late final scale = _prefs.textScale.obs;

  String get label => options.entries
      .firstWhere((e) => e.value == scale.value,
          orElse: () => const MapEntry('Default', 1.0))
      .key;

  void setScale(double value) {
    scale.value = value;
    _prefs.setTextScale(value);
  }
}
