import 'package:flutter/foundation.dart' show mapEquals;

/// Return null for a no-op. Keep the current edit intact for Undo.
Map<String, num>? resolveEditorChange(
  Map<String, num> current,
  Map<String, num> delta,
  int Function() defaultCount,
) {
  final next = {...current};
  // Full profiles without brush data replace any existing local corrections.
  if (delta.containsKey('mix26') &&
      !delta.containsKey('@count') &&
      delta.length >= defaultCount()) {
    next.removeWhere((key, _) => key.startsWith('@'));
  }
  next.addAll(delta);
  return mapEquals(current, next) ? null : next;
}
