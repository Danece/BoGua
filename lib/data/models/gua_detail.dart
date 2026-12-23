import 'package:flutter/foundation.dart';

/// 單一卦的延伸解說。對應 assets/data/gua_detail.json 的每個項目，
/// 補充卦辭與白話解釋之外的序卦、關鍵詞、大象傳、卦象與各面向指引。
@immutable
class GuaDetail {
  const GuaDetail({
    required this.order,
    required this.keywords,
    required this.xiang,
    required this.image,
    required this.meaning,
    required this.fortune,
  });

  factory GuaDetail.fromJson(Map<String, dynamic> json) {
    final fortuneJson = json['fortune'] as Map<String, dynamic>;
    return GuaDetail(
      order: json['order'] as int,
      keywords: (json['keywords'] as List<dynamic>).cast<String>(),
      xiang: json['xiang'] as String,
      image: json['image'] as String,
      meaning: json['meaning'] as String,
      fortune: GuaFortune(
        career: fortuneJson['career'] as String,
        love: fortuneJson['love'] as String,
        wealth: fortuneJson['wealth'] as String,
        health: fortuneJson['health'] as String,
        study: fortuneJson['study'] as String,
      ),
    );
  }

  /// 文王序卦的順序（1 = 乾 ... 64 = 未濟）。
  final int order;

  /// 卦意關鍵詞。
  final List<String> keywords;

  /// 《象傳》（大象）原文。
  final String xiang;

  /// 上下卦組成的意象說明。
  final String image;

  /// 詳細卦義。
  final String meaning;

  /// 各生活面向的指引。
  final GuaFortune fortune;
}

/// 一個卦在事業、感情、財運、健康、學業五個面向的指引。
@immutable
class GuaFortune {
  const GuaFortune({
    required this.career,
    required this.love,
    required this.wealth,
    required this.health,
    required this.study,
  });

  final String career;
  final String love;
  final String wealth;
  final String health;
  final String study;

  /// 依顯示順序列出（標籤, 內容）。
  List<(String, String)> get entries => [
    ('事業', career),
    ('感情', love),
    ('財運', wealth),
    ('健康', health),
    ('學業', study),
  ];
}
