import 'package:flutter_test/flutter_test.dart';
import 'package:guiding_the_unknown_path/presentation/shared_widgets/hexagram_glyph.dart';

void main() {
  test('splitGuaName 去掉卦符並拆出卦象說明', () {
    expect(splitGuaName('䷛ 大過卦-澤風大過'), ('大過卦', '澤風大過'));
    expect(splitGuaName('大過卦'), ('大過卦', null));
  });

  test('flipMovingYaos 只翻轉動爻並去掉動爻標記', () {
    expect(
      flipMovingYaos(['⚊*', '⚊', '⚋', '⚋*', '⚊', '⚋'], [0, 3]),
      ['⚋', '⚊', '⚋', '⚊', '⚊', '⚋'],
    );
  });
}
