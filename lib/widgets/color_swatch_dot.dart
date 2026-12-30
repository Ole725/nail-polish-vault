import 'package:material_ui/material_ui.dart';

import '../models/nail_polish.dart';
import '../theme/app_theme.dart';

class ColorSwatchDot extends StatelessWidget {
  const ColorSwatchDot({
    super.key,
    required this.color,
    this.finish = PolishFinish.creme,
    this.size = 44,
    this.borderRadius,
    this.showBorder = true,
  });

  final Color color;
  final PolishFinish finish;
  final double size;
  final double? borderRadius;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius ?? size * 0.3);
    final isLight = color.computeLuminance() > 0.72;
    final isVeryDark = color.computeLuminance() < 0.08;

    Gradient? overlayGradient;
    if (finish == PolishFinish.holo) {
      overlayGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.35),
          const Color(0x6600E5FF),
          const Color(0x66FF4081),
          const Color(0x66FFD740),
        ],
      );
    } else if (finish == PolishFinish.metallic ||
        finish == PolishFinish.chrome) {
      overlayGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.45),
          Colors.transparent,
          Colors.black.withValues(alpha: 0.25),
        ],
      );
    } else if (finish != PolishFinish.matte) {
      overlayGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.center,
        colors: [
          Colors.white.withValues(alpha: isLight ? 0.25 : 0.32),
          Colors.transparent,
        ],
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: radius,
        border: showBorder
            ? Border.all(
                color: isVeryDark
                    ? Colors.white.withValues(alpha: 0.28)
                    : AppTheme.borderDark,
                width: 1.2,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (overlayGradient != null)
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: overlayGradient,
              ),
            ),
          if (finish == PolishFinish.glitter ||
              finish == PolishFinish.shimmer ||
              finish == PolishFinish.holo)
            Center(
              child: Icon(
                Icons.auto_awesome,
                size: size * 0.4,
                color: isLight
                    ? Colors.black.withValues(alpha: 0.45)
                    : Colors.white.withValues(alpha: 0.78),
              ),
            ),
        ],
      ),
    );
  }
}
