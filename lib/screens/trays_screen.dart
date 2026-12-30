import 'package:material_ui/material_ui.dart';

import '../data/vault_controller.dart';
import '../models/nail_polish.dart';
import '../models/polish_tray.dart';
import '../theme/app_theme.dart';
import '../widgets/color_swatch_dot.dart';
import '../widgets/tray_slot_picker_sheet.dart';
import 'polish_detail_screen.dart';
import 'polish_form_screen.dart';

class TraysScreen extends StatefulWidget {
  const TraysScreen({
    super.key,
    required this.controller,
  });

  final VaultController controller;

  @override
  State<TraysScreen> createState() => _TraysScreenState();
}

class _TraysScreenState extends State<TraysScreen> {
  int? _selectedTrayId;

  Future<void> _showCreateOrEditTrayDialog({PolishTray? existing}) async {
    final result = await showDialog<({String name, String description})>(
      context: context,
      builder: (_) => _TrayEditDialog(
        initialName:
            existing?.name ?? 'Tray ${widget.controller.trays.length + 1}',
        initialDescription: existing?.description ?? '',
        isEditing: existing != null,
      ),
    );

    if (result == null || result.name.isEmpty) return;

    if (existing == null) {
      final newId = await widget.controller.addTray(
        name: result.name,
        description: result.description,
      );
      if (mounted) {
        setState(() => _selectedTrayId = newId);
      }
    } else {
      await widget.controller.renameTray(
        existing,
        name: result.name,
        description: result.description,
      );
    }
  }

  Future<void> _confirmDeleteTray(PolishTray tray) async {
    final occupied = widget.controller.occupiedCountForTray(tray.id!);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('„${tray.name}“ löschen?'),
        content: Text(
          occupied > 0
              ? 'Alle $occupied Lacke in diesem Tray bleiben in deiner Sammlung erhalten – nur ihre Fach-Zuweisung wird gelöst.'
              : 'Dieses leere Tray wird gelöscht.',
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
    if (confirmed == true && tray.id != null) {
      await widget.controller.deleteTray(tray.id!);
      if (mounted) {
        setState(() => _selectedTrayId = null);
      }
    }
  }

  Future<void> _handleSlotTap(
    PolishTray tray,
    int row,
    int col,
    NailPolish? occupant,
  ) async {
    if (occupant == null) {
      await _showAssignPolishSheet(tray, row, col);
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppTheme.borderDark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Row(
                children: [
                  ColorSwatchDot(
                    color: occupant.color,
                    finish: occupant.finish,
                    size: 52,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (occupant.brand.isNotEmpty)
                          Text(
                            occupant.brand.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              letterSpacing: 0.8,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        Text(
                          occupant.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${tray.name} · Reihe ${row + 1}, Fach ${col + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('Lack-Details ansehen'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (occupant.id != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PolishDetailScreen(
                          controller: widget.controller,
                          polishId: occupant.id!,
                        ),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.swap_horiz_rounded),
                title: const Text('In anderes Fach / Tray verschieben'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final selection = await TraySlotPickerSheet.show(
                    context,
                    controller: widget.controller,
                    title: 'Neues Fach für „${occupant.name}“',
                    subtitle: 'Belegte Fächer werden automatisch getauscht',
                    allowOccupied: true,
                  );
                  if (selection != null && occupant.id != null) {
                    await widget.controller.assignOrSwapSlot(
                      polishId: occupant.id!,
                      trayId: selection.trayId,
                      row: selection.row,
                      col: selection.col,
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.playlist_add_rounded),
                title: const Text('Anderen Lack in dieses Fach stellen'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAssignPolishSheet(tray, row, col);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.remove_circle_outline,
                  color: AppTheme.danger,
                ),
                title: const Text(
                  'Aus diesem Fach entfernen',
                  style: TextStyle(color: AppTheme.danger),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (occupant.id != null) {
                    await widget.controller.removeFromSlot(occupant.id!);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAssignPolishSheet(
    PolishTray tray,
    int row,
    int col,
  ) async {
    String query = '';
    bool showAllOwned = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final sourceList = showAllOwned
                ? widget.controller.collectionPolishes
                : widget.controller.unassignedCollectionPolishes;
            final filtered = sourceList.where((p) {
              if (query.trim().isEmpty) return true;
              final hay = '${p.name} ${p.brand} ${p.colorNumber}'.toLowerCase();
              return hay.contains(query.trim().toLowerCase());
            }).toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              maxChildSize: 0.92,
              minChildSize: 0.45,
              builder: (_, scrollCtrl) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.borderDark,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fach R${row + 1}·F${col + 1} belegen',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${tray.name} · Reihe ${row + 1}, Fach ${col + 1}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => PolishFormScreen(
                                  controller: widget.controller,
                                  initialIsWishlist: false,
                                  preselectedTrayId: tray.id,
                                  preselectedRow: row,
                                  preselectedCol: col,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Neu'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (v) => setSheetState(() => query = v),
                      decoration: const InputDecoration(
                        hintText: 'Lack suchen…',
                        prefixIcon: Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ChoiceChip(
                          label: Text(
                            'Ohne Fach (${widget.controller.unassignedCollectionPolishes.length})',
                          ),
                          selected: !showAllOwned,
                          onSelected: (_) =>
                              setSheetState(() => showAllOwned = false),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: Text(
                            'Alle (${widget.controller.collectionPolishes.length})',
                          ),
                          selected: showAllOwned,
                          onSelected: (_) =>
                              setSheetState(() => showAllOwned = true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                showAllOwned
                                    ? 'Noch keine Lacke in der Sammlung.'
                                    : 'Alle Lacke sind bereits einem Tray zugewiesen.',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.separated(
                              controller: scrollCtrl,
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (_, index) {
                                final polish = filtered[index];
                                final loc = widget.controller
                                    .trayLocationLabelForPolish(polish);
                                return Card(
                                  child: ListTile(
                                    leading: ColorSwatchDot(
                                      color: polish.color,
                                      finish: polish.finish,
                                      size: 40,
                                    ),
                                    title: Text(
                                      polish.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      [
                                        if (polish.brand.isNotEmpty)
                                          polish.brand,
                                        if (loc != null) 'Aktuell: $loc',
                                      ].join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onTap: () async {
                                      Navigator.pop(ctx);
                                      if (polish.id != null &&
                                          tray.id != null) {
                                        await widget.controller
                                            .assignOrSwapSlot(
                                              polishId: polish.id!,
                                              trayId: tray.id!,
                                              row: row,
                                              col: col,
                                            );
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final trays = widget.controller.trays;
        if (trays.isNotEmpty &&
            !trays.any((t) => t.id == _selectedTrayId)) {
          _selectedTrayId = trays.first.id;
        }
        final activeTray = widget.controller.trayById(_selectedTrayId);
        final unassigned = widget.controller.unassignedCollectionPolishes;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Trays (3×5 Raster)'),
            actions: [
              if (activeTray != null)
                PopupMenuButton<String>(
                  color: AppTheme.cardDark,
                  onSelected: (value) {
                    if (value == 'rename') {
                      _showCreateOrEditTrayDialog(existing: activeTray);
                    } else if (value == 'delete') {
                      _confirmDeleteTray(activeTray);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'rename',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Tray umbenennen'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.delete_outline,
                          color: AppTheme.danger,
                        ),
                        title: Text(
                          'Tray löschen',
                          style: TextStyle(color: AppTheme.danger),
                        ),
                      ),
                    ),
                  ],
                ),
              IconButton(
                tooltip: 'Neues Tray anlegen',
                onPressed: () => _showCreateOrEditTrayDialog(),
                icon: const Icon(Icons.add_box_outlined),
              ),
            ],
          ),
          body: trays.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.grid_view_rounded,
                                size: 38,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Deine 3×5 Nagellack-Trays',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Lege für jedes deiner gedruckten 3×5-Trays (15 Fächer) '
                              'einen Bereich an und ordne deine Lacke per Tap oder Drag-and-Drop zu.',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: () => _showCreateOrEditTrayDialog(),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Erstes Tray anlegen'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  children: [
                    // Tray selector chips
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: trays.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, index) {
                          final tray = trays[index];
                          final count = widget.controller.occupiedCountForTray(
                            tray.id!,
                          );
                          final isSelected = tray.id == activeTray?.id;
                          return ChoiceChip(
                            label: Text('${tray.name} ($count/15)'),
                            selected: isSelected,
                            onSelected: (_) =>
                                setState(() => _selectedTrayId = tray.id),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (activeTray != null) ...[
                      // Tray info header
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activeTray.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (activeTray.description.isNotEmpty)
                                  Text(
                                    activeTray.description,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.cardDark,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.borderDark),
                            ),
                            child: Text(
                              '${widget.controller.occupiedCountForTray(activeTray.id!)} / 15 belegt',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tippen zum Belegen/Ansehen · Lange drücken & ziehen zum Verschieben oder Tauschen',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Physical 3x5 Tray Board Container
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceDark,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: const Color(0xFF2E2E2E),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: List.generate(PolishTray.rows, (row) {
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: row < PolishTray.rows - 1 ? 10 : 0,
                              ),
                              child: Row(
                                children: [
                                  for (int col = 0; col < PolishTray.cols; col++) ...[
                                    if (col > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child: _TraySlotCell(
                                        tray: activeTray,
                                        row: row,
                                        col: col,
                                        occupant: widget.controller
                                            .polishAtSlot(
                                              activeTray.id!,
                                              row,
                                              col,
                                            ),
                                        onTap: () => _handleSlotTap(
                                          activeTray,
                                          row,
                                          col,
                                          widget.controller.polishAtSlot(
                                            activeTray.id!,
                                            row,
                                            col,
                                          ),
                                        ),
                                        onDropPolish: (draggedPolishId) async {
                                          await widget.controller
                                              .assignOrSwapSlot(
                                                polishId: draggedPolishId,
                                                trayId: activeTray.id!,
                                                row: row,
                                                col: col,
                                              );
                                        },
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Unassigned polishes strip (drag directly onto tray!)
                      Row(
                        children: [
                          const Text(
                            'NICHT EINGERÄUMTE LACKE',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '(${unassigned.length})',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (unassigned.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceDark,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.borderDark),
                          ),
                          child: const Text(
                            'Alle Lacke aus deiner Sammlung stehen bereits in einem Tray.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        )
                      else ...[
                        const Text(
                          'Lange drücken und direkt auf ein freies Tray-Fach ziehen:',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: unassigned.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, index) {
                              final polish = unassigned[index];
                              return _DraggableUnassignedChip(
                                polish: polish,
                                onTap: () {
                                  if (polish.id == null) return;
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => PolishDetailScreen(
                                        controller: widget.controller,
                                        polishId: polish.id!,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
          floatingActionButton: trays.isNotEmpty
              ? FloatingActionButton.extended(
                  heroTag: 'fab_trays',
                  onPressed: () => _showCreateOrEditTrayDialog(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Neues Tray'),
                )
              : null,
        );
      },
    );
  }
}

class _TraySlotCell extends StatelessWidget {
  const _TraySlotCell({
    required this.tray,
    required this.row,
    required this.col,
    required this.occupant,
    required this.onTap,
    required this.onDropPolish,
  });

  final PolishTray tray;
  final int row;
  final int col;
  final NailPolish? occupant;
  final VoidCallback onTap;
  final Future<void> Function(int polishId) onDropPolish;

  @override
  Widget build(BuildContext context) {
    final slotLabel = 'R${row + 1}·F${col + 1}';

    Widget buildSlotBox({required bool isHovering}) {
      final colors = Theme.of(context).colorScheme;
      return AspectRatio(
        aspectRatio: 0.78,
        child: Material(
          color: isHovering
              ? colors.primaryContainer
              : occupant != null
              ? AppTheme.cardDark
              : AppTheme.pitchBlack,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isHovering
                      ? colors.primary
                      : occupant != null
                      ? occupant!.color.withValues(alpha: 0.65)
                      : const Color(0xFF232323),
                  width: isHovering ? 2 : 1.2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (occupant != null) ...[
                    ColorSwatchDot(
                      color: occupant!.color,
                      finish: occupant!.finish,
                      size: 32,
                      borderRadius: 16,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      occupant!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      slotLabel,
                      style: const TextStyle(
                        fontSize: 8.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ] else ...[
                    Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: isHovering
                          ? colors.primary
                          : AppTheme.borderDark,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      slotLabel,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Color(0xFF5C5C5C),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return DragTarget<int>(
      onWillAcceptWithDetails: (details) =>
          details.data != occupant?.id,
      onAcceptWithDetails: (details) {
        onDropPolish(details.data);
      },
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        final box = buildSlotBox(isHovering: isHovering);

        if (occupant == null || occupant!.id == null) {
          return box;
        }

        return LongPressDraggable<int>(
          data: occupant!.id!,
          delay: const Duration(milliseconds: 220),
          feedback: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.elevatedDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.7),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ColorSwatchDot(
                    color: occupant!.color,
                    finish: occupant!.finish,
                    size: 28,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    occupant!.name,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.35, child: box),
          child: box,
        );
      },
    );
  }
}

class _DraggableUnassignedChip extends StatelessWidget {
  const _DraggableUnassignedChip({
    required this.polish,
    required this.onTap,
  });

  final NailPolish polish;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final card = GestureDetector(
      onTap: onTap,
      child: Container(
        width: 84,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderDark),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ColorSwatchDot(
              color: polish.color,
              finish: polish.finish,
              size: 36,
              borderRadius: 18,
            ),
            const SizedBox(height: 6),
            Text(
              polish.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );

    if (polish.id == null) return card;

    return LongPressDraggable<int>(
      data: polish.id!,
      delay: const Duration(milliseconds: 200),
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.elevatedDark,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.accent, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ColorSwatchDot(
                color: polish.color,
                finish: polish.finish,
                size: 28,
              ),
              const SizedBox(width: 8),
              Text(
                polish.name,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: card),
      child: card,
    );
  }
}

class _TrayEditDialog extends StatefulWidget {
  const _TrayEditDialog({
    required this.initialName,
    required this.initialDescription,
    required this.isEditing,
  });

  final String initialName;
  final String initialDescription;
  final bool isEditing;

  @override
  State<_TrayEditDialog> createState() => _TrayEditDialogState();
}

class _TrayEditDialogState extends State<_TrayEditDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _descCtrl = TextEditingController(text: widget.initialDescription);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isEditing ? 'Tray bearbeiten' : 'Neues 3×5 Tray anlegen',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Name *',
              hintText: 'z. B. Tray 1 – Rottöne',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Notiz / Standort (optional)',
              hintText: 'z. B. Schublade oben links',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (
              name: _nameCtrl.text.trim(),
              description: _descCtrl.text.trim(),
            ),
          ),
          child: Text(widget.isEditing ? 'Speichern' : 'Anlegen'),
        ),
      ],
    );
  }
}
