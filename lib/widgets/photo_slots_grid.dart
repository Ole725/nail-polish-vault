import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../models/nail_polish.dart';
import '../theme/app_theme.dart';

class PhotoSlotsGrid extends StatelessWidget {
  const PhotoSlotsGrid({
    super.key,
    required this.photosDirPath,
    required this.photoBottle,
    required this.photoSwatch,
    required this.photoNails,
    required this.photoCustom,
    this.editable = false,
    this.onPickPhoto,
    this.onRemovePhoto,
  });

  final String photosDirPath;
  final String? photoBottle;
  final String? photoSwatch;
  final String? photoNails;
  final String? photoCustom;
  final bool editable;
  final Future<void> Function(PhotoSlotType slot, ImageSource source)?
  onPickPhoto;
  final Future<void> Function(PhotoSlotType slot)? onRemovePhoto;

  String? _filenameFor(PhotoSlotType slot) {
    return switch (slot) {
      PhotoSlotType.bottle => photoBottle,
      PhotoSlotType.swatch => photoSwatch,
      PhotoSlotType.nails => photoNails,
      PhotoSlotType.custom => photoCustom,
    };
  }

  File? _fileFor(PhotoSlotType slot) {
    final name = _filenameFor(slot);
    if (name == null || name.isEmpty || photosDirPath.isEmpty) return null;
    final file = File('$photosDirPath/$name');
    return file.existsSync() ? file : null;
  }

  Future<void> _handleSlotTap(BuildContext context, PhotoSlotType slot) async {
    final existingFile = _fileFor(slot);

    if (!editable) {
      if (existingFile != null) {
        _openFullScreen(context, existingFile, slot.label);
      } else if (onPickPhoto != null) {
        await _showSourceSheet(context, slot, hasExisting: false);
      }
      return;
    }

    await _showSourceSheet(context, slot, hasExisting: existingFile != null);
  }

  Future<void> _showSourceSheet(
    BuildContext context,
    PhotoSlotType slot, {
    required bool hasExisting,
  }) async {
    final existingFile = _fileFor(slot);
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.borderDark,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  'Foto: ${slot.label}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                if (hasExisting && existingFile != null)
                  ListTile(
                    leading: const Icon(Icons.fullscreen),
                    title: const Text('Vollbild ansehen'),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _openFullScreen(context, existingFile, slot.label);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Mit Kamera aufnehmen'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    onPickPhoto?.call(slot, ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Aus Galerie wählen'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    onPickPhoto?.call(slot, ImageSource.gallery);
                  },
                ),
                if (hasExisting && onRemovePhoto != null)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: AppTheme.danger,
                    ),
                    title: const Text(
                      'Foto entfernen',
                      style: TextStyle(color: AppTheme.danger),
                    ),
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      onRemovePhoto?.call(slot);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openFullScreen(BuildContext context, File file, String title) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            title: Text(title),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Image.file(file, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.05,
      children: PhotoSlotType.values.map((slot) {
        final file = _fileFor(slot);
        return _PhotoSlotTile(
          slot: slot,
          file: file,
          editable: editable || onPickPhoto != null,
          onTap: () => _handleSlotTap(context, slot),
        );
      }).toList(),
    );
  }
}

class _PhotoSlotTile extends StatelessWidget {
  const _PhotoSlotTile({
    required this.slot,
    required this.file,
    required this.editable,
    required this.onTap,
  });

  final PhotoSlotType slot;
  final File? file;
  final bool editable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceDark,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: file != null
                  ? AppTheme.borderDark
                  : const Color(0xFF252525),
              width: 1,
            ),
          ),
          child: file != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(file!, fit: BoxFit.cover),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.85),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(slot.icon, size: 14, color: Colors.white70),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                slot.label,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (editable)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppTheme.cardDark,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        slot.icon,
                        size: 24,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      slot.label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (editable) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Tippen zum Hinzufügen',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
