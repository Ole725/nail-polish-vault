import 'package:material_ui/material_ui.dart';

import '../models/nail_polish.dart';
import '../theme/app_theme.dart';
import 'color_swatch_dot.dart';

class ColorPickerResult {
  const ColorPickerResult({
    required this.hex,
    this.suggestedFamily,
  });

  final String hex;
  final ColorFamily? suggestedFamily;
}

class ColorPickerSheet extends StatefulWidget {
  const ColorPickerSheet({
    super.key,
    required this.initialHex,
    this.finish = PolishFinish.creme,
  });

  final String initialHex;
  final PolishFinish finish;

  static Future<ColorPickerResult?> show(
    BuildContext context, {
    required String initialHex,
    PolishFinish finish = PolishFinish.creme,
  }) {
    return showModalBottomSheet<ColorPickerResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ColorPickerSheet(
        initialHex: initialHex,
        finish: finish,
      ),
    );
  }

  @override
  State<ColorPickerSheet> createState() => _ColorPickerSheetState();
}

class _ColorPickerSheetState extends State<ColorPickerSheet> {
  static const List<Color> _presets = [
    // Reds & Berries
    Color(0xFF8B0000),
    Color(0xFFB71C1C),
    Color(0xFFD32F2F),
    Color(0xFFE53935),
    Color(0xFF880E4F),
    Color(0xFFC2185B),
    // Pinks & Roses
    Color(0xFFE91E63),
    Color(0xFFF06292),
    Color(0xFFF8BBD0),
    Color(0xFFE8A0BF),
    // Nudes & Browns
    Color(0xFFF3E5DC),
    Color(0xFFE0C1B3),
    Color(0xFFC89D8B),
    Color(0xFFA17865),
    Color(0xFF5D4037),
    // Corals, Oranges, Golds
    Color(0xFFFF7043),
    Color(0xFFFF5252),
    Color(0xFFFFB74D),
    Color(0xFFD4AF37),
    Color(0xFFFFEB3B),
    // Greens & Teals
    Color(0xFF1B5E20),
    Color(0xFF2E7D32),
    Color(0xFF81C784),
    Color(0xFF00897B),
    Color(0xFF26C6DA),
    // Blues & Purples
    Color(0xFF0D47A1),
    Color(0xFF1976D2),
    Color(0xFF90CAF9),
    Color(0xFF4A148C),
    Color(0xFF8E24AA),
    Color(0xFFCE93D8),
    // Neutrals
    Color(0xFF111111),
    Color(0xFF424242),
    Color(0xFF9E9E9E),
    Color(0xFFE0E0E0),
    Color(0xFFFAFAFA),
  ];

  late HSVColor _hsv;
  late TextEditingController _hexController;

  @override
  void initState() {
    super.initState();
    final initialColor = NailPolish.parseHexColor(widget.initialHex);
    _hsv = HSVColor.fromColor(initialColor);
    _hexController = TextEditingController(
      text: NailPolish.colorToHex(initialColor),
    );
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Color get _currentColor => _hsv.toColor();

  void _updateFromHsv(HSVColor hsv) {
    setState(() {
      _hsv = hsv;
      _hexController.text = NailPolish.colorToHex(hsv.toColor());
    });
  }

  void _updateFromColor(Color color) {
    setState(() {
      _hsv = HSVColor.fromColor(color);
      _hexController.text = NailPolish.colorToHex(color);
    });
  }

  ColorFamily _suggestColorFamily(HSVColor hsv) {
    final h = hsv.hue;
    final s = hsv.saturation;
    final v = hsv.value;

    if (v < 0.16) return ColorFamily.black;
    if (s < 0.12 && v > 0.88) return ColorFamily.white;
    if (s < 0.16) return ColorFamily.grey;

    if (h >= 15 && h < 42 && s < 0.42 && v > 0.55) return ColorFamily.nude;
    if (h >= 10 && h < 45 && v < 0.55) return ColorFamily.brown;
    if (h < 12 || h >= 342) return ColorFamily.red;
    if (h >= 12 && h < 40) return ColorFamily.coral;
    if (h >= 40 && h < 70) return ColorFamily.yellow;
    if (h >= 70 && h < 165) return ColorFamily.green;
    if (h >= 165 && h < 252) return ColorFamily.blue;
    if (h >= 252 && h < 308) return ColorFamily.purple;
    return ColorFamily.pink;
  }

  @override
  Widget build(BuildContext context) {
    final hex = NailPolish.colorToHex(_currentColor);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.borderDark,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                ColorSwatchDot(
                  color: _currentColor,
                  finish: widget.finish,
                  size: 54,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Lackfarbe wählen',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$hex · ${_suggestColorFamily(_hsv).label}',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 112,
                  child: TextField(
                    controller: _hexController,
                    maxLength: 7,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Hex',
                      counterText: '',
                      isDense: true,
                    ),
                    onChanged: (value) {
                      final cleaned = value.trim().replaceAll('#', '');
                      if (cleaned.length == 6 &&
                          int.tryParse(cleaned, radix: 16) != null) {
                        setState(() {
                          _hsv = HSVColor.fromColor(
                            NailPolish.parseHexColor('#$cleaned'),
                          );
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Hue slider
            const Text(
              'Farbton',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            Container(
              height: 16,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFF0000),
                    Color(0xFFFFFF00),
                    Color(0xFF00FF00),
                    Color(0xFF00FFFF),
                    Color(0xFF0000FF),
                    Color(0xFFFF00FF),
                    Color(0xFFFF0000),
                  ],
                ),
              ),
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 16,
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: Colors.white,
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  value: _hsv.hue,
                  min: 0,
                  max: 360,
                  onChanged: (v) => _updateFromHsv(_hsv.withHue(v)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Saturation slider
            const Text(
              'Sättigung',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            Container(
              height: 16,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: [
                    _hsv.withSaturation(0).toColor(),
                    _hsv.withSaturation(1).toColor(),
                  ],
                ),
              ),
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 16,
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: Colors.white,
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  value: _hsv.saturation,
                  min: 0,
                  max: 1,
                  onChanged: (v) => _updateFromHsv(_hsv.withSaturation(v)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Brightness / Value slider
            const Text(
              'Helligkeit',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            Container(
              height: 16,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: [
                    Colors.black,
                    _hsv.withValue(1).toColor(),
                  ],
                ),
              ),
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 16,
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: Colors.white,
                  overlayShape: SliderComponentShape.noOverlay,
                ),
                child: Slider(
                  value: _hsv.value,
                  min: 0,
                  max: 1,
                  onChanged: (v) => _updateFromHsv(_hsv.withValue(v)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Beliebte Nagellack-Farben',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _presets.map((preset) {
                final selected =
                    NailPolish.colorToHex(preset) == hex;
                return GestureDetector(
                  onTap: () => _updateFromColor(preset),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: preset,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? Colors.white : AppTheme.borderDark,
                        width: selected ? 2.6 : 1.2,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(
                  ColorPickerResult(
                    hex: hex,
                    suggestedFamily: _suggestColorFamily(_hsv),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Farbe übernehmen',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
