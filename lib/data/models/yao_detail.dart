import 'package:flutter/foundation.dart';

/// 單一爻的專屬解說。對應 assets/data/yao_detail.json 中
/// 「卦代碼 → 爻位（上爻～初爻）」底下的每個項目。
@immutable
class YaoDetail {
  const YaoDetail({
    required this.label,
    required this.meaning,
    required this.advice,
  });

  factory YaoDetail.fromJson(Map<String, dynamic> json) {
    return YaoDetail(
      label: json['label'] as String,
      meaning: json['meaning'] as String,
      advice: (json['advice'] as List<dynamic>).cast<String>(),
    );
  }

  /// 吉凶判語與重點，例如「有悔｜亢龍盛極」。
  final String label;

  /// 這一爻的白話解說。
  final String meaning;

  /// 行動建議，每項以「【可行】」或「【不宜】」開頭。
  final List<String> advice;
}
