import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/editor_change.dart';

void main() {
  final profile = <String, num>{
    'paper': 1,
    for (var i = 0; i < 27; i++) 'mix$i': 0,
  };
  final brushed = {...profile, '@count': 1, '@x0': 12, '@y0': 34};
  int defaultCount() => profile.length;

  test('reset removes brush edits even when all profile values match', () {
    final before = {...brushed};
    final reset = resolveEditorChange(before, profile, defaultCount);
    expect(reset, equals(profile));
    expect(before, equals(brushed));
    expect(resolveEditorChange(reset!, profile, defaultCount), isNull);
  });

  test('partial changes preserve brush edits', () {
    expect(resolveEditorChange(brushed, {'mix26': 1}, defaultCount),
        equals({...brushed, 'mix26': 1}));
    expect(resolveEditorChange(brushed, {'paper': 1}, defaultCount), isNull);
  });
}
