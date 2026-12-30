import 'package:material_ui/material_ui.dart';

import '../data/vault_controller.dart';
import '../services/backup_service.dart';
import '../services/photo_storage_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final BackupService _backupService;
  PhotoStorageStats _photoStats = const PhotoStorageStats(
    fileCount: 0,
    totalBytes: 0,
  );
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _backupService = BackupService(controller: widget.controller);
    _refreshPhotoStats();
  }

  Future<void> _refreshPhotoStats() async {
    final stats = await widget.controller.photoStorage.getStorageStats();
    if (mounted) {
      setState(() => _photoStats = stats);
    }
  }

  Future<void> _exportBackup() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final result = await _backupService.createBackupZip(
        shareAfterCreate: true,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _importBackup() async {
    if (_isBusy) return;
    final zipPath = await _backupService.pickBackupZipPath();
    if (zipPath == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backup wiederherstellen?'),
        content: const Text(
          'Deine aktuelle Sammlung, Wunschliste, Trays und lokalen Fotos werden '
          'durch die Daten aus der ausgewählten ZIP-Datei ersetzt.\n\n'
          'Tipp: Erstelle vorher zur Sicherheit ein aktuelles Backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Wiederherstellen'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final result = await _backupService.restoreFromZipPath(zipPath);
      await _refreshPhotoStats();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ownedCount = widget.controller.collectionPolishes.length;
        final wishlistCount = widget.controller.wishlistPolishes.length;
        final trayCount = widget.controller.trays.length;
        final placedCount = widget.controller.collectionPolishes
            .where((p) => p.hasTraySlot)
            .length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Einstellungen & Backup'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // Stats Card
              const Text(
                'DEINE SAMMLUNG IN ZAHLEN',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _StatBox(
                            label: 'Sammlung',
                            value: '$ownedCount',
                            icon: Icons.palette_outlined,
                          ),
                          const SizedBox(width: 10),
                          _StatBox(
                            label: 'Wunschliste',
                            value: '$wishlistCount',
                            icon: Icons.favorite_border_rounded,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _StatBox(
                            label: 'Trays (3×5)',
                            value: '$trayCount ($placedCount Fächer)',
                            icon: Icons.grid_view_rounded,
                          ),
                          const SizedBox(width: 10),
                          _StatBox(
                            label: 'Lokale Fotos',
                            value:
                                '${_photoStats.fileCount} (${_photoStats.formattedSize})',
                            icon: Icons.photo_outlined,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Backup & Restore
              const Text(
                'BACKUP & WIEDERHERSTELLUNG (ZIP)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Sichere deine komplette SQLite-Datenbank zusammen mit '
                        'allen lokalen Fotos als eine einzige .zip-Datei – ideal '
                        'für einen Handywechsel oder regelmäßige Sicherungen.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _isBusy ? null : _exportBackup,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: _isBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black,
                                ),
                              )
                            : const Icon(Icons.archive_outlined),
                        label: const Text(
                          'ZIP-Backup exportieren & teilen',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _isBusy ? null : _importBackup,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppTheme.borderDark),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.unarchive_outlined),
                        label: const Text('ZIP-Backup importieren'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Privacy & Info
              const Text(
                'ÜBER NAIL POLISH VAULT',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              const Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.offline_pin_outlined,
                        color: AppTheme.accent,
                      ),
                      title: Text('100 % Lokal & Kostenlos'),
                      subtitle: Text(
                        'Keine Cloud, kein Konto, keine laufenden Kosten. Alle Daten '
                        'und Fotos bleiben ausschließlich auf deinem Smartphone.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    Divider(),
                    ListTile(
                      leading: Icon(
                        Icons.qr_code_scanner_rounded,
                        color: AppTheme.accent,
                      ),
                      title: Text('Barcode-Scanner & Open Beauty Facts'),
                      subtitle: Text(
                        'Scanner & Duplikat-Check arbeiten offline. Optional wird bei '
                        'Internetverbindung die offene Open Beauty Facts API abgefragt.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    Divider(),
                    ListTile(
                      leading: Icon(
                        Icons.code_rounded,
                        color: AppTheme.accent,
                      ),
                      title: Text('Open Source · MIT-Lizenz'),
                      subtitle: Text(
                        'Version 1.0.0 · github.com/Ole725/nail-polish-vault',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppTheme.accent),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
