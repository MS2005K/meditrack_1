import 'dart:typed_data';

import '../../core/errors/app_exception.dart';
import '../../data/models/health_record.dart';
import '../../data/repositories/record_image_repository.dart';
import '../../widgets/app_snack.dart';
import '../crud_controller.dart';

class RecordController extends CrudController<HealthRecord> {
  RecordController(super.repository, {RecordImageRepository? images})
      : _images = images;

  final RecordImageRepository? _images;

  /// Photos already downloaded this session (record id -> bytes).
  final _cache = <int, Uint8List>{};

  /// Newest record date first.
  @override
  List<HealthRecord> sorted(List<HealthRecord> list) =>
      list..sort((a, b) => b.recordDate.compareTo(a.recordDate));

  @override
  void onSignedOut() {
    _cache.clear();
    super.onSignedOut();
  }

  /// Saves the record, then its photo (if one was picked) or removes the photo
  /// (if the user cleared it). The record text is saved even if the photo
  /// upload fails, and the user is told so.
  Future<bool> saveWithPhoto(HealthRecord record,
      {Uint8List? photo, String? mimeType, bool removePhoto = false}) async {
    final saved = await saveItem(record);
    if (saved == null) return false;
    final repo = _images;
    if (repo == null) return true;
    try {
      if (photo != null && mimeType != null) {
        await repo.upload(saved.id!, photo, mimeType);
        _cache[saved.id!] = photo;
        await load(silent: true);
      } else if (removePhoto && record.hasImage) {
        await repo.delete(saved.id!);
        _cache.remove(saved.id);
        await load(silent: true);
      }
    } on Object catch (error) {
      AppSnack.error('Record saved, but the photo could not be uploaded. '
          '${errorMessage(error)}');
    }
    return true;
  }

  /// Photo bytes for a record, or null if it has none / cannot be loaded.
  Future<Uint8List?> photoOf(HealthRecord record) async {
    final id = record.id;
    final repo = _images;
    if (id == null || repo == null || !record.hasImage) return null;
    final cached = _cache[id];
    if (cached != null) return cached;
    try {
      return _cache[id] = await repo.fetch(id);
    } on Object {
      return null;
    }
  }
}
