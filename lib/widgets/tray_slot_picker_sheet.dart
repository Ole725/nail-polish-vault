import 'package:material_ui/material_ui.dart';

import '../data/vault_controller.dart';
import '../models/polish_tray.dart';
import '../theme/app_theme.dart';

class TraySlotSelection {
  const TraySlotSelection({
    required this.trayId,
    required this.row,
    required this.col,
  });

  final int trayId;
  final int row;
  final int col;
}

class TraySlotPickerSheet extends StatefulWidget {
  const TraySlotPickerSheet({
    super.key,
    required this.controller,
    this.title = 'Tray-Fach wählen (3×5)',
    this.subtitle,
    this.allowOccupied = false,
  });

  final VaultController controller;
  final String title;
  final String? subtitle;
  final bool allowOccupied;

  static Future<TraySlotSelection?> show(
    BuildContext context, {
    required VaultController controller,
    String title = 'Tray-Fach wählen (3×5)',
    String? subtitle,
    bool allowOccupied = false,
  }) {
    return showModalBottomSheet<TraySlotSelection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TraySlotPickerSheet(
        controller: controller,
        title: title,
        subtitle: subtitle,
        allowOccupied: allowOccupied,
      ),
    );
  }

  @override
  State<TraySlotPickerSheet> createState() => _TraySlotPickerSheetState();
}

class _TraySlotPickerSheetState extends State<TraySlotPickerSheet> {
  int? _selectedTrayId;

  @override
  void initState() {
    super.initState();
    if (widget.controller.trays.isNotEmpty) {
      _selectedTrayId = widget.controller.trays.first.id;
    }
  }

  Future<void> _createQuickTray() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _QuickTrayDialog(
        initialName: 'Tray ${widget.controller.trays.length + 1}',
      ),
    );
    if (name != null && name.isNotEmpty) {
      final newId = await widget.controller.addTray(name: name);
      if (mounted) {
        setState(() => _selectedTrayId = newId);
      }
    }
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

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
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
                          widget.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            widget.subtitle!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _createQuickTray,
                    tooltip: 'Neues Tray',
                    icon: const Icon(Icons.add_box_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (trays.isEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderDark),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Du hast noch kein 3×5 Tray angelegt.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _createQuickTray,
                        icon: const Icon(Icons.add),
                        label: const Text('Erstes Tray erstellen'),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: trays.map((tray) {
                      final selected = tray.id == activeTray?.id;
                      final count = widget.controller.occupiedCountForTray(
                        tray.id!,
                      );
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('${tray.name} ($count/15)'),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _selectedTrayId = tray.id),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                if (activeTray != null)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: PolishTray.capacity,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: PolishTray.cols,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.95,
                        ),
                    itemBuilder: (_, index) {
                      final row = index ~/ PolishTray.cols;
                      final col = index % PolishTray.cols;
                      final occupant = widget.controller.polishAtSlot(
                        activeTray.id!,
                        row,
                        col,
                      );
                      final canPick =
                          occupant == null || widget.allowOccupied;

                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: canPick
                            ? () => Navigator.of(context).pop(
                                TraySlotSelection(
                                  trayId: activeTray.id!,
                                  row: row,
                                  col: col,
                                ),
                              )
                            : null,
                        child: Container(
                          decoration: BoxDecoration(
                            color: occupant != null
                                ? AppTheme.cardDark
                                : AppTheme.pitchBlack,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: occupant != null
                                  ? AppTheme.borderDark
                                  : Theme.of(context).colorScheme.primary
                                        .withValues(alpha: 0.55),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (occupant != null)
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: occupant.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white24),
                                  ),
                                )
                              else
                                Icon(
                                  Icons.add_rounded,
                                  size: 20,
                                  color: Theme.of(context).colorScheme.primary
                                      .withValues(alpha: 0.85),
                                ),
                              const SizedBox(height: 4),
                              Text(
                                'R${row + 1}·F${col + 1}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: occupant != null
                                      ? AppTheme.textSecondary
                                      : AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
              const SizedBox(height: 14),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Ohne Tray fortfahren'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickTrayDialog extends StatefulWidget {
  const _QuickTrayDialog({required this.initialName});

  final String initialName;

  @override
  State<_QuickTrayDialog> createState() => _QuickTrayDialogState();
}

class _QuickTrayDialogState extends State<_QuickTrayDialog> {
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Neues 3×5 Tray anlegen'),
      content: TextField(
        controller: _nameCtrl,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Tray-Name',
          hintText: 'z. B. Tray 1 – Rottöne',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _nameCtrl.text.trim()),
          child: const Text('Anlegen'),
        ),
      ],
    );
  }
}
