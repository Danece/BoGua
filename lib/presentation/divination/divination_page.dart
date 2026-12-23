import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_theme.dart';
import '../../data/datasources/gua_data_source.dart';
import '../../data/models/divination_record.dart';
import '../../data/repositories/divination_history_repository.dart';
import '../../domain/logic/gua_calculator.dart';
import '../../domain/logic/yao_explainer.dart';
import 'widgets/divination_result_view.dart';
import 'widgets/hexagram_wheel.dart';

/// 占卜主畫面（底部導覽預設頁）。
class DivinationPage extends ConsumerWidget {
  const DivinationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataSourceAsync = ref.watch(guaDataSourceProvider);

    return Scaffold(
      body: SafeArea(
        child: dataSourceAsync.when(
          data: (dataSource) => _DivinationBody(dataSource: dataSource),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Text('資料載入失敗：$error', style: AppTextTheme.uiLabelStyle),
          ),
        ),
      ),
    );
  }
}

class _DivinationBody extends ConsumerStatefulWidget {
  const _DivinationBody({required this.dataSource});

  final GuaDataSource dataSource;

  @override
  ConsumerState<_DivinationBody> createState() => _DivinationBodyState();
}

class _DivinationBodyState extends ConsumerState<_DivinationBody> {
  static const _uuid = Uuid();

  late final GuaCalculator _calculator = GuaCalculator(
    wheelSegments: widget.dataSource.wheelSegments,
    segmentsMap: widget.dataSource.segmentsMap,
    guaMap: widget.dataSource.guaMap,
    guaCi: widget.dataSource.guaCi,
    guaYaoData: widget.dataSource.guaYaoData,
  );

  late final YaoExplainer _yaoExplainer = YaoExplainer(
    yaoExplainGeneral: widget.dataSource.yaoExplainGeneral,
    yaoDetail: widget.dataSource.yaoDetail,
  );

  DivinationResult? _result;

  /// 結果區塊的位置錨點，結果出現後自動捲過去，不用使用者自己往下滑。
  final GlobalKey _resultKey = GlobalKey();

  /// 所問之事。占卜當下的內容會跟結果一起存進歷史紀錄。
  final TextEditingController _questionController = TextEditingController();

  /// 這次結果對應的問題（結果出現當下的快照，之後再改輸入框不影響）。
  String? _resultQuestion;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  void _handleResult(DivinationResult result) {
    final question = _questionController.text.trim();
    setState(() {
      _result = result;
      _resultQuestion = question.isEmpty ? null : question;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final resultContext = _resultKey.currentContext;
      if (resultContext == null || !resultContext.mounted) return;
      Scrollable.ensureVisible(
        resultContext,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      );
    });

    final record = DivinationRecord(
      id: _uuid.v4(),
      createdAt: DateTime.now(),
      benGuaKey: result.benGuaKey,
      benGuaName: result.benGuaName ?? result.benGuaKey,
      zhiGuaKey: result.zhiGuaKey,
      zhiGuaName: result.zhiGuaName,
      dongYaoIndexes: result.dongYaoIndexes,
      yaosRaw: result.yaosRaw,
      interpretation: result.interpretation,
      judgementText: result.judgementExplain,
      explanation: widget.dataSource.guaCi[result.benGuaKey]?.explain ?? '',
      question: _resultQuestion,
    );

    // 寫入歷史紀錄是次要的附帶效果，失敗（例如 sqflite 在 Web 平台
    // 沒有原生實作）不應該影響或中斷占卜結果本身的顯示。
    unawaited(
      ref
          .read(divinationHistoryProvider.notifier)
          .add(record)
          .catchError((Object error) {
            debugPrint('寫入占卜歷史紀錄失敗：$error');
          }),
    );
  }

  /// 重置轉盤時一併清空問題，讓下一次占問從空白開始。
  void _handleReset() {
    _questionController.clear();
    setState(() {
      _result = null;
      _resultQuestion = null;
    });
  }

  /// 只有一/二/四/五爻變時才有單一判斷爻位，才能交給 [YaoExplainer] 解釋；
  /// 三爻變、六爻變、無動爻沒有單一爻位可解釋。
  YaoExplanation? _yaoExplanationFor(DivinationResult result) {
    final yaoName = result.judgementYaoText;
    if (yaoName == null) return null;

    final yaoIndex = kYaoNames.indexOf(yaoName);
    if (yaoIndex == -1) return null;

    return _yaoExplainer.explain(
      yaoIndex: yaoIndex,
      yaoText: result.judgementExplain,
      guaKey: judgementGuaKeyFor(
        dongYaoIndexes: result.dongYaoIndexes,
        benGuaKey: result.benGuaKey,
        zhiGuaKey: result.zhiGuaKey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: [
          const _TitleSection(),
          const SizedBox(height: 16),
          const _InstructionPanel(),
          const SizedBox(height: 16),
          _QuestionField(
            controller: _questionController,
            // 結果出來後鎖定問題，避免使用者誤以為改字會改變結果；
            // 按中央「重置」後才會清空並重新開放輸入。
            enabled: result == null,
          ),
          const SizedBox(height: 40),
          Center(
            child: ConstrainedBox(
              // 限制最大寬度，避免在平板／桌面等寬螢幕下 AspectRatio(1)
              // 撐滿整個寬度，把版面拉得極高、要捲很久才看得到轉盤。
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: HexagramWheel(
                    calculator: _calculator,
                    onResult: _handleResult,
                    onReset: _handleReset,
                  ),
                ),
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 24),
            DivinationResultView(
              key: _resultKey,
              result: result,
              question: _resultQuestion,
              guaScene: widget.dataSource.guaScene,
              guaCi: widget.dataSource.guaCi,
              guaDetail: widget.dataSource.guaDetail,
              guaYaoData: widget.dataSource.guaYaoData,
              calculator: _calculator,
              yaoExplanation: _yaoExplanationFor(result),
            ),
          ],
        ],
      ),
    );
  }
}

class _TitleSection extends StatelessWidget {
  const _TitleSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '道標',
          style: AppTextTheme.guaTitleStyle.copyWith(
            color: AppColors.primaryGlow,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '心誠則靈',
          style: AppTextTheme.uiLabelStyle.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// 所問之事的輸入框（選填）。
class _QuestionField extends StatelessWidget {
  const _QuestionField({required this.controller, required this.enabled});

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      maxLength: 60,
      maxLines: null,
      textInputAction: TextInputAction.done,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      style: AppTextTheme.uiLabelStyle.copyWith(
        fontSize: 15,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        labelText: '所問之事（選填）',
        hintText: '例如：這次轉職是否順利？',
        prefixIcon: const Icon(Icons.edit_note, color: AppColors.primaryGlow),
        counterStyle: const TextStyle(color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.primaryGlow.withValues(alpha: 0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.primaryGlow.withValues(alpha: 0.35),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryGlow),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.primaryGlow.withValues(alpha: 0.15),
          ),
        ),
      ),
    );
  }
}

class _InstructionPanel extends StatelessWidget {
  const _InstructionPanel();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text('使用說明', style: AppTextTheme.uiLabelStyle),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            '誠心默念所求之事，點擊中央『問』字開始占卜，靜待六爻顯現',
            style: AppTextTheme.guaCiStyle,
          ),
        ],
      ),
    );
  }
}
