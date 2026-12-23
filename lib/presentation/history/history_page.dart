import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_theme.dart';
import '../../data/models/divination_record.dart';
import '../../data/repositories/divination_history_repository.dart';
import '../../domain/logic/gua_calculator.dart';
import '../shared_widgets/accuracy_stars.dart';
import '../shared_widgets/confirm_dialog.dart';
import '../shared_widgets/hexagram_glyph.dart';

/// 歷史紀錄列表頁。
class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDestructiveConfirmDialog(
      context,
      title: '清空全部紀錄',
      message: '確定要刪除所有占卜歷史紀錄嗎？此動作無法復原。',
      confirmLabel: '清空',
    );
    if (confirmed) {
      try {
        await ref.read(divinationHistoryProvider.notifier).clear();
      } catch (error) {
        debugPrint('清空占卜歷史紀錄失敗：$error');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(divinationHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('歷史紀錄'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.delete_sweep_outlined,
              color: AppColors.danger,
            ),
            tooltip: '清空全部',
            onPressed: () => _confirmClearAll(context, ref),
          ),
        ],
      ),
      body: historyAsync.when(
        data: (records) {
          if (records.isEmpty) {
            return const _EmptyHistoryView();
          }
          return _HistoryList(records: records);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Text('讀取歷史紀錄失敗：$error', style: AppTextTheme.uiLabelStyle),
        ),
      ),
    );
  }
}

class _HistoryList extends ConsumerStatefulWidget {
  const _HistoryList({required this.records});

  final List<DivinationRecord> records;

  @override
  ConsumerState<_HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends ConsumerState<_HistoryList> {
  // 滑掉的項目先在本地標記隱藏（樂觀更新），避免 Dismissible 在
  // Repository 的非同步刪除真正完成、Provider 重新整理清單之前，
  // 因為項目還留在畫面上而觸發「已滑掉的 Dismissible 仍在畫面中」的錯誤。
  final Set<String> _pendingRemoval = {};

  Future<bool> _confirmDelete(BuildContext context) {
    return showDestructiveConfirmDialog(
      context,
      title: '刪除這筆紀錄',
      message: '確定要刪除這筆占卜紀錄嗎？此動作無法復原。',
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.records
        .where((record) => !_pendingRemoval.contains(record.id))
        .toList();

    if (visible.isEmpty) {
      return const _EmptyHistoryView();
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: visible.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final record = visible[index];
        return Dismissible(
          key: ValueKey(record.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _confirmDelete(context),
          onDismissed: (_) {
            setState(() => _pendingRemoval.add(record.id));
            unawaited(
              ref
                  .read(divinationHistoryProvider.notifier)
                  .remove(record.id)
                  .catchError((Object error) {
                    debugPrint('刪除占卜歷史紀錄失敗：$error');
                  }),
            );
          },
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.5),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.delete_outline, color: AppColors.danger),
                SizedBox(width: 6),
                Text('刪除', style: TextStyle(color: AppColors.danger)),
              ],
            ),
          ),
          child: _HistoryCard(record: record),
        );
      },
    );
  }
}

/// 歷史紀錄卡片：完整圓角細框＋由左上往右下淡出的青綠漸層，左側是
/// 本卦的六爻圖示（動爻以金色標示），中間是卦名、時間與動爻／變卦
/// 標籤，右側箭頭提示可點擊進入詳情。
class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.record});

  final DivinationRecord record;

  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  Widget build(BuildContext context) {
    final (guaName, guaSubtitle) = splitGuaName(record.benGuaName);
    final zhiName = record.zhiGuaName == null
        ? null
        : splitGuaName(record.zhiGuaName!).$1;
    final movingSummary = record.dongYaoIndexes.isEmpty
        ? '無動爻'
        : '動爻：${record.dongYaoIndexes.map((i) => kYaoNames[i]).join('、')}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: _radius,
        onTap: () => context.push('/history/${record.id}'),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: _radius,
            border: Border.all(
              color: AppColors.primaryGlow.withValues(alpha: 0.35),
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryGlow.withValues(alpha: 0.12),
                AppColors.backgroundDarker.withValues(alpha: 0.6),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.backgroundDarker,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primaryGlow.withValues(alpha: 0.25),
                    ),
                  ),
                  child: HexagramGlyph(
                    yaos: record.yaosRaw,
                    movingIndexes: record.dongYaoIndexes.toSet(),
                    width: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: Text(
                              guaName,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextTheme.guaTitleStyle.copyWith(
                                fontSize: 20,
                                letterSpacing: 2,
                                color: AppColors.primaryGlow,
                              ),
                            ),
                          ),
                          if (guaSubtitle != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              guaSubtitle,
                              style: AppTextTheme.uiLabelStyle.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (record.question != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          '問：${record.question}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextTheme.uiLabelStyle.copyWith(
                            height: 1.4,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule,
                            size: 13,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat(
                              'yyyy/MM/dd HH:mm',
                            ).format(record.createdAt),
                            style: AppTextTheme.uiLabelStyle.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _InfoTag(
                            text: movingSummary,
                            color: record.dongYaoIndexes.isEmpty
                                ? AppColors.textSecondary
                                : AppColors.resultGold,
                          ),
                          if (zhiName != null)
                            _InfoTag(
                              text: '變卦：$zhiName',
                              color: AppColors.primaryGlow,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      record.accuracy == null
                          ? Text(
                              '待回評',
                              style: AppTextTheme.uiLabelStyle.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            )
                          : AccuracyStars(value: record.accuracy, size: 16),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: AppTextTheme.uiLabelStyle.copyWith(fontSize: 12, color: color),
      ),
    );
  }
}

class _EmptyHistoryView extends StatelessWidget {
  const _EmptyHistoryView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: 64,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            '還沒有占卜紀錄，去問問看吧',
            style: AppTextTheme.uiLabelStyle.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

