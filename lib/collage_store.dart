// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

/// A published folder is immutable. Only a complete staging folder is renamed.
class CollageStore {
  final Directory root;
  CollageStore(this.root);
  factory CollageStore.local() {
    if (Platform.isAndroid) {
      final cache = Directory.systemTemp;
      if (!cache.path.endsWith('/cache'))
        throw StateError('Application cache unavailable');
      return CollageStore(Directory('${cache.parent.path}/files/collages'));
    }
    final home =
        Platform.environment['LOCALAPPDATA'] ?? Platform.environment['APPDATA'];
    if (!Platform.isWindows || home == null)
      throw StateError('Application data unavailable');
    return CollageStore(Directory('$home/OpenReflection/collages'));
  }
  Directory _folder(String key) {
    if (!RegExp(r'^[0-9]{12,20}$').hasMatch(key)) throw const FormatException();
    return Directory('${root.path}/$key');
  }

  Future<String> save(Map<String, dynamic> data, int count,
      Future<Uint8List> Function(int) source) async {
    if (count < 2 || count > 12) throw RangeError.range(count, 2, 12);
    await root.create(recursive: true);
    final dir = await root.createTemp('.staging-');
    try {
      for (int i = 0; i < count; i++) {
        final bytes = await source(i);
        if (bytes.isEmpty) throw const FormatException();
        await File('${dir.path}/$i.png').writeAsBytes(bytes, flush: true);
      }
      await File('${dir.path}/board.json').writeAsString(
          jsonEncode({...data, 'version': 1, 'count': count}),
          flush: true);
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      await dir.rename(_folder(id).path);
      return id;
    } catch (_) {
      if (await dir.exists()) await dir.delete(recursive: true);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> read(String id) async {
    final map =
        jsonDecode(await File('${_folder(id).path}/board.json').readAsString())
            as Map<String, dynamic>;
    final count = map['count'];
    if (map['version'] != 1 || count is! int || count < 2 || count > 12)
      throw const FormatException();
    return map;
  }

  Future<Uint8List> image(String id, int index) =>
      File('${_folder(id).path}/$index.png').readAsBytes();
  Future<void> remove(String id) => _folder(id).delete(recursive: true);
  Future<List<(String, String)>> list() async {
    final result = <(String, String)>[];
    if (await root.exists()) {
      await for (final dir in root.list(followLinks: false)) {
        if (dir is! Directory) continue;
        final key = dir.path.split(Platform.pathSeparator).last;
        if (!RegExp(r'^[0-9]{12,20}$').hasMatch(key)) continue;
        try {
          result.add((key, (await read(key))['name'] as String));
        } catch (_) {
          result.add((key, key));
        }
      }
    }
    return result..sort((a, b) => b.$1.compareTo(a.$1));
  }
}
