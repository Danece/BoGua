import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_theme.dart';
import '../../core/theme/app_theme.dart';

/// 「仙器 × 雲紋」設計語言的共用裝飾：雲捲、祥雲、雲紋分隔線、玉牌框、
/// 牌匾與題字。占卜、歷史、資訊三頁共用，維持一致的視覺。

// ───────────────────────── 雲紋筆畫 ─────────────────────────

/// 畫一個雲捲（阿基米德螺線）：從 [center] 往外捲 [turns] 圈，終點在
/// 外側。[clockwise] 決定捲的方向。
void drawCloudCurl(
  Canvas canvas,
  Paint paint,
  Offset center,
  double radius, {
  double turns = 1.4,
  double startAngle = 0,
  bool clockwise = true,
}) {
  final path = Path();
  const steps = 48;
  final maxTheta = turns * 2 * math.pi;
  for (var i = 0; i <= steps; i++) {
    final t = i / steps;
    final theta = t * maxTheta;
    final a = startAngle + (clockwise ? theta : -theta);
    final p = center + Offset(math.cos(a), math.sin(a)) * (radius * t);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  canvas.drawPath(path, paint);
}

/// 一朵如意祥雲（原點為雲底中央，左右約 -30～+70、高約 32）：中間大捲、
/// 兩側小捲、上緣一道雲邊，底下一條往右飄出的雲尾。[scale] 等比縮放；
/// 要往左飄就先 `canvas.scale(-1, 1)`。
void drawCloudCluster(Canvas canvas, Paint paint, double scale) {
  canvas.save();
  canvas.scale(scale);
  drawCloudCurl(canvas, paint, const Offset(0, -14), 12, startAngle: math.pi);
  drawCloudCurl(
    canvas,
    paint,
    const Offset(-20, -6),
    7,
    startAngle: 0,
    clockwise: false,
  );
  drawCloudCurl(canvas, paint, const Offset(18, -6), 7, startAngle: math.pi);
  final outline = Path()
    ..moveTo(-27, -2)
    ..quadraticBezierTo(-30, -16, -16, -18)
    ..quadraticBezierTo(-12, -32, 2, -28)
    ..quadraticBezierTo(16, -32, 18, -18)
    ..quadraticBezierTo(30, -16, 26, -2);
  canvas.drawPath(outline, paint);
  final tail = Path()
    ..moveTo(-27, -2)
    ..quadraticBezierTo(0, 6, 26, -2)
    ..quadraticBezierTo(40, -8, 52, -2)
    ..quadraticBezierTo(60, 2, 70, -4);
  canvas.drawPath(tail, paint);
  canvas.restore();
}

Paint _strokePaint(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..color = color;

// ───────────────────────── 小型雲紋元件 ─────────────────────────

/// 單朵祥雲圖示。[flip] 讓雲尾改往左飄。
class CloudGlyph extends StatelessWidget {
  const CloudGlyph({
    super.key,
    this.width = 60,
    this.color = AppColors.primaryGlow,
    this.flip = false,
  });

  final double width;
  final Color color;
  final bool flip;

  @override
  Widget build(BuildContext context) {
    // 祥雲原始外框約 100×34（x：-30～70），依寬度等比縮放。
    return SizedBox(
      width: width,
      height: width * 0.36,
      child: CustomPaint(
        painter: _CloudGlyphPainter(color: color, flip: flip),
      ),
    );
  }
}

class _CloudGlyphPainter extends CustomPainter {
  const _CloudGlyphPainter({required this.color, required this.flip});

  final Color color;
  final bool flip;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    canvas.save();
    if (flip) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.translate(30 * scale, size.height - 2 * scale);
    drawCloudCluster(canvas, _strokePaint(color, 1.4 / scale), scale);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CloudGlyphPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.flip != flip;
}

/// 小雲捲，用來取代標題前的色條或圓點。
class CloudCurlMark extends StatelessWidget {
  const CloudCurlMark({
    super.key,
    this.size = 14,
    this.color = AppColors.resultGold,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _CurlMarkPainter(color)),
    );
  }
}

class _CurlMarkPainter extends CustomPainter {
  const _CurlMarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    drawCloudCurl(
      canvas,
      _strokePaint(color, 1.4),
      size.center(Offset.zero),
      size.shortestSide / 2 - 1,
      turns: 1.5,
      startAngle: math.pi,
    );
  }

  @override
  bool shouldRepaint(covariant _CurlMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 雲紋分隔線：中央一對相背的雲捲，往兩側延伸成漸淡的細線，線上各點綴
/// 一個小雲捲。
class CloudDivider extends StatelessWidget {
  const CloudDivider({
    super.key,
    this.color = AppColors.primaryGlow,
    this.opacity = 0.6,
  });

  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      width: double.infinity,
      child: CustomPaint(
        painter: _CloudDividerPainter(color.withValues(alpha: opacity)),
      ),
    );
  }
}

class _CloudDividerPainter extends CustomPainter {
  const _CloudDividerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final mid = size.width / 2;
    final paint = _strokePaint(color, 1.3);

    drawCloudCurl(canvas, paint, Offset(mid - 9, cy), 8);
    drawCloudCurl(canvas, paint, Offset(mid + 9, cy), 8, startAngle: math.pi);

    final small = _strokePaint(color, 1);
    for (final side in [-1.0, 1.0]) {
      final start = Offset(mid + side * 18, cy);
      final end = Offset(side < 0 ? 0 : size.width, cy);
      canvas.drawLine(
        start,
        end,
        Paint()
          ..strokeWidth = 1
          ..shader = LinearGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromPoints(start, end)),
      );
      drawCloudCurl(
        canvas,
        small,
        Offset(mid + side * size.width * 0.22, cy - 4),
        4,
        turns: 1.2,
        startAngle: side < 0 ? 0 : math.pi,
        clockwise: side > 0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CloudDividerPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// 置中的題字：兩側漸淡的細線夾著「◆ 標題 ◆」。
class OrnateTitle extends StatelessWidget {
  const OrnateTitle(this.text, {super.key, this.color = AppColors.resultGold});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget line(bool leading) => Expanded(
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: leading
                ? [color.withValues(alpha: 0), color.withValues(alpha: 0.6)]
                : [color.withValues(alpha: 0.6), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );

    return Row(
      children: [
        line(true),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            '◆  $text  ◆',
            style: AppTextTheme.uiLabelStyle.copyWith(
              fontSize: 12,
              letterSpacing: 3,
              color: color,
            ),
          ),
        ),
        line(false),
      ],
    );
  }
}

// ───────────────────────── 玉牌 ─────────────────────────

/// 玉牌框：外框（帶光暈）與內框兩道線，四角各捲一個金色如意雲頭。內容
/// 的內距建議至少 20，才不會壓到角落的雲頭。
class JadeFrame extends StatelessWidget {
  const JadeFrame({
    super.key,
    required this.child,
    this.color = AppColors.primaryGlow,
    this.cornerColor = AppColors.resultGold,
    this.emphasis = 1,
    this.padding = const EdgeInsets.all(22),
  });

  final Widget child;
  final Color color;
  final Color cornerColor;

  /// 0～1，框線與底色的強度；次要卡片用較低的值。
  final double emphasis;
  final EdgeInsetsGeometry padding;

  static const double radius = 14;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: JadeFramePainter(
        color: color,
        cornerColor: cornerColor,
        emphasis: emphasis,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.04 + 0.06 * emphasis),
              color.withValues(alpha: 0.02),
            ],
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class JadeFramePainter extends CustomPainter {
  const JadeFramePainter({
    required this.color,
    this.cornerColor = AppColors.resultGold,
    this.emphasis = 1,
  });

  final Color color;
  final Color cornerColor;
  final double emphasis;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(JadeFrame.radius),
    );
    canvas
      ..drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: 0.25 * emphasis)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = color.withValues(alpha: 0.35 + 0.4 * emphasis),
      )
      ..drawRect(
        Rect.fromLTRB(6, 6, w - 6, h - 6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = color.withValues(alpha: 0.15 + 0.2 * emphasis),
      );

    final curl = _strokePaint(
      cornerColor.withValues(alpha: 0.5 + 0.35 * emphasis),
      1.2,
    );
    const inset = 13.0;
    final corners = [
      (const Offset(inset, inset), math.pi * 1.25),
      (Offset(w - inset, inset), math.pi * 1.75),
      (Offset(w - inset, h - inset), math.pi * 0.25),
      (Offset(inset, h - inset), math.pi * 0.75),
    ];
    for (final (point, angle) in corners) {
      drawCloudCurl(canvas, curl, point, 6, turns: 1.3, startAngle: angle);
    }
  }

  @override
  bool shouldRepaint(covariant JadeFramePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.cornerColor != cornerColor ||
      oldDelegate.emphasis != emphasis;
}

/// 玉牌＋牌匾：[JadeFrame] 的上框線正中央壓著一塊寫著 [title] 的牌匾。
class JadeCard extends StatelessWidget {
  const JadeCard({
    super.key,
    required this.title,
    required this.child,
    this.color = AppColors.primaryGlow,
    this.emphasis = 1,
    this.padding = const EdgeInsets.fromLTRB(22, 30, 22, 22),
  });

  final String title;
  final Widget child;
  final Color color;
  final double emphasis;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // 牌匾有一半凸出在框外，預留空間避免蓋到上方元件。
      padding: const EdgeInsets.only(top: 12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          JadeFrame(
            color: color,
            emphasis: emphasis,
            padding: padding,
            child: SizedBox(width: double.infinity, child: child),
          ),
          Positioned(
            top: -12,
            left: 0,
            right: 0,
            child: Center(child: Plaque(title)),
          ),
        ],
      ),
    );
  }
}

/// 印章框：雙線方框、深色底，用來襯托卦象圖示，像蓋在紙上的一枚印。
class HexagramSeal extends StatelessWidget {
  const HexagramSeal({
    super.key,
    required this.child,
    this.size = 64,
    this.color = AppColors.resultGold,
  });

  final Widget child;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.85), width: 1.3),
        boxShadow: AppGlow.shadow(color, intensity: 0.35),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: color.withValues(alpha: 0.4), width: 0.8),
          color: color.withValues(alpha: 0.05),
        ),
        child: child,
      ),
    );
  }
}

/// 牌匾：深底金框的小匾額，寫著「◈ 標題 ◈」。
class Plaque extends StatelessWidget {
  const Plaque(this.text, {super.key, this.color = AppColors.resultGold});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color, width: 1.2),
        boxShadow: AppGlow.shadow(color, intensity: 0.6),
      ),
      child: Text(
        '◈ $text ◈',
        style: AppTextTheme.uiLabelStyle.copyWith(
          fontSize: 13,
          letterSpacing: 3,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
