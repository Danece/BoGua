import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_theme.dart';
import '../../../data/models/gua_ci.dart';
import '../../../data/models/gua_detail.dart';
import '../../../domain/logic/gua_calculator.dart';
import '../../../domain/logic/yao_explainer.dart';
import '../../shared_widgets/hexagram_glyph.dart';
import '../../shared_widgets/xian_ornaments.dart';

/// 顯示一次占卜的完整結果，分成兩個層級：
///
/// 1. 結論卡（[_SummaryCard]）：本卦→之卦的卦象、占法，以及這次占問
///    真正的答案——判斷依據、吉凶判語、白話解說與行動建議。
/// 2. 詳解卡（[_GuaDetailCard]）：本卦、之卦各一張，預設收合，展開後
///    才看卦辭、象傳、卦義、分項指引與六爻爻辭。
///
/// 掛載時會有一個從下方 20px 滑入並淡入（約 400ms）的進場動畫。
class DivinationResultView extends StatefulWidget {
  const DivinationResultView({
    super.key,
    required this.result,
    required this.guaCi,
    required this.guaYaoData,
    required this.calculator,
    this.guaDetail = const {},
    this.guaScene = const {},
    this.question,
    this.yaoExplanation,
  });

  final DivinationResult result;
  final Map<String, GuaCi> guaCi;

  /// 卦代碼 → 意境描繪；查不到就不顯示意境區塊。
  final Map<String, String> guaScene;

  /// 這次占卜的所問之事；沒填時為 null。
  final String? question;

  /// 卦的延伸解說；查不到的卦就只顯示卦辭與白話解釋。
  final Map<String, GuaDetail> guaDetail;
  final Map<String, List<String>> guaYaoData;
  final GuaCalculator calculator;

  /// 判斷依據對應單一爻位時（一/二/四/五爻變）才會有值；
  /// 三爻變、六爻變、無動爻時沒有單一爻位可解釋，維持 null。
  final YaoExplanation? yaoExplanation;

  @override
  State<DivinationResultView> createState() => _DivinationResultViewState();
}

class _DivinationResultViewState extends State<DivinationResultView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 20 / 400),
    end: Offset.zero,
  ).animate(_fade);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final zhiKey = result.zhiGuaKey;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SummaryCard(
              result: result,
              question: widget.question,
              guaDetail: widget.guaDetail,
              guaScene: widget.guaScene,
              yaoExplanation: widget.yaoExplanation,
            ),
            const SizedBox(height: 12),
            _GuaDetailCard(
              role: '本卦',
              guaName: result.benGuaName ?? result.benGuaKey,
              trigramSymbols: widget.calculator.trigramSymbolsForKey(
                result.benGuaKey,
              ),
              guaCi: widget.guaCi[result.benGuaKey],
              detail: widget.guaDetail[result.benGuaKey],
              yaoTexts: widget.guaYaoData[result.benGuaKey],
              highlightedYaoIndexes: result.dongYaoIndexes.toSet(),
              highlightHint: '金色為動爻',
            ),
            if (zhiKey != null) ...[
              const SizedBox(height: 12),
              _GuaDetailCard(
                role: '之卦',
                guaName: result.zhiGuaName ?? zhiKey,
                trigramSymbols: widget.calculator.trigramSymbolsForKey(zhiKey),
                guaCi: widget.guaCi[zhiKey],
                detail: widget.guaDetail[zhiKey],
                yaoTexts: widget.guaYaoData[zhiKey],
                // 之卦：未變的爻才標示為醒目色（原網頁邏輯）。
                highlightedYaoIndexes: {
                  for (var i = 0; i < 6; i++)
                    if (!result.dongYaoIndexes.contains(i)) i,
                },
                highlightHint: '金色為未變之爻',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── 結論卡 ─────────────────────────

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.result,
    required this.question,
    required this.guaDetail,
    required this.guaScene,
    required this.yaoExplanation,
  });

  final DivinationResult result;
  final String? question;
  final Map<String, GuaDetail> guaDetail;
  final Map<String, String> guaScene;
  final YaoExplanation? yaoExplanation;

  @override
  Widget build(BuildContext context) {
    final moving = result.dongYaoIndexes.toSet();
    final zhiName = result.zhiGuaName;
    final benScene = guaScene[result.benGuaKey];
    final zhiScene = result.zhiGuaKey == null
        ? null
        : guaScene[result.zhiGuaKey!];

    return JadeCard(
      title: '占得之卦',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (question != null) ...[
            _QuestionHeader(question: question!),
            const SizedBox(height: 16),
          ],
          // ── 卦象：本卦 → 之卦 ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _HexagramTile(
                  role: '本卦',
                  displayName: result.benGuaName ?? result.benGuaKey,
                  yaos: result.yaosRaw,
                  movingIndexes: moving,
                ),
              ),
              if (zhiName != null) ...[
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
                Expanded(
                  child: _HexagramTile(
                    role: '之卦',
                    displayName: zhiName,
                    yaos: flipMovingYaos(result.yaosRaw, moving),
                    movingIndexes: moving,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                _Tag(text: result.interpretation),
                _Tag(
                  text: moving.isEmpty
                      ? '無動爻'
                      : '動爻：${result.dongYaoIndexes.map((i) => kYaoNames[i]).join('、')}',
                  color: moving.isEmpty
                      ? AppColors.textSecondary
                      : AppColors.resultGold,
                ),
              ],
            ),
          ),
          if (benScene != null) ...[
            const SizedBox(height: 16),
            _SceneBlock(
              scene: benScene,
              followUp: zhiScene,
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: CloudDivider(opacity: 0.45),
          ),
          // ── 結論 ──
          if (yaoExplanation != null)
            _YaoVerdict(result: result, explanation: yaoExplanation!)
          else
            _GuaVerdict(result: result, guaDetail: guaDetail),
        ],
      ),
    );
  }
}

class _QuestionHeader extends StatelessWidget {
  const _QuestionHeader({required this.question});

  final String question;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Caption('所問之事'),
        const SizedBox(height: 4),
        Text(
          '「$question」',
          textAlign: TextAlign.center,
          style: AppTextTheme.guaTitleStyle.copyWith(
            fontSize: 19,
            letterSpacing: 1,
            height: 1.5,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// 意境描繪：像一幅裱框的題畫——四角金色框角、中央「◆ 卦境 ◆」題字、
/// 置中的楷體文字；有之卦時以「▾ 走向」轉折，接著描寫事態變化後的景象。
class _SceneBlock extends StatelessWidget {
  const _SceneBlock({required this.scene, this.followUp});

  final String scene;
  final String? followUp;

  @override
  Widget build(BuildContext context) {
    final sceneStyle = AppTextTheme.guaCiStyle.copyWith(
      fontSize: 16,
      height: 1.9,
      letterSpacing: 1,
      color: AppColors.textPrimary.withValues(alpha: 0.92),
    );

    return CustomPaint(
      painter: _CornerFramePainter(
        color: AppColors.resultGold.withValues(alpha: 0.75),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.6),
            radius: 1.2,
            colors: [
              AppColors.resultGold.withValues(alpha: 0.09),
              AppColors.resultGold.withValues(alpha: 0.0),
            ],
          ),
        ),
        child: Column(
          children: [
            const OrnateTitle('卦境'),
            const SizedBox(height: 8),
            Text(scene, style: sceneStyle, textAlign: TextAlign.center),
            if (followUp != null) ...[
              const SizedBox(height: 12),
              Icon(
                Icons.keyboard_double_arrow_down_rounded,
                size: 18,
                color: AppColors.resultGold.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 4),
              const OrnateTitle('走向'),
              const SizedBox(height: 8),
              Text(
                followUp!,
                style: sceneStyle.copyWith(
                  color: AppColors.textPrimary.withValues(alpha: 0.75),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 意境區的框角：四角各一個雲捲，從雲捲沿兩邊各伸出一小段細線，像
/// 題畫裱框的角花。
class _CornerFramePainter extends CustomPainter {
  const _CornerFramePainter({required this.color});

  final Color color;

  static const double _arm = 22;
  static const double _curl = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    const c = _curl;
    // 每個角：雲捲中心、兩條細線的方向（沿水平邊、沿垂直邊）、起捲角度。
    final corners = [
      (const Offset(c, c), 1.0, 1.0, math.pi * 1.25),
      (Offset(w - c, c), -1.0, 1.0, math.pi * 1.75),
      (Offset(w - c, h - c), -1.0, -1.0, math.pi * 0.25),
      (Offset(c, h - c), 1.0, -1.0, math.pi * 0.75),
    ];
    for (final (center, dx, dy, angle) in corners) {
      drawCloudCurl(canvas, paint, center, c, turns: 1.3, startAngle: angle);
      final edgeY = center.dy - dy * c;
      final edgeX = center.dx - dx * c;
      canvas
        ..drawLine(
          Offset(center.dx + dx * c, edgeY),
          Offset(center.dx + dx * _arm, edgeY),
          paint,
        )
        ..drawLine(
          Offset(edgeX, center.dy + dy * c),
          Offset(edgeX, center.dy + dy * _arm),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _CornerFramePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _HexagramTile extends StatelessWidget {
  const _HexagramTile({
    required this.role,
    required this.displayName,
    required this.yaos,
    required this.movingIndexes,
  });

  final String role;
  final String displayName;
  final List<String> yaos;
  final Set<int> movingIndexes;

  @override
  Widget build(BuildContext context) {
    final (name, subtitle) = splitGuaName(displayName);
    return Column(
      children: [
        Text(
          role,
          style: AppTextTheme.uiLabelStyle.copyWith(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        HexagramSeal(
          size: 72,
          child: HexagramGlyph(
            yaos: yaos,
            movingIndexes: movingIndexes,
            width: 44,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          name,
          textAlign: TextAlign.center,
          style: AppTextTheme.guaTitleStyle.copyWith(
            fontSize: 22,
            letterSpacing: 2,
            color: AppColors.primaryGlow,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle,
            style: AppTextTheme.uiLabelStyle.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
      ],
    );
  }
}

/// 有單一判斷爻（一／二／四／五爻變）時的結論：爻辭原文 → 吉凶判語 →
/// 白話解說 → 爻位時機 → 行動建議。
class _YaoVerdict extends StatelessWidget {
  const _YaoVerdict({required this.result, required this.explanation});

  final DivinationResult result;
  final YaoExplanation explanation;

  @override
  Widget build(BuildContext context) {
    final count = result.dongYaoIndexes.length;
    final source = count >= 4 ? '之卦' : '本卦';
    final (verdict, phrase) = _splitLabel(explanation.judgementLabel);
    final tone = _toneOf(verdict);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Caption('判斷依據 · $source${result.judgementYaoText ?? ''}'),
        const SizedBox(height: 6),
        Text(
          result.judgementExplain,
          style: AppTextTheme.guaCiStyle.copyWith(color: AppColors.resultGold),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: tone.withValues(alpha: 0.6)),
              ),
              child: Text(
                verdict,
                style: AppTextTheme.uiLabelStyle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: tone,
                ),
              ),
            ),
            if (phrase != null)
              Text(
                phrase,
                style: AppTextTheme.guaTitleStyle.copyWith(
                  fontSize: 20,
                  letterSpacing: 2,
                  color: AppColors.textPrimary,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          explanation.judgementText,
          style: AppTextTheme.uiLabelStyle.copyWith(
            fontSize: 15,
            height: 1.7,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '時機：${explanation.stage}｜${explanation.position}｜${explanation.meaning}',
          style: AppTextTheme.uiLabelStyle.copyWith(
            fontSize: 12,
            height: 1.6,
            color: AppColors.textSecondary,
          ),
        ),
        if (explanation.actionItems.isNotEmpty) ...[
          const SizedBox(height: 16),
          const _Caption('行動建議'),
          const SizedBox(height: 8),
          for (final item in explanation.actionItems) _ActionItem(text: item),
        ],
      ],
    );
  }
}

/// 沒有單一判斷爻（無動爻、三爻變、六爻變）時，以卦辭為判斷依據，
/// 再附上所依據之卦的卦義與關鍵詞。
class _GuaVerdict extends StatelessWidget {
  const _GuaVerdict({required this.result, required this.guaDetail});

  final DivinationResult result;
  final Map<String, GuaDetail> guaDetail;

  @override
  Widget build(BuildContext context) {
    // 六爻變以之卦卦辭占，其餘（無動爻、三爻變）以本卦為主。
    final mainKey = result.dongYaoIndexes.length == 6
        ? (result.zhiGuaKey ?? result.benGuaKey)
        : result.benGuaKey;
    final detail = guaDetail[mainKey];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Caption('判斷依據 · 卦辭'),
        const SizedBox(height: 6),
        Text(
          result.judgementExplain,
          style: AppTextTheme.guaCiStyle.copyWith(color: AppColors.resultGold),
        ),
        if (detail != null) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final k in detail.keywords) _Tag(text: k)],
          ),
          const SizedBox(height: 10),
          Text(
            detail.meaning,
            style: AppTextTheme.uiLabelStyle.copyWith(
              fontSize: 15,
              height: 1.7,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '各面向的建議請展開下方卦象詳解中的「分項指引」。',
            style: AppTextTheme.uiLabelStyle.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// 把「有悔｜亢龍盛極」拆成（判語, 重點）；沒有「｜」時重點為 null。
(String, String?) _splitLabel(String label) {
  final index = label.indexOf('｜');
  if (index == -1) return (label, null);
  return (label.substring(0, index), label.substring(index + 1));
}

/// 依判語決定強調色：凶為紅、吉為金、厲吝悔為琥珀，其餘為主色。
Color _toneOf(String verdict) {
  if (verdict.contains('凶')) return AppColors.danger;
  if (verdict.contains('吉') ||
      verdict.contains('亨') ||
      verdict.contains('無不利')) {
    return AppColors.resultGold;
  }
  if (verdict.contains('厲') ||
      verdict.contains('吝') ||
      verdict.contains('悔')) {
    return Colors.amber;
  }
  return AppColors.primaryGlow;
}

// ───────────────────────── 詳解卡 ─────────────────────────

class _GuaDetailCard extends StatefulWidget {
  const _GuaDetailCard({
    required this.role,
    required this.guaName,
    required this.trigramSymbols,
    required this.guaCi,
    required this.detail,
    required this.yaoTexts,
    required this.highlightedYaoIndexes,
    required this.highlightHint,
  });

  final String role;
  final String guaName;
  final List<String> trigramSymbols;
  final GuaCi? guaCi;
  final GuaDetail? detail;
  final List<String>? yaoTexts;
  final Set<int> highlightedYaoIndexes;
  final String highlightHint;

  @override
  State<_GuaDetailCard> createState() => _GuaDetailCardState();
}

class _GuaDetailCardState extends State<_GuaDetailCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final (name, _) = splitGuaName(widget.guaName);
    final detail = widget.detail;
    final subtitle = [
      if (detail != null) '第 ${detail.order} 卦',
      '上卦 ${widget.trigramSymbols[0]}　下卦 ${widget.trigramSymbols[1]}',
    ].join('　');

    return JadeFrame(
      emphasis: 0.45,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 外層卡片有半透明底色，點擊水波紋必須畫在自己的 Material 上。
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(JadeFrame.radius),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                // 左右留出玉牌四角雲頭的位置。
                padding: const EdgeInsets.fromLTRB(26, 16, 22, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.role}詳解　$name',
                            style: AppTextTheme.uiLabelStyle.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryGlow,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: AppTextTheme.uiLabelStyle.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(
                        Icons.expand_more,
                        color: AppColors.primaryGlow,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                    child: _GuaDetailBody(
                      guaCi: widget.guaCi,
                      detail: detail,
                      yaoTexts: widget.yaoTexts,
                      highlightedYaoIndexes: widget.highlightedYaoIndexes,
                      highlightHint: widget.highlightHint,
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _GuaDetailBody extends StatelessWidget {
  const _GuaDetailBody({
    required this.guaCi,
    required this.detail,
    required this.yaoTexts,
    required this.highlightedYaoIndexes,
    required this.highlightHint,
  });

  final GuaCi? guaCi;
  final GuaDetail? detail;
  final List<String>? yaoTexts;
  final Set<int> highlightedYaoIndexes;
  final String highlightHint;

  @override
  Widget build(BuildContext context) {
    final bodyStyle = AppTextTheme.uiLabelStyle.copyWith(
      height: 1.7,
      color: AppColors.textPrimary,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (detail != null && detail!.keywords.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final k in detail!.keywords) _Tag(text: k)],
          ),
          const SizedBox(height: 16),
        ],
        if (guaCi != null)
          _DetailBlock(
            title: '卦辭',
            children: [
              Text(
                guaCi!.ci,
                style: AppTextTheme.guaCiStyle.copyWith(
                  color: AppColors.resultGold,
                ),
              ),
              const SizedBox(height: 4),
              Text(guaCi!.explain, style: bodyStyle),
            ],
          ),
        if (detail != null) ...[
          _DetailBlock(
            title: '象曰',
            children: [
              Text(
                detail!.xiang,
                style: AppTextTheme.guaCiStyle.copyWith(
                  fontSize: 18,
                  color: AppColors.resultGold,
                ),
              ),
            ],
          ),
          _DetailBlock(
            title: '卦象',
            children: [Text(detail!.image, style: bodyStyle)],
          ),
          _DetailBlock(
            title: '卦義',
            children: [Text(detail!.meaning, style: bodyStyle)],
          ),
          _DetailBlock(
            title: '分項指引',
            children: [
              for (final (label, text) in detail!.fortune.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text(
                          label,
                          style: AppTextTheme.uiLabelStyle.copyWith(
                            height: 1.7,
                            color: AppColors.resultGold,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(child: Text(text, style: bodyStyle)),
                    ],
                  ),
                ),
            ],
          ),
        ],
        if (yaoTexts != null)
          _DetailBlock(
            title: '六爻爻辭',
            trailing: highlightHint,
            children: [
              for (var i = 0; i < yaoTexts!.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text(
                          kYaoNames[i],
                          style: AppTextTheme.uiLabelStyle.copyWith(
                            height: 1.7,
                            color: highlightedYaoIndexes.contains(i)
                                ? AppColors.resultGold
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          yaoTexts![i],
                          style: AppTextTheme.uiLabelStyle.copyWith(
                            height: 1.7,
                            color: highlightedYaoIndexes.contains(i)
                                ? AppColors.resultGold
                                : AppColors.textSecondary,
                            fontWeight: highlightedYaoIndexes.contains(i)
                                ? FontWeight.bold
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock({
    required this.title,
    required this.children,
    this.trailing,
  });

  final String title;
  final List<Widget> children;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CloudCurlMark(size: 14, color: AppColors.primaryGlow),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTextTheme.uiLabelStyle.copyWith(
                  color: AppColors.primaryGlow,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (trailing != null) ...[
                const Spacer(),
                Text(
                  trailing!,
                  style: AppTextTheme.uiLabelStyle.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

// ───────────────────────── 共用小元件 ─────────────────────────

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextTheme.uiLabelStyle.copyWith(
        fontSize: 12,
        letterSpacing: 1,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, this.color = AppColors.primaryGlow});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: AppTextTheme.uiLabelStyle.copyWith(fontSize: 12, color: color),
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final isFeasible = text.startsWith('【可行】');
    final isInfeasible = text.startsWith('【不宜】');
    final label = text
        .replaceFirst('【可行】', '')
        .replaceFirst('【不宜】', '')
        .trim();

    final icon = isFeasible
        ? Icons.check_circle
        : (isInfeasible ? Icons.cancel : Icons.circle);
    final color = isFeasible
        ? AppColors.primaryGlow
        : (isInfeasible ? AppColors.danger : AppColors.textSecondary);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: AppTextTheme.uiLabelStyle.copyWith(
                height: 1.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
