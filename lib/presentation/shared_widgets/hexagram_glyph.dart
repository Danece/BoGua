import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// 用線條畫出一個六爻卦象：陽爻為一條實線、陰爻為中間斷開的兩段。
///
/// [yaos] 依序為上爻到初爻（與 DivinationResult.yaosRaw 同序），每項是
/// "⚊"（陽）或 "⚋"（陰），可帶 "*" 動爻標記（會被忽略，動爻改由
/// [movingIndexes] 指定）。動爻以 [movingColor] 標示。
///
/// 自己畫線而不是顯示 Unicode 卦符（䷀ 等），是因為卦符在部分裝置的
/// 字型裡沒有字形，會變成方框。
class HexagramGlyph extends StatelessWidget {
  const HexagramGlyph({
    super.key,
    required this.yaos,
    this.movingIndexes = const {},
    this.width = 40,
    this.color = AppColors.primaryGlow,
    this.movingColor = AppColors.resultGold,
  });

  final List<String> yaos;
  final Set<int> movingIndexes;
  final double width;
  final Color color;
  final Color movingColor;

  /// 每一爻線條的粗細相對於寬度的比例，以及爻與爻之間的間距比例。
  static const double _barRatio = 0.13;
  static const double _gapRatio = 0.09;

  /// 依 [width] 算出整個卦象的高度，方便呼叫端排版。
  static double heightFor(double width) =>
      width * (_barRatio * 6 + _gapRatio * 5);

  @override
  Widget build(BuildContext context) {
    final barHeight = width * _barRatio;
    final gap = width * _gapRatio;

    return SizedBox(
      width: width,
      height: heightFor(width),
      child: Column(
        children: [
          for (var i = 0; i < yaos.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            _YaoBar(
              isYang: yaos[i].replaceAll('*', '') == '⚊',
              height: barHeight,
              color: movingIndexes.contains(i) ? movingColor : color,
            ),
          ],
        ],
      ),
    );
  }
}

class _YaoBar extends StatelessWidget {
  const _YaoBar({
    required this.isYang,
    required this.height,
    required this.color,
  });

  final bool isYang;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget segment() => Expanded(
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      ),
    );

    if (isYang) return Row(children: [segment()]);
    return Row(children: [segment(), SizedBox(width: height * 1.6), segment()]);
  }
}

/// 把 "䷛ 大過卦-澤風大過" 這類顯示名稱拆成（卦名, 卦象說明）：
/// 去掉開頭的 Unicode 卦符，再以 "-" 分成「大過卦」與「澤風大過」。
/// 沒有 "-" 時說明為 null。
(String, String?) splitGuaName(String displayName) {
  var name = displayName.trim();
  if (name.isNotEmpty) {
    final first = name.runes.first;
    if (first >= 0x4DC0 && first <= 0x4DFF) {
      name = String.fromCharCodes(name.runes.skip(1)).trim();
    }
  }
  final dash = name.indexOf('-');
  if (dash == -1) return (name, null);
  return (name.substring(0, dash), name.substring(dash + 1));
}

/// 把動爻翻轉後的六爻（之卦），供 [HexagramGlyph] 繪製。
List<String> flipMovingYaos(List<String> yaos, Iterable<int> movingIndexes) {
  final moving = movingIndexes.toSet();
  return [
    for (var i = 0; i < yaos.length; i++)
      if (moving.contains(i))
        (yaos[i].replaceAll('*', '') == '⚊' ? '⚋' : '⚊')
      else
        yaos[i].replaceAll('*', ''),
  ];
}
