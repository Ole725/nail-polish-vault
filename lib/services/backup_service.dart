import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database_helper.dart';
import '../data/vault_controller.dart';
import 'photo_storage_service.dart';

class BackupResult {
  const BackupResult({
    required this.success,
    required this.message,
    this.photoCount = 0,
    this.zipPath,
  });

  final bool success;
  final String message;
  final int photoCount;
  final String? zipPath;
}

class BackupService {
  BackupService({
    required this.controller,
  });

  final VaultController controller;

  static const String _sqliteHeaderPrefix = 'SQLite format 3';
  static const MethodChannel _shareChannel = MethodChannel(
    'com.nailpolishvault/share',
  );

  Future<BackupResult> createBackupZip({bool shareAfterCreate = true}) async {
    try {
      final dbHelper = controller.db;
      // Ensure database is initialized and checkpointed before reading bytes.
      final db = await dbHelper.database;
      try {
        await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      } catch (_) {}

      final dbPath = await dbHelper.getDatabasePath();
      final dbFile = File(dbPath);
      if (!await dbFile.exists()) {
        return const BackupResult(
          success: false,
          message: 'Datenbankdatei wurde noch nicht gefunden.',
        );
      }

      final archive = Archive();
      final dbBytes = await dbFile.readAsBytes();
      archive.addFile(
        ArchiveFile.bytes(DatabaseHelper.databaseFileName, dbBytes),
      );

      final photosDir = await controller.photoStorage.getPhotosDirectory();
      int photoCount = 0;
      if (await photosDir.exists()) {
        await for (final entity in photosDir.list()) {
          if (entity is File) {
            final filename = p.basename(entity.path);
            final bytes = await entity.readAsBytes();
            archive.addFile(
              ArchiveFile.bytes('photos/$filename', bytes),
            );
            photoCount++;
          }
        }
      }

      final manifest = jsonEncode({
        'app': 'nail_polish_vault',
        'schemaVersion': 1,
        'createdAt': DateTime.now().toIso8601String(),
        'databaseFile': DatabaseHelper.databaseFileName,
        'photoCount': photoCount,
      });
      final manifestBytes = utf8.encode(manifest);
      archive.addFile(ArchiveFile.bytes('manifest.json', manifestBytes));

      final zipBytes = ZipEncoder().encode(archive);

      final tempDir = await getTemporaryDirectory();
      final stamp = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
      final zipPath = p.join(
        tempDir.path,
        'nail_polish_vault_backup_$stamp.zip',
      );
      final zipFile = File(zipPath);
      await zipFile.writeAsBytes(zipBytes, flush: true);

      if (shareAfterCreate) {
        await _shareChannel.invokeMethod<bool>('shareFile', {
          'path': zipPath,
          'mimeType': 'application/zip',
          'subject': 'Nail Polish Vault Backup ($stamp)',
          'text': 'Lokales Backup (Datenbank + $photoCount Fotos)',
        });
      }

      return BackupResult(
        success: true,
        message: 'Backup erstellt ($photoCount Fotos enthalten).',
        photoCount: photoCount,
        zipPath: zipPath,
      );
    } catch (e) {
      return BackupResult(
        success: false,
        message: 'Export fehlgeschlagen: $e',
      );
    }
  }

  Future<String?> pickBackupZipPath() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
    );
    if (files.isEmpty) return null;
    return files.first.path;
  }

  Future<BackupResult> restoreFromZipPath(String zipPath) async {
    try {
      final zipFile = File(zipPath);
      if (!await zipFile.exists()) {
        return const BackupResult(
          success: false,
          message: 'Die ausgewählte Backup-Datei existiert nicht.',
        );
      }

      final zipBytes = await zipFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(zipBytes);

      ArchiveFile? dbEntry;
      final photoEntries = <ArchiveFile>[];

      for (final file in archive) {
        if (!file.isFile) continue;
        final normalized = file.name.replaceAll('\\', '/');
        if (normalized == DatabaseHelper.databaseFileName ||
            normalized.endsWith('/${DatabaseHelper.databaseFileName}')) {
          dbEntry = file;
        } else if (normalized.startsWith('photos/') ||
            normalized.startsWith('${PhotoStorageService.photosFolderName}/')) {
          final base = p.basename(normalized);
          if (base.isNotEmpty && !base.startsWith('.')) {
            photoEntries.add(file);
          }
        }
      }

      if (dbEntry == null) {
        return const BackupResult(
          success: false,
          message:
              'Ungültiges Backup: Keine ${DatabaseHelper.databaseFileName} in der ZIP-Datei gefunden.',
        );
      }

      final dbBytes = dbEntry.readBytes();
      if (dbBytes == null || dbBytes.length < 16) {
        return const BackupResult(
          success: false,
          message: 'Ungültiges Backup: Datenbankdatei ist leer oder beschädigt.',
        );
      }

      final header = utf8.decode(dbBytes.sublist(0, 15), allowMalformed: true);
      if (header != _sqliteHeaderPrefix) {
        return const BackupResult(
          success: false,
          message: 'Ungültiges Backup: Datei ist keine gültige SQLite-Datenbank.',
        );
      }

      final dbHelper = controller.db;
      final dbPath = await dbHelper.getDatabasePath();

      // Close active SQLite connection before replacing file on disk.
      await dbHelper.close();

      final dbDir = Directory(p.dirname(dbPath));
      if (!await dbDir.exists()) {
        await dbDir.create(recursive: true);
      }

      // Remove stale WAL/SHM files if present.
      for (final suffix in const ['-wal', '-shm', '-journal']) {
        final auxFile = File('$dbPath$suffix');
        if (await auxFile.exists()) {
          await auxFile.delete();
        }
      }

      await File(dbPath).writeAsBytes(dbBytes, flush: true);

      // Replace local photos directory contents.
      final photosDir = await controller.photoStorage.getPhotosDirectory();
      if (await photosDir.exists()) {
        await for (final entity in photosDir.list()) {
          if (entity is File) {
            await entity.delete();
          }
        }
      } else {
        await photosDir.create(recursive: true);
      }

      int restoredPhotos = 0;
      for (final entry in photoEntries) {
        final data = entry.readBytes();
        if (data == null) continue;
        final safeName = p.basename(entry.name);
        await File(p.join(photosDir.path, safeName)).writeAsBytes(
          data,
          flush: true,
        );
        restoredPhotos++;
      }

      // Reopen DB & refresh state.
      await controller.reloadAll();

      return BackupResult(
        success: true,
        message:
            'Backup erfolgreich wiederhergestellt ($restoredPhotos Fotos geladen).',
        photoCount: restoredPhotos,
      );
    } catch (e) {
      // Ensure DB is reopened even if restore fails midway.
      try {
        await controller.reloadAll();
      } catch (_) {}
      return BackupResult(
        success: false,
        message: 'Import fehlgeschlagen: $e',
      );
    }
  }
}
