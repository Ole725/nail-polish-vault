import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/vault_controller.dart';
import '../models/nail_polish.dart';
import '../theme/app_theme.dart';
import '../widgets/color_swatch_dot.dart';
import '../widgets/photo_slots_grid.dart';
import '../widgets/tray_slot_picker_sheet.dart';
import 'combo_screens.dart';
import 'polish_form_screen.dart';

class PolishDetailScreen extends StatelessWidget {
  const PolishDetailScreen({
    super.key,
    required this.controller,
    required this.polishId,
  });

  final VaultController controller;
  final int polishId;

  Future<void> _openShopLink(BuildContext context, String rawUrl) async {
    final normalized =
        rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
        ? rawUrl
        : 'https://$rawUrl';
    final uri = Uri.tryParse(normalized);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ungültiger Link.')),
      );
      return;
    }
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Link konnte nicht geöffnet werden: $normalized')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, NailPolish polish) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lack löschen?'),
        content: Text(
          '„${polish.name}“ inklusive zugehöriger lokaler Fotos wird dauerhaft gelöscht.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deletePolish(polish);
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _assignTraySlot(BuildContext context, NailPolish polish) async {
    final selection = await TraySlotPickerSheet.show(
      context,
      controller: controller,
      title: 'Tray-Fach zuweisen',
      subtitle: 'Wähle das Fach für „${polish.name}“',
      allowOccupied: true,
    );
    if (selection == null || polish.id == null) return;
    await controller.assignOrSwapSlot(
      polishId: polish.id!,
      trayId: selection.trayId,
      row: selection.row,
      col: selection.col,
    );
    if (context.mounted) {
      final trayName = controller.trayById(selection.trayId)?.name ?? 'Tray';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Zugewiesen: $trayName · Reihe ${selection.row + 1}, Fach ${selection.col + 1}',
          ),
        ),
      );
    }
  }

  Future<void> _moveFromWishlistToCollection(
    BuildContext context,
    NailPolish polish,
  ) async {
    if (polish.id == null) return;
    final selection = await TraySlotPickerSheet.show(
      context,
      controller: controller,
      title: 'Gekauft! Direkt einräumen?',
      subtitle: 'Optional ein freies 3×5-Tray-Fach für „${polish.name}“ wählen',
      allowOccupied: false,
    );
    await controller.moveWishlistToCollection(
      polishId: polish.id!,
      purchaseDate: DateTime.now(),
      trayId: selection?.trayId,
      row: selection?.row,
      col: selection?.col,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            selection != null
                ? '„${polish.name}“ in die Sammlung verschoben & im Tray eingeräumt.'
                : '„${polish.name}“ wurde in deine Sammlung verschoben.',
          ),
        ),
      );
    }
  }

  Future<void> _quickAddPhoto(
    BuildContext context,
    NailPolish polish,
    PhotoSlotType slot,
    ImageSource source,
  ) async {
    final filename = await controller.photoStorage.pickAndSavePhoto(source);
    if (filename == null) return;
    final updated = switch (slot) {
      PhotoSlotType.bottle => polish.copyWith(
        photoBottle: filename,
        updatedAt: DateTime.now(),
      ),
      PhotoSlotType.swatch => polish.copyWith(
        photoSwatch: filename,
        updatedAt: DateTime.now(),
      ),
      PhotoSlotType.nails => polish.copyWith(
        photoNails: filename,
        updatedAt: DateTime.now(),
      ),
      PhotoSlotType.custom => polish.copyWith(
        photoCustom: filename,
        updatedAt: DateTime.now(),
      ),
    };
    await controller.savePolish(updated, previous: polish);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final polish = controller.polishById(polishId);
        if (polish == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Eintrag nicht gefunden.')),
          );
        }

        final tray = controller.trayById(polish.trayId);

        return Scaffold(
          appBar: AppBar(
            title: Text(polish.isWishlist ? 'Wunschliste' : 'Lack-Details'),
            actions: [
              IconButton(
                tooltip: 'Bearbeiten',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PolishFormScreen(
                        controller: controller,
                        existingPolish: polish,
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Löschen',
                icon: const Icon(Icons.delete_outline, color: AppTheme.danger),
                onPressed: () => _confirmDelete(context, polish),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // --- Hero Color Card ---
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: polish.color.withValues(alpha: 0.45),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    ColorSwatchDot(
                      color: polish.color,
                      finish: polish.finish,
                      size: 78,
                      borderRadius: 22,
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (polish.brand.isNotEmpty)
                            Text(
                              polish.brand.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          const SizedBox(height: 3),
                          Text(
                            polish.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (polish.itemType != ProductType.colorPolish)
                                _DetailPill(polish.itemType.label),
                              if (polish.colorNumber.isNotEmpty)
                                _DetailPill('#${polish.colorNumber}'),
                              _DetailPill(polish.finish.label),
                              _DetailPill(polish.colorHex),
                            ],
                          ),
                          if (polish.rating > 0) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  i < polish.rating
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 18,
                                  color: i < polish.rating
                                      ? const Color(0xFFFFD54F)
                                      : AppTheme.borderDark,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // --- Wishlist -> Sammlung CTA ---
              if (polish.isWishlist) ...[
                FilledButton.icon(
                  onPressed: () =>
                      _moveFromWishlistToCollection(context, polish),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: const Text(
                    'Gekauft → in Sammlung verschieben',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 16),
              ] else ...[
                // --- Tray Location Card ---
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.grid_view_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      polish.hasTraySlot && tray != null
                          ? '${tray.name} · ${polish.readableSlotLabel}'
                          : 'Noch keinem Tray-Fach zugewiesen',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      polish.hasTraySlot
                          ? 'Tippen zum Wechseln des Fachs'
                          : 'Tippen, um ein 3×5-Tray-Fach zuzuweisen',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: polish.hasTraySlot
                        ? IconButton(
                            tooltip: 'Aus Tray entfernen',
                            icon: const Icon(Icons.close),
                            onPressed: () =>
                                controller.removeFromSlot(polish.id!),
                          )
                        : const Icon(Icons.add_circle_outline),
                    onTap: () => _assignTraySlot(context, polish),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // --- 4 Photo Slots ---
              const Text(
                'FOTOS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              PhotoSlotsGrid(
                photosDirPath: controller.photosDirPath,
                photoBottle: polish.photoBottle,
                photoSwatch: polish.photoSwatch,
                photoNails: polish.photoNails,
                photoCustom: polish.photoCustom,
                editable: false,
                onPickPhoto: (slot, source) =>
                    _quickAddPhoto(context, polish, slot, source),
              ),
              const SizedBox(height: 20),

              // --- Details Table ---
              const Text(
                'EIGENSCHAFTEN',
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      _SpecRow('Produkttyp', polish.itemType.label),
                      _SpecRow('Farbfamilie', polish.colorFamily.label),
                      _SpecRow('Finish', polish.finish.label),
                      _SpecRow(
                        'Deckkraft',
                        '${polish.opacityCoats} ${polish.opacityCoats == 1 ? "Schicht" : "Schichten"}',
                      ),
                      if (!polish.isWishlist) ...[
                        _SpecRow('Füllstand', polish.fillLevel.label),
                        _SpecRow(
                          'Zustand',
                          polish.condition.label,
                          valueColor:
                              polish.condition == PolishCondition.driedOut
                              ? AppTheme.warning
                              : AppTheme.success,
                        ),
                      ],
                      if (polish.purchaseDate != null)
                        _SpecRow(
                          'Kaufdatum',
                          DateFormat('dd.MM.yyyy').format(polish.purchaseDate!),
                        ),
                      if (polish.price != null)
                        _SpecRow(
                          'Preis',
                          '${polish.price!.toStringAsFixed(2).replaceAll('.', ',')} €',
                        ),
                      if (polish.barcode != null && polish.barcode!.isNotEmpty)
                        _SpecRow('Barcode (EAN)', polish.barcode!),
                    ],
                  ),
                ),
              ),

              // --- Shop Links ---
              if (polish.shopLinks.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'SHOP-LINKS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ...polish.shopLinks.map(
                  (link) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        Icons.open_in_new_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      title: Text(
                        link,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                      onTap: () => _openShopLink(context, link),
                    ),
                  ),
                ),
              ],

              // --- Notes ---
              if (polish.notes.isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text(
                  'NOTIZEN',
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
                    child: Text(
                      polish.notes,
                      style: const TextStyle(height: 1.45),
                    ),
                  ),
                ),
              ],

              // --- Linked Combinations ---
              if (!polish.isWishlist) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Text(
                      'VERKNÜPFTE KOMBINATIONEN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ComboFormScreen(
                              controller: controller,
                              initialPolish: polish,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Neue Kombi'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Builder(
                  builder: (context) {
                    final linkedCombos = controller.combosForPolish(polish.id);
                    if (linkedCombos.isEmpty) {
                      return Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.layers_outlined,
                            color: AppTheme.jewelEmerald,
                          ),
                          title: const Text('Noch in keiner Kombination'),
                          subtitle: const Text(
                            'Verknüpfe diesen Lack z. B. mit Unterlack, Topper, Stickern oder Puder.',
                            style: TextStyle(fontSize: 12),
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ComboFormScreen(
                                  controller: controller,
                                  initialPolish: polish,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    }
                    return Column(
                      children: linkedCombos.map((combo) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(
                              Icons.layers_rounded,
                              color: AppTheme.jewelEmerald,
                            ),
                            title: Text(
                              combo.name,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${combo.items.length} verknüpfte Produkte${combo.occasion.isNotEmpty ? " · ${combo.occasion}" : ""}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              if (combo.id == null) return;
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ComboDetailScreen(
                                    controller: controller,
                                    comboId: combo.id!,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DetailPill extends StatelessWidget {
  const _DetailPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow(this.label, this.value, {this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 14),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor ?? AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
