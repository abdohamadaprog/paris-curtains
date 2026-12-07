import 'package:flutter/material.dart';

/// أيقونات 3D لأنظمة الستائر.
///
/// المعنى (اتراجع من مراجع curtain heading styles):
/// - ويفي: طيات موجية S-fold على تراك واحد.
/// - دابل ويفي: طبقتين ويفي على تراكين (خفيف + ثقيل).
/// - حلقات كبس: عيون معدنية Grommet/Eyelet مثبتة في شريط القماش على الماسورة.
///
/// BUILD-TOOL-NOTE: ملف مستقل في core عشان يُستخدم في المعرض والرفع والمقاسات
/// من غير ما نلمس منطق الحفظ أو أسماء الأقسام في Firestore.
class CurtainCategoryIcon extends StatelessWidget {
  const CurtainCategoryIcon({
    super.key,
    required this.category,
    this.size = 16,
    this.color = const Color(0xFFD9B36C),
    this.active = false,
  });

  final String category;
  final double size;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final kind = _kindOf(category);
    if (kind != _CurtainIconKind.fallback) {
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _CurtainIconPainter(
            kind: kind,
            color: color,
            active: active,
          ),
        ),
      );
    }

    final icon = _fallbackIcon(category);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.translate(
            offset: Offset(0, size * 0.055),
            child: Icon(
              icon,
              size: size,
              color: Colors.black.withValues(alpha: 0.28),
            ),
          ),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(color, Colors.white, 0.55) ?? color,
                color,
                Color.lerp(color, Colors.black, 0.32) ?? color,
              ],
            ).createShader(bounds),
            child: Icon(icon, size: size, color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// أيقونة جاهزة لشرائح الأقسام: بترجع null للاقسام اللي مش من الأنظمة التلاتة،
  /// عشان الشريحة تحتفظ بنقطتها المعتادة بدل ما نغيّر كل حاجة.
  static Widget? forCategoryChip(
    String category, {
    required Color color,
    bool active = false,
  }) {
    final kind = _kindOf(category);
    if (kind == _CurtainIconKind.fallback) return null;
    return CurtainCategoryIcon(
      category: category,
      size: 14,
      color: color,
      active: active,
    );
  }

  static _CurtainIconKind _kindOf(String raw) {
    final value = raw.trim().toLowerCase();
    if (value == 'ويفي' || value == 'wave' || value == 's-fold') {
      return _CurtainIconKind.wave;
    }
    if (value == 'دابل ويفي' ||
        value == 'double_wave' ||
        value == 'double wave' ||
        value == 'double-wave') {
      return _CurtainIconKind.doubleWave;
    }
    if (value == 'حلقات كبس' ||
        value == 'حلقات كبس ومواسير' ||
        value == 'كبس ومواسير' ||
        value == 'مواسير' ||
        value == 'press' ||
        value == 'eyelet' ||
        value == 'grommet') {
      return _CurtainIconKind.grommet;
    }
    return _CurtainIconKind.fallback;
  }

  static IconData _fallbackIcon(String raw) {
    switch (raw.trim()) {
      case 'بلتكانة':
        return Icons.window_rounded;
      case 'إكسسوارات':
      case 'اكسسوارات':
        return Icons.category_rounded;
      case 'كل الستائر':
      case 'ستائر':
      case 'الكل':
        return Icons.apps_rounded;
      default:
        return Icons.curtains_rounded;
    }
  }
}

enum _CurtainIconKind { wave, doubleWave, grommet, fallback }

class _CurtainIconPainter extends CustomPainter {
  const _CurtainIconPainter({
    required this.kind,
    required this.color,
    required this.active,
  });

  final _CurtainIconKind kind;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24;
    canvas.save();
    canvas.scale(scale, scale);

    switch (kind) {
      case _CurtainIconKind.wave:
        _drawRail(canvas, const Offset(3.5, 4.3), const Offset(20.5, 4.3));
        _drawWavePanel(canvas, offset: Offset.zero, tint: color, opacity: 1);
        break;
      case _CurtainIconKind.doubleWave:
        // التراك الخلفي أولًا (أفتح وأقل وضوحًا)، ثم الطبقة الأمامية.
        _drawRail(
          canvas,
          const Offset(4.5, 3.2),
          const Offset(21.5, 3.2),
          alpha: 0.55,
        );
        _drawWavePanel(
          canvas,
          offset: const Offset(1.6, 0.7),
          tint: Color.lerp(color, Colors.white, 0.42) ?? color,
          opacity: 0.72,
        );
        _drawRail(canvas, const Offset(2.8, 5.0), const Offset(20.0, 5.0));
        _drawWavePanel(
          canvas,
          offset: const Offset(-0.6, 1.0),
          tint: color,
          opacity: 1,
        );
        break;
      case _CurtainIconKind.grommet:
        _drawGrommet(canvas);
        break;
      case _CurtainIconKind.fallback:
        break;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CurtainIconPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.active != active;

  LinearGradient _metalGradient(Color base, {double alpha = 1}) {
    Color shade(Color c) => c.withValues(alpha: alpha);
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        shade(Color.lerp(base, Colors.white, 0.62) ?? base),
        shade(base),
        shade(Color.lerp(base, Colors.black, 0.38) ?? base),
      ],
      stops: const [0.0, 0.48, 1.0],
    );
  }

  void _drawRail(Canvas canvas, Offset start, Offset end, {double alpha = 1}) {
    final shader = _metalGradient(
      color,
      alpha: alpha,
    ).createShader(const Rect.fromLTWH(0, 0, 24, 24));
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color.withValues(alpha: (active ? 0.30 : 0.18) * alpha)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
    );
    canvas.drawLine(
      start,
      end,
      Paint()
        ..shader = shader
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  /// طيات ويفي موجية (S-fold) بثلاث موجات + لمعة على حافة كل طية.
  void _drawWavePanel(
    Canvas canvas, {
    required Offset offset,
    required Color tint,
    required double opacity,
  }) {
    final rect = Rect.fromLTWH(0, 0, 24, 24).translate(offset.dx, offset.dy);
    final shader = _metalGradient(tint, alpha: opacity).createShader(rect);
    final fill = Paint()
      ..shader = shader
      ..style = PaintingStyle.fill
      ..color = tint.withValues(alpha: opacity);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.45
      ..color = Color.lerp(
        tint,
        Colors.white,
        0.78,
      )!.withValues(alpha: 0.55 * opacity);

    for (var i = 0; i < 3; i++) {
      final x = 4.0 + (i * 5.4) + offset.dx;
      final top = 6.5 + offset.dy;
      final path = Path()
        ..moveTo(x, top)
        ..cubicTo(x + 3.2, top + 3.0, x - 0.8, top + 6.0, x + 2.4, top + 8.7)
        ..cubicTo(x + 5.2, top + 11.1, x + 1.0, top + 12.9, x + 3.0, top + 14.5)
        ..lineTo(x + 4.8, top + 14.5)
        ..cubicTo(x + 2.8, top + 12.9, x + 7.0, top + 11.1, x + 4.2, top + 8.7)
        ..cubicTo(x + 1.0, top + 6.0, x + 5.0, top + 3.0, x + 1.8, top)
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.20 * opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1),
      );
      canvas.drawPath(path.shift(const Offset(0.25, 0.35)), fill);
      canvas.drawPath(path, edge);
    }
  }

  /// شريط قماش + عيون كبس معدنية (eyelet/grommet) على الماسورة.
  void _drawGrommet(Canvas canvas) {
    _drawRail(canvas, const Offset(2.8, 4.0), const Offset(21.2, 4.0));

    final fabric = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4.2, 5.6, 15.6, 14.6),
      const Radius.circular(2.8),
    );
    canvas.drawRRect(
      fabric.shift(const Offset(0.2, 0.4)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.3),
    );
    canvas.drawRRect(
      fabric,
      Paint()
        ..shader = _metalGradient(
          Color.lerp(color, const Color(0xFF8C6A35), 0.35) ?? color,
        ).createShader(const Rect.fromLTWH(0, 0, 24, 24)),
    );

    // خيوط القماش الخفيفة عشان الشريط يبان قماش مش مجرد مستطيل.
    final weave = Paint()
      ..color = Colors.white.withValues(alpha: 0.13)
      ..strokeWidth = 0.4;
    for (final x in const [6.4, 10.8, 15.2, 19.4]) {
      canvas.drawLine(Offset(x, 11.2), Offset(x, 19.2), weave);
    }

    for (final x in const [8.2, 12.0, 15.8]) {
      final center = Offset(x, 8.6);
      canvas.drawCircle(
        center,
        2.5,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.9),
      );
      canvas.drawCircle(
        center,
        2.3,
        Paint()
          ..shader = _metalGradient(
            color,
          ).createShader(Rect.fromCircle(center: center, radius: 2.3)),
      );
      // جوف الحلقة: داكن + لمعة صغيرة من فوق.
      canvas.drawCircle(center, 1.25, Paint()..color = const Color(0xFF171008));
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 2.15),
        3.5,
        2.0,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.72)
          ..strokeWidth = 0.45
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
  }
}
