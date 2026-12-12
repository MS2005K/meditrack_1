import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/image_mime.dart';
import '../../data/models/health_record.dart';
import '../../widgets/app_snack.dart';
import 'record_controller.dart';

/// What the user chose for the photo on the record form.
class PhotoChoice {
  PhotoChoice({this.bytes, this.mime, this.removed = false});
  Uint8List? bytes;
  String? mime;
  bool removed;
}

/// Take a photo or pick one from the gallery; shows a preview with a remove
/// button. The parent keeps the [PhotoChoice] and decides what to upload.
class RecordPhotoField extends StatefulWidget {
  const RecordPhotoField({super.key, required this.choice, this.existing, this.onChanged});

  final PhotoChoice choice;
  final HealthRecord? existing;
  final VoidCallback? onChanged;

  @override
  State<RecordPhotoField> createState() => _RecordPhotoFieldState();
}

class _RecordPhotoFieldState extends State<RecordPhotoField> {
  final _picker = ImagePicker();

  bool get _hasExisting =>
      widget.existing?.hasImage == true && !widget.choice.removed;

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
          source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final mime = sniffImageMime(bytes);
      if (mime == null) {
        AppSnack.error('Please choose a JPEG, PNG or WebP photo.');
        return;
      }
      if (bytes.length > maxPhotoBytes) {
        AppSnack.error('That photo is too large. Choose a smaller one.');
        return;
      }
      setState(() {
        widget.choice
          ..bytes = bytes
          ..mime = mime
          ..removed = false;
      });
      widget.onChanged?.call();
    } on Object {
      AppSnack.error('Could not open the camera or gallery. Check permissions.');
    }
  }

  void _remove() {
    setState(() {
      widget.choice
        ..bytes = null
        ..mime = null
        ..removed = true;
    });
    widget.onChanged?.call();
  }

  Widget _preview() {
    final bytes = widget.choice.bytes;
    if (bytes != null) return Image.memory(bytes, fit: BoxFit.cover);
    final existing = widget.existing;
    return FutureBuilder<Uint8List?>(
      future: Get.find<RecordController>().photoOf(existing!),
      builder: (_, snap) => snap.data == null
          ? const Center(child: CircularProgressIndicator())
          : Image.memory(snap.data!, fit: BoxFit.cover),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = widget.choice.bytes != null || _hasExisting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Photo of the record', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text('Add a photo, or write the details in Notes - or both.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 10),
        if (hasPhoto)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(aspectRatio: 4 / 3, child: _preview()),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  tooltip: 'Remove photo',
                  style: IconButton.styleFrom(backgroundColor: Colors.black54),
                  icon: const Icon(AppIcons.clear, color: Colors.white, size: 18),
                  onPressed: _remove,
                ),
              ),
            ],
          ),
        if (hasPhoto) const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(AppIcons.camera, size: 18),
                label: const Text('Camera'),
                onPressed: () => _pick(ImageSource.camera),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(AppIcons.gallery, size: 18, color: AppColors.primary),
                label: const Text('Gallery'),
                onPressed: () => _pick(ImageSource.gallery),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
