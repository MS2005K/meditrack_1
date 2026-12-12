import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/app_icons.dart';
import '../../core/services/prefs_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/load_status.dart';
import '../appointments/appointment_controller.dart';
import '../health_records/record_controller.dart';
import '../medicines/medicine_controller.dart';

enum SearchCategory { all, medicines, appointments, records }

class SearchResult {
  const SearchResult({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.arguments,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final Object? arguments;
}

/// Searches the user's own medicines, appointments and health records.
/// (Named GlobalSearchController to avoid clashing with Flutter's own
/// SearchController widget class.)
class GlobalSearchController extends GetxController {
  GlobalSearchController(this._prefs);

  final PrefsService _prefs;
  final MedicineController _medicines = Get.find();
  final AppointmentController _appointments = Get.find();
  final RecordController _records = Get.find();

  final query = ''.obs;
  final category = SearchCategory.all.obs;
  late final recent = _prefs.recentSearches.obs;

  bool get isLoading => [
        _medicines.status.value,
        _appointments.status.value,
        _records.status.value,
      ].contains(LoadStatus.loading);

  List<SearchResult> get results {
    final q = query.value.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final cat = category.value;
    bool hit(Iterable<String?> fields) =>
        fields.any((f) => f != null && f.toLowerCase().contains(q));

    return [
      if (cat == SearchCategory.all || cat == SearchCategory.medicines)
        for (final m in _medicines.items)
          if (hit([m.name, m.dosage, m.form, m.instructions, m.notes]))
            SearchResult(
              title: m.name,
              subtitle: '${m.dosage} · ${m.form}',
              icon: AppIcons.medicine,
              route: Routes.medicineDetails,
              arguments: m,
            ),
      if (cat == SearchCategory.all || cat == SearchCategory.appointments)
        for (final a in _appointments.items)
          if (hit([a.doctorName, a.specialty, a.location, a.notes]))
            SearchResult(
              title: a.doctorName,
              subtitle: Fmt.dateTime(a.scheduledAt),
              icon: AppIcons.calendar,
              route: Routes.appointmentForm,
              arguments: a,
            ),
      if (cat == SearchCategory.all || cat == SearchCategory.records)
        for (final r in _records.items)
          if (hit([r.title, r.type, r.provider, r.notes]))
            SearchResult(
              title: r.title,
              subtitle: '${r.type} · ${Fmt.date(r.recordDate)}',
              icon: AppIcons.records,
              route: Routes.recordDetails,
              arguments: r,
            ),
    ];
  }

  void remember(String term) {
    final text = term.trim();
    if (text.isEmpty) return;
    recent
      ..remove(text)
      ..insert(0, text);
    if (recent.length > 5) recent.removeRange(5, recent.length);
    _prefs.setRecentSearches(recent.toList());
  }

  void clearRecent() {
    recent.clear();
    _prefs.setRecentSearches(const []);
  }
}
