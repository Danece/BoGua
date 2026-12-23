import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// 準確度 1～5 各自的文字說明。
const List<String> kAccuracyLabels = ['完全不準', '不太準', '部分應驗', '大致準確', '非常準確'];

/// 回評準確度的星等。[onChanged] 不為 null 時可點擊評分；點目前選中的
/// 那顆星會清除評分（回傳 null）。
class AccuracyStars extends StatelessWidget {
  const AccuracyStars({
    super.key,
    required this.value,
    this.onChanged,
    this.size = 28,
  });

  /// 目前評分（1～5），null 表示尚未回評。
  final int? value;
  final ValueChanged<int?>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final current = value ?? 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          _Star(
            filled: star <= current,
            size: size,
            semanticLabel: '$star 星：${kAccuracyLabels[star - 1]}',
            onTap: onChanged == null
                ? null
                : () => onChanged!(star == current ? null : star),
          ),
      ],
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({
    required this.filled,
    required this.size,
    required this.semanticLabel,
    this.onTap,
  });

  final bool filled;
  final double size;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      filled ? Icons.star_rounded : Icons.star_outline_rounded,
      size: size,
      color: filled
          ? AppColors.resultGold
          : AppColors.textSecondary.withValues(alpha: 0.6),
      semanticLabel: semanticLabel,
    );
    if (onTap == null) return icon;
    return InkResponse(
      onTap: onTap,
      radius: size * 0.8,
      child: Padding(padding: const EdgeInsets.all(2), child: icon),
    );
  }
}
