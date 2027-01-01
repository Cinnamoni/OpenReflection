import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/collage_ink.dart';
import 'dart:typed_data';

void main() {
  test('All preview pixels use the six reference pigments', () {
    for (int w in [1, 2, 16, 600]) {
      final p = Uint8List.fromList(
          List.generate(w * 800 * 4, (i) => i % 4 == 3 ? 255 : i % 256));
      final out = collageInk((p, w));
      for (int i = 0; i < p.length; i += 4) {
        assert(collagePigments
            .contains(out[i] << 16 | out[i + 1] << 8 | out[i + 2]));
        assert(p[i + 3] == 255);
      }
    }
  });
}
