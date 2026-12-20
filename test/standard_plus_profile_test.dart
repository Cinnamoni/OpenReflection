import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' show sceneRecipe;

void main() {
  test('Legacy+ selects its own table and Adaptive regional', () {
    const catalog = {
      'Profile': ['Default', 'Anime', 'Legacy+'],
      'Color': ['Off', 'Standard', 'Reduced', 'Legacy+'],
      'Dither': ['Profile default', 'Adaptive regional'],
    };
    for (final color in [0, 1, 2]) {
      final original = <String, num>{'Color': color, 'PC-98': 1, 'zoom': 2};
      final edit = sceneRecipe('Legacy+', catalog, original)!;
      expect(edit['Profile'], 2);
      expect(edit['Color'], 3);
      expect(edit['Dither'], 1);
      expect(edit['PC-98'], 0);
      expect(edit['zoom'], 2);
      expect(original['Color'], color);
    }
  });
}
