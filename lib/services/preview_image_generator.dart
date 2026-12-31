import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../models/nail_polish.dart';

class ExtractedColorInfo {
  const ExtractedColorInfo({
    required this.hex,
    required this.color,
    required this.family,
  });

  final String hex;
  final Color color;
  final ColorFamily family;
}

class PreviewImageGenerator {
  /// Extracts the dominant nail polish color from a downloaded product/swatch image
  /// completely on-device by clustering saturated non-background pixels.
  static Future<ExtractedColorInfo?> extractDominantColor(
    Uint8List imageBytes,
  ) async {
    try {
      final codec = await ui.instantiateImageCodec(
        imageBytes,
        targetWidth: 96,
        targetHeight: 96,
      );
      final frame = await codec.getNextFrame();
      final uiImage = frame.image;
      final byteData = await uiImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      uiImage.dispose();
      codec.dispose();
      if (byteData == null) return null;

      final pixels = byteData.buffer.asUint8List();
      final buckets = <int, _ColorBucket>{};
      final fallbackBuckets = <int, _ColorBucket>{};

      for (int i = 0; i + 3 < pixels.length; i += 4) {
        final a = pixels[i + 3];
        if (a < 180) continue;
        final r = pixels[i];
        final g = pixels[i + 1];
        final b = pixels[i + 2];

        // Skip pure/near-white studio background & pure-black edges
        if (r > 238 && g > 238 && b > 238) continue;
        if (r < 12 && g < 12 && b < 12) continue;

        final hsv = HSVColor.fromColor(Color.fromARGB(255, r, g, b));

        // Quantize into coarse hue/sat/val bucket
        final hBin = (hsv.hue / 18).floor().clamp(0, 19);
        final sBin = (hsv.saturation * 4).floor().clamp(0, 3);
        final vBin = (hsv.value * 4).floor().clamp(0, 3);
        final key = (hBin << 6) | (sBin << 3) | vBin;

        final isColorful = hsv.saturation >= 0.22 && hsv.value >= 0.14;
        final target = isColorful ? buckets : fallbackBuckets;
        final weight = isColorful ? (1.0 + hsv.saturation * 2.5) : 1.0;

        final bucket = target.putIfAbsent(key, () => _ColorBucket());
        bucket.rSum += r * weight;
        bucket.gSum += g * weight;
        bucket.bSum += b * weight;
        bucket.weightSum += weight;
      }

      final chosenMap = buckets.isNotEmpty ? buckets : fallbackBuckets;
      if (chosenMap.isEmpty) return null;

      _ColorBucket? best;
      for (final b in chosenMap.values) {
        if (best == null || b.weightSum > best.weightSum) {
          best = b;
        }
      }
      if (best == null || best.weightSum == 0) return null;

      final color = Color.fromARGB(
        255,
        (best.rSum / best.weightSum).round().clamp(0, 255),
        (best.gSum / best.weightSum).round().clamp(0, 255),
        (best.bSum / best.weightSum).round().clamp(0, 255),
      );
      final hex = NailPolish.colorToHex(color);
      return ExtractedColorInfo(
        hex: hex,
        color: color,
        family: suggestColorFamily(color),
      );
    } catch (_) {
      return null;
    }
  }

  static ColorFamily suggestColorFamily(Color color) {
    final hsv = HSVColor.fromColor(color);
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

  /// Generates a high-contrast glossy brush-stroke Swatch PNG on dark OLED slate.
  static Future<Uint8List?> generateSwatchPreviewBytes(
    Color color,
    PolishFinish finish,
  ) async {
    const double size = 640;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));

    // Dark matte slate background
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, size, size),
      Paint()..color = const Color(0xFF0E0E11),
    );

    // Subtle colored ambient glow
    final glowPaint = Paint()
      ..shader = ui.Gradient.radial(
        const Offset(size / 2, size / 2),
        size * 0.48,
        [
          color.withValues(alpha: 0.25),
          const Color(0x00000000),
        ],
      );
    canvas.drawRect(const Rect.fromLTWH(0, 0, size, size), glowPaint);

    // Sweeping brush stroke path
    final strokePath = Path()
      ..moveTo(96, 470)
      ..cubicTo(190, 290, 310, 240, 540, 150)
      ..cubicTo(568, 225, 535, 310, 445, 370)
      ..cubicTo(310, 455, 220, 515, 130, 530)
      ..close();

    final baseDark = Color.lerp(color, Colors.black, 0.28)!;
    final baseLight = Color.lerp(color, Colors.white, 0.16)!;
    final brushPaint = Paint()
      ..shader = ui.Gradient.linear(
        const Offset(100, 160),
        const Offset(540, 520),
        [baseLight, color, baseDark],
        const [0.0, 0.55, 1.0],
      );
    canvas.drawPath(strokePath, brushPaint);

    // Specular wet-shine highlight unless Matte
    if (finish != PolishFinish.matte) {
      final shinePath = Path()
        ..moveTo(145, 440)
        ..cubicTo(225, 310, 335, 260, 495, 185);
      canvas.drawPath(
        shinePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 18
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.34),
      );
    }

    _drawFinishSparkles(
      canvas,
      const Rect.fromLTWH(130, 190, 390, 300),
      finish,
      seed: color.toARGB32(),
    );

    // Subtle preview badge
    _drawPreviewTag(canvas, size, 'VORSCHAU · ${NailPolish.colorToHex(color)}');

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    return data?.buffer.asUint8List();
  }

  /// Generates a stylized manicured-nails preview PNG in the exact polish color & finish.
  static Future<Uint8List?> generateNailsPreviewBytes(
    Color color,
    PolishFinish finish,
  ) async {
    const double size = 640;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));

    // Dark velvet background
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, size, size),
      Paint()..color = const Color(0xFF0C0C0E),
    );

    final glowPaint = Paint()
      ..shader = ui.Gradient.radial(
        const Offset(size / 2, size * 0.42),
        size * 0.52,
        [
          color.withValues(alpha: 0.28),
          const Color(0x00000000),
        ],
      );
    canvas.drawRect(const Rect.fromLTWH(0, 0, size, size), glowPaint);

    // Four elegant manicured fingers (almond nails)
    const fingers = [
      (152.0, 265.0, 90.0),
      (264.0, 195.0, 96.0),
      (380.0, 210.0, 94.0),
      (492.0, 275.0, 86.0),
    ];

    final skinLight = const Color(0xFFDCBA9F);
    final skinShadow = const Color(0xFFB58C72);
    final darkNail = Color.lerp(color, Colors.black, 0.3)!;

    for (int i = 0; i < fingers.length; i++) {
      final (cx, topY, fw) = fingers[i];
      final fingerRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - fw / 2, topY + 62, fw, size - topY),
        topLeft: Radius.circular(fw / 2),
        topRight: Radius.circular(fw / 2),
      );
      canvas.drawRRect(
        fingerRect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(cx - fw / 2, topY + 62),
            Offset(cx + fw / 2, topY + 62),
            [skinShadow, skinLight, skinShadow],
            const [0.0, 0.45, 1.0],
          ),
      );

      // Almond painted nail
      final nw = fw * 0.78;
      final nh = 132.0;
      final nailRect = Rect.fromLTWH(cx - nw / 2, topY, nw, nh);
      canvas.drawOval(
        nailRect,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(nailRect.left, nailRect.top),
            Offset(nailRect.right, nailRect.bottom),
            [Color.lerp(color, Colors.white, 0.12)!, color, darkNail],
            const [0.0, 0.55, 1.0],
          ),
      );
      canvas.drawOval(
        nailRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = darkNail.withValues(alpha: 0.7),
      );

      if (finish != PolishFinish.matte) {
        canvas.drawOval(
          Rect.fromLTWH(nailRect.left + 11, nailRect.top + 18, 12, 68),
          Paint()..color = Colors.white.withValues(alpha: 0.36),
        );
      }

      _drawFinishSparkles(
        canvas,
        nailRect.deflate(8),
        finish,
        seed: color.toARGB32() + i * 37,
        densityScale: 0.35,
      );
    }

    _drawPreviewTag(canvas, size, 'FINGER-VORSCHAU');

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    return data?.buffer.asUint8List();
  }

  static void _drawFinishSparkles(
    Canvas canvas,
    Rect area,
    PolishFinish finish, {
    required int seed,
    double densityScale = 1.0,
  }) {
    if (finish != PolishFinish.glitter &&
        finish != PolishFinish.holo &&
        finish != PolishFinish.shimmer &&
        finish != PolishFinish.chrome &&
        finish != PolishFinish.magnetic) {
      return;
    }

    final rng = Random(seed);
    final baseCount = (finish == PolishFinish.glitter || finish == PolishFinish.holo)
        ? 110
        : 45;
    final count = max(12, (baseCount * densityScale).round());
    const holoColors = [
      Color(0xE0FFFFFF),
      Color(0xD078E6FF),
      Color(0xD0FFA0DC),
      Color(0xD0FFEB82),
      Color(0xD0A0FFC8),
    ];

    for (int i = 0; i < count; i++) {
      final dx = area.left + rng.nextDouble() * area.width;
      final dy = area.top + rng.nextDouble() * area.height;
      final radius = 1.2 + rng.nextDouble() * (finish == PolishFinish.glitter ? 3.2 : 2.0);
      final col = finish == PolishFinish.holo
          ? holoColors[rng.nextInt(holoColors.length)]
          : Colors.white.withValues(alpha: 0.45 + rng.nextDouble() * 0.5);
      canvas.drawCircle(Offset(dx, dy), radius, Paint()..color = col);
    }
  }

  static void _drawPreviewTag(Canvas canvas, double size, String label) {
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: TextAlign.left,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    )
      ..pushStyle(ui.TextStyle(color: const Color(0xAAFFFFFF)))
      ..addText(label);
    final paragraph = builder.build()
      ..layout(ui.ParagraphConstraints(width: size - 48));
    canvas.drawParagraph(paragraph, const Offset(24, 20));
  }
}

class _ColorBucket {
  double rSum = 0;
  double gSum = 0;
  double bSum = 0;
  double weightSum = 0;
}
