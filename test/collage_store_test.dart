import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/collage_store.dart';

void main() {
  test('incomplete saves stay hidden and a new session reads the full board',
      () async {
    final root = await Directory.systemTemp.createTemp('board-test');
    addTearDown(() => root.delete(recursive: true));
    final first = CollageStore(root);
    await expectLater(
        first.save({'name': 'broken'}, 2, (i) async {
          if (i == 1) throw const FormatException();
          return Uint8List.fromList([1]);
        }),
        throwsFormatException);
    expect(await first.list(), isEmpty);
    final key = await first.save({'name': 'Summer', 'landscape': true}, 2,
        (i) async => Uint8List.fromList([i, 12]));
    final next = CollageStore(root);
    expect(await next.list(), [(key, 'Summer')]);
    expect((await next.read(key))['landscape'], isTrue);
    expect(await next.image(key, 1), [1, 12]);
    await expectLater(next.read('../bad'), throwsFormatException);
    await next.remove(key);
    expect(await first.list(), isEmpty);
  });
}
