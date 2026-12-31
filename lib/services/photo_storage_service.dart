import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class PhotoStorageStats {
  const PhotoStorageStats({
    required this.fileCount,
    required this.totalBytes,
  });

  final int fileCount;
  final int totalBytes;

  String get formattedSize {
    if (totalBytes < 1024) return '$totalBytes B';
    if (totalBytes < 1024 * 1024) {
      return '${(totalBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(totalBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class PhotoStorageService {
  PhotoStorageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  static const String photosFolderName = 'polish_photos';

  final ImagePicker _picker;
  final Random _random = Random();

  Future<Directory> getPhotosDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(appDir.path, photosFolderName));
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }
    return photosDir;
  }

  Future<String?> pickAndSavePhoto(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 82,
    );
    if (picked == null) return null;

    final dir = await getPhotosDirectory();
    final ext = p.extension(picked.path).toLowerCase();
    final safeExt = (ext == '.png' || ext == '.webp' || ext == '.jpeg' || ext == '.jpg')
        ? ext
        : '.jpg';
    final filename =
        'polish_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(999999).toString().padLeft(6, '0')}$safeExt';
    final targetPath = p.join(dir.path, filename);

    await File(picked.path).copy(targetPath);
    return filename;
  }

  Future<String> saveBytesAsPhoto(
    Uint8List bytes, {
    String extension = '.png',
    String prefix = 'polish',
  }) async {
    final dir = await getPhotosDirectory();
    final safeExt = extension.startsWith('.') ? extension : '.$extension';
    final filename =
        '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${_random.nextInt(999999).toString().padLeft(6, '0')}$safeExt';
    final targetPath = p.join(dir.path, filename);
    await File(targetPath).writeAsBytes(bytes, flush: true);
    return filename;
  }

  File? resolvePhotoFile(String baseDirPath, String? relativeFilename) {
    if (relativeFilename == null || relativeFilename.trim().isEmpty) {
      return null;
    }
    final safeName = p.basename(relativeFilename);
    return File(p.join(baseDirPath, safeName));
  }

  Future<void> deletePhoto(String? relativeFilename) async {
    if (relativeFilename == null || relativeFilename.trim().isEmpty) return;
    final dir = await getPhotosDirectory();
    final file = File(p.join(dir.path, p.basename(relativeFilename)));
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<PhotoStorageStats> getStorageStats() async {
    final dir = await getPhotosDirectory();
    if (!await dir.exists()) {
      return const PhotoStorageStats(fileCount: 0, totalBytes: 0);
    }
    int count = 0;
    int bytes = 0;
    await for (final entity in dir.list()) {
      if (entity is File) {
        count++;
        bytes += await entity.length();
      }
    }
    return PhotoStorageStats(fileCount: count, totalBytes: bytes);
  }
}
