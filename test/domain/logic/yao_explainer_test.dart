import 'package:flutter_test/flutter_test.dart';
import 'package:guiding_the_unknown_path/data/datasources/gua_data_source.dart';
import 'package:guiding_the_unknown_path/domain/logic/gua_calculator.dart';
import 'package:guiding_the_unknown_path/domain/logic/yao_explainer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late YaoExplainer explainer;
  late GuaDataSource dataSource;

  setUpAll(() async {
    dataSource = GuaDataSource();
    await dataSource.loadAll();
    explainer = YaoExplainer(yaoExplainGeneral: dataSource.yaoExplainGeneral);
  });

  test('查得到爻位（上爻）的通用階段資料', () {
    final result = explainer.explain(yaoIndex: 0, yaoText: '潛龍勿用');
    final general = dataSource.yaoExplainGeneral['上爻']!;

    expect(result.stage, general.stage);
    expect(result.position, general.position);
    expect(result.meaning, general.meaning);
    expect(result.advice, general.advice);
  });

  test('不含凶且含吉 → 大吉之象', () {
    final result = explainer.explain(yaoIndex: 0, yaoText: '元亨,吉,無不利');
    expect(result.judgementLabel, '大吉之象');
    expect(result.actionItems, isNotEmpty);
  });

  test('含凶 → 凶險之象', () {
    final result = explainer.explain(yaoIndex: 1, yaoText: '有凶,無攸利');
    expect(result.judgementLabel, '凶險之象');
  });

  test('同時含吉與凶時，凶的優先序較高 → 凶險之象', () {
    final result = explainer.explain(yaoIndex: 1, yaoText: '先吉後有凶');
    expect(result.judgementLabel, '凶險之象');
  });

  test('含無咎（且不含凶/吉）→ 無咎之象', () {
    final result = explainer.explain(yaoIndex: 2, yaoText: '小有言,終無咎');
    expect(result.judgementLabel, '無咎之象');
  });

  test('含厲或危（且未命中前面條件）→ 危厲之象', () {
    final resultLi = explainer.explain(yaoIndex: 3, yaoText: '貞厲');
    expect(resultLi.judgementLabel, '危厲之象');

    final resultWei = explainer.explain(yaoIndex: 3, yaoText: '見危');
    expect(resultWei.judgementLabel, '危厲之象');
  });

  test('含利（且未命中前面條件）→ 有利之象', () {
    final result = explainer.explain(yaoIndex: 4, yaoText: '利有攸往');
    expect(result.judgementLabel, '有利之象');
  });

  test('yao_detail 涵蓋 64 卦 × 6 爻，且各爻解說互不相同', () {
    final details = dataSource.yaoDetail;
    expect(details.keys.toSet(), dataSource.guaMap.keys.toSet());
    final meanings = <String>{};
    for (final yaos in details.values) {
      expect(yaos.keys.toSet(), kYaoNames.toSet());
      for (final yao in yaos.values) {
        expect(yao.advice, hasLength(3));
        meanings.add(yao.meaning);
      }
    }
    expect(meanings, hasLength(64 * 6));
  });

  test('有卦代碼時使用該爻專屬解說，而非關鍵字模板', () {
    final detailed = YaoExplainer(
      yaoExplainGeneral: dataSource.yaoExplainGeneral,
      yaoDetail: dataSource.yaoDetail,
    );
    // 乾卦上爻「亢龍有悔」不含任何關鍵字，舊邏輯會落到「平穩之象」。
    final result = detailed.explain(
      yaoIndex: 0,
      yaoText: '亢龍有悔',
      guaKey: '00',
    );
    final expected = dataSource.yaoDetail['00']!['上爻']!;
    expect(result.judgementLabel, expected.label);
    expect(result.judgementText, expected.meaning);
    expect(result.actionItems, expected.advice);
    expect(result.judgementLabel, isNot('平穩之象'));
  });

  test('判斷爻所屬的卦：一二爻變取本卦，四五爻變取之卦，其餘為 null', () {
    String? keyFor(int count) => judgementGuaKeyFor(
      dongYaoIndexes: List.generate(count, (i) => i),
      benGuaKey: 'ben',
      zhiGuaKey: 'zhi',
    );
    expect(keyFor(0), isNull);
    expect(keyFor(1), 'ben');
    expect(keyFor(2), 'ben');
    expect(keyFor(3), isNull);
    expect(keyFor(4), 'zhi');
    expect(keyFor(5), 'zhi');
    expect(keyFor(6), isNull);
  });

  test('都不符合關鍵字 → 平穩之象', () {
    final result = explainer.explain(yaoIndex: 5, yaoText: '見羣龍無首');
    expect(result.judgementLabel, '平穩之象');
  });
}
