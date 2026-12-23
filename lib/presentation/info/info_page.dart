import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_theme.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/divination_history_repository.dart';
import '../shared_widgets/confirm_dialog.dart';
import '../shared_widgets/xian_ornaments.dart';

/// 系統資訊頁。設計理念取自「仙器」與「雲紋」：
/// - 頁首是一面八卦鏡：外圈六十四道刻度、先天八卦環繞、中央太極緩緩
///   轉動，兩側有祥雲托著。
/// - 各區塊以「如意雲頭」框角的玉牌呈現，區塊之間用雲紋分隔。
/// - 收錄統計做成印章樣式；免責聲明做成上下有軸的卷軸。
class InfoPage extends ConsumerWidget {
  const InfoPage({super.key});

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDestructiveConfirmDialog(
      context,
      title: '清空全部紀錄',
      message: '確定要刪除所有占卜歷史紀錄嗎？此動作無法復原。',
      confirmLabel: '清空',
    );
    if (!confirmed) return;

    try {
      // 跟歷史紀錄頁共用同一個 notifier，清空後歷史頁的清單狀態也會
      // 一併重新整理，不會出現兩邊不同步的情況。
      await ref.read(divinationHistoryProvider.notifier).clear();
    } catch (error) {
      debugPrint('清空占卜歷史紀錄失敗：$error');
    }

    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已清空所有占卜歷史紀錄')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('系統資訊')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _AppHeaderSection(),
            const SizedBox(height: 8),
            const CloudDivider(),
            const SizedBox(height: 8),
            const JadeCard(title: '典籍所本', child: _SourceInfoBody()),
            const SizedBox(height: 8),
            const JadeCard(title: '問卜之道', child: _UsageSteps()),
            const SizedBox(height: 24),
            const _DisclaimerScroll(),
            const SizedBox(height: 28),
            const CloudDivider(color: AppColors.danger, opacity: 0.35),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _confirmClearAll(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger, width: 1.2),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.delete_sweep_outlined),
              label: const Text('清除所有資料'),
            ),
            const SizedBox(height: 32),
            const _Footer(),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── 頁首：八卦鏡 ─────────────────────────

/// 頁首：祥雲托著的八卦鏡、App 名稱、題詞與版本。
class _AppHeaderSection extends StatelessWidget {
  const _AppHeaderSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          // 撐滿整行寬度，祥雲才畫得到八卦鏡外側，不會擠在鏡子後面。
          width: double.infinity,
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 鏡後的祥雲：左右各一朵，略低於鏡心，像托著法器。
              Positioned.fill(
                child: CustomPaint(
                  painter: _HeaderCloudsPainter(
                    color: AppColors.primaryGlow.withValues(alpha: 0.35),
                  ),
                ),
              ),
              const _BaguaMirror(size: 160),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '道標',
          textAlign: TextAlign.center,
          style: AppTextTheme.guaTitleStyle.copyWith(
            fontSize: 30,
            letterSpacing: 8,
            color: AppColors.resultGold,
            shadows: AppGlow.shadow(AppColors.resultGold).cast<Shadow>(),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '居則觀其象而玩其辭　動則觀其變而玩其占',
          textAlign: TextAlign.center,
          style: AppTextTheme.guaCiStyle.copyWith(
            fontSize: 13,
            letterSpacing: 1,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final info = snapshot.data;
            final text = info == null
                ? '版本載入中…'
                : '版本 v${info.version}（build ${info.buildNumber}）';
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.resultGold.withValues(alpha: 0.45),
                ),
                color: AppColors.resultGold.withValues(alpha: 0.06),
              ),
              child: Text(
                text,
                style: AppTextTheme.uiLabelStyle.copyWith(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// 八卦鏡：外圈 64 道刻度、先天八卦環繞，中央太極緩緩自轉（系統開啟
/// 「減少動態效果」時靜止不動）。
class _BaguaMirror extends StatefulWidget {
  const _BaguaMirror({required this.size});

  final double size;

  @override
  State<_BaguaMirror> createState() => _BaguaMirrorState();
}

class _BaguaMirrorState extends State<_BaguaMirror>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              size: Size.square(size),
              painter: const _MirrorRimPainter(),
            ),
          ),
          for (var i = 0; i < 8; i++) _trigram(i, size),
          RepaintBoundary(
            child: RotationTransition(
              turns: _spin,
              child: CustomPaint(
                size: Size.square(size * 0.34),
                painter: const _TaijiPainter(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 先天八卦：乾在上（南），順時針依序為 巽、坎、艮、坤、震、離、兌。
  static const List<String> _trigrams = [
    '☰', '☴', '☵', '☶', '☷', '☳', '☲', '☱', //
  ];

  Widget _trigram(int index, double size) {
    final angle = index * math.pi / 4;
    final r = size * 0.33;
    return Transform.translate(
      offset: Offset(r * math.sin(angle), -r * math.cos(angle)),
      child: Transform.rotate(
        angle: angle,
        child: Text(
          _trigrams[index],
          style: TextStyle(
            fontFamily: 'NotoSansSymbols2',
            fontSize: size * 0.13,
            height: 1,
            color: AppColors.primaryGlow,
            shadows: AppGlow.shadow(AppColors.primaryGlow).cast<Shadow>(),
          ),
        ),
      ),
    );
  }
}

/// 八卦鏡的鏡框：金色外緣、64 道刻度、內外數圈細環。
class _MirrorRimPainter extends CustomPainter {
  const _MirrorRimPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    const gold = AppColors.resultGold;
    const cyan = AppColors.primaryGlow;

    // 鏡面底色：中央微亮、往外漸暗。
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            cyan.withValues(alpha: 0.10),
            AppColors.backgroundDarker.withValues(alpha: 0.9),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // 外緣：金色光暈 + 雙線。
    canvas
      ..drawCircle(
        c,
        r - 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = gold.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawCircle(
        c,
        r - 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = gold,
      )
      ..drawCircle(
        c,
        r - 6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = gold.withValues(alpha: 0.6),
      );

    // 64 道刻度（每 8 道加長一道，對應八卦分區）。
    final tick = Paint()
      ..strokeWidth = 1
      ..color = gold.withValues(alpha: 0.7);
    for (var i = 0; i < 64; i++) {
      final a = i * 2 * math.pi / 64;
      final long = i % 8 == 4;
      final dir = Offset(math.sin(a), -math.cos(a));
      canvas.drawLine(
        c + dir * (r - 8),
        c + dir * (r - (long ? 16 : 12)),
        tick,
      );
    }

    // 八卦環的內外界線與中央太極的外環。
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = cyan.withValues(alpha: 0.45);
    canvas
      ..drawCircle(c, r * 0.80, ring)
      ..drawCircle(c, r * 0.48, ring)
      ..drawCircle(
        c,
        r * 0.38,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = gold.withValues(alpha: 0.7),
      );
  }

  @override
  bool shouldRepaint(covariant _MirrorRimPainter oldDelegate) => false;
}

/// 太極：金色為陽、深色為陰，各含一點對方。
class _TaijiPainter extends CustomPainter {
  const _TaijiPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    const yang = AppColors.resultGold;
    const yin = AppColors.backgroundDarker;

    final whole = Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = yang.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawCircle(c, r, Paint()..color = yin);

    final topSmall = Offset(c.dx, c.dy - r / 2);
    final bottomSmall = Offset(c.dx, c.dy + r / 2);
    final rightHalf = Path()
      ..moveTo(c.dx, c.dy - r)
      ..arcTo(whole, -math.pi / 2, math.pi, false)
      ..close();
    final yangPath = Path.combine(
      PathOperation.difference,
      Path.combine(
        PathOperation.union,
        rightHalf,
        Path()..addOval(Rect.fromCircle(center: topSmall, radius: r / 2)),
      ),
      Path()..addOval(Rect.fromCircle(center: bottomSmall, radius: r / 2)),
    );
    canvas
      ..drawPath(yangPath, Paint()..color = yang)
      ..drawCircle(topSmall, r * 0.14, Paint()..color = yin)
      ..drawCircle(bottomSmall, r * 0.14, Paint()..color = yang)
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = yang,
      );
  }

  @override
  bool shouldRepaint(covariant _TaijiPainter oldDelegate) => false;
}

/// 頁首兩側的祥雲：各由三個雲捲與一條托底的雲尾組成，左右鏡像。
class _HeaderCloudsPainter extends CustomPainter {
  const _HeaderCloudsPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = color;
    final cy = size.height * 0.68;
    final mid = size.width / 2;
    // 雲朵放在八卦鏡（直徑 160）外側，窄螢幕時往內收一點。
    final offset = math.min(size.width / 2 - 40, 120.0);

    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(mid + side * offset, cy);
      canvas.scale(side, 1);
      drawCloudCluster(canvas, paint, 1);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _HeaderCloudsPainter oldDelegate) =>
      oldDelegate.color != color;
}

// ───────────────────────── 內容區塊 ─────────────────────────

/// 典籍所本：說明文字＋三枚收錄統計印章。
class _SourceInfoBody extends StatelessWidget {
  const _SourceInfoBody();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '本App收錄之六十四卦卦辭、爻辭內容，整理自《周易》傳統典籍，'
          '卦辭白話解釋為輔助參考之通俗說明，非學術考據版本。',
          style: AppTextTheme.uiLabelStyle.copyWith(
            color: AppColors.textPrimary,
            height: 1.8,
          ),
        ),
        const SizedBox(height: 18),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _Seal(value: '六十四', unit: '卦'),
            _Seal(value: '三百八十四', unit: '爻'),
            _Seal(value: '六十四', unit: '境'),
          ],
        ),
      ],
    );
  }
}

/// 印章：雙線方框、金色篆刻感的數字，下方一個大字。
class _Seal extends StatelessWidget {
  const _Seal({required this.value, required this.unit});

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    const gold = AppColors.resultGold;
    return Container(
      width: 76,
      height: 76,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(color: gold, width: 1.4),
        borderRadius: BorderRadius.circular(6),
        boxShadow: AppGlow.shadow(gold, intensity: 0.4),
        color: AppColors.backgroundDark,
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: gold.withValues(alpha: 0.5), width: 0.8),
          borderRadius: BorderRadius.circular(3),
          color: gold.withValues(alpha: 0.08),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  value,
                  style: AppTextTheme.guaCiStyle.copyWith(
                    fontSize: 12,
                    color: gold.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ),
            Text(
              unit,
              style: AppTextTheme.guaTitleStyle.copyWith(
                fontSize: 26,
                height: 1.2,
                color: gold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 問卜之道：四個步驟，每步以一個卦符為記，步驟之間以細線串連。
class _UsageSteps extends StatelessWidget {
  const _UsageSteps();

  static const List<(String, String, String)> _steps = [
    ('☷', '靜心', '寫下所問之事，心中默念，誠則靈。'),
    ('☳', '轉盤', '輕觸中央，六層轉盤由內而外逐爻定下。'),
    ('☲', '觀象', '依卦境、卦辭與動爻，體會當下的處境與走向。'),
    ('☰', '回評', '事過之後回到歷史紀錄，評一評應驗幾分。'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 32,
                  child: Column(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primaryGlow.withValues(alpha: 0.7),
                          ),
                          color: AppColors.primaryGlow.withValues(alpha: 0.08),
                        ),
                        child: Text(
                          _steps[i].$1,
                          style: const TextStyle(
                            fontFamily: 'NotoSansSymbols2',
                            fontSize: 16,
                            height: 1,
                            color: AppColors.primaryGlow,
                          ),
                        ),
                      ),
                      if (i < _steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 1,
                            color: AppColors.primaryGlow.withValues(alpha: 0.3),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 4,
                      bottom: i < _steps.length - 1 ? 16 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _steps[i].$2,
                          style: AppTextTheme.uiLabelStyle.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                            color: AppColors.resultGold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _steps[i].$3,
                          style: AppTextTheme.uiLabelStyle.copyWith(
                            color: AppColors.textPrimary,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 免責聲明卷軸：上下兩根軸桿，中間是展開的卷面。用柔和的琥珀色跟
/// 其他區塊區隔，但不像刪除那樣用刺眼的紅色。
class _DisclaimerScroll extends StatelessWidget {
  const _DisclaimerScroll();

  static const Color _accent = Colors.amber;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _ScrollRod(),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _accent.withValues(alpha: 0.12),
                _accent.withValues(alpha: 0.05),
                _accent.withValues(alpha: 0.12),
              ],
            ),
            border: Border.symmetric(
              vertical: BorderSide(
                color: _accent.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
          ),
          child: Column(
            children: [
              Text(
                '免　責　聲　明',
                style: AppTextTheme.uiLabelStyle.copyWith(
                  color: _accent,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '本App提供之占卜結果僅供參考與自我省思之用，不構成醫療、'
                '法律、財務或其他專業決策之建議。人生重大決定請諮詢相關'
                '領域專業人士，理性判斷、審慎行事。',
                style: AppTextTheme.uiLabelStyle.copyWith(
                  color: AppColors.textPrimary,
                  height: 1.8,
                ),
              ),
            ],
          ),
        ),
        const _ScrollRod(),
      ],
    );
  }
}

/// 卷軸的軸桿：一根橫桿，兩端各有一顆圓形軸頭。
class _ScrollRod extends StatelessWidget {
  const _ScrollRod();

  @override
  Widget build(BuildContext context) {
    const accent = _DisclaimerScroll._accent;
    Widget knob() => Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withValues(alpha: 0.8),
            boxShadow: AppGlow.shadow(accent, intensity: 0.5),
          ),
        );
    return Row(
      children: [
        knob(),
        Expanded(
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accent.withValues(alpha: 0.9),
                  accent.withValues(alpha: 0.45),
                ],
              ),
            ),
          ),
        ),
        knob(),
      ],
    );
  }
}

/// 頁尾：小朵祥雲與 App 的意涵。
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 90,
          height: 26,
          child: CustomPaint(
            painter: _FooterCloudPainter(
              AppColors.textSecondary.withValues(alpha: 0.5),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '道標・指引未知之路',
          style: AppTextTheme.guaCiStyle.copyWith(
            fontSize: 13,
            letterSpacing: 3,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _FooterCloudPainter extends CustomPainter {
  const _FooterCloudPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.translate(size.width / 2 - 20, size.height - 2);
    drawCloudCluster(canvas, paint, 0.7);
  }

  @override
  bool shouldRepaint(covariant _FooterCloudPainter oldDelegate) =>
      oldDelegate.color != color;
}
