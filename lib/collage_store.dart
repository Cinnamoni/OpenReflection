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
          jsonEncode({...data, 'version': data.containsKey('styleId') ? 2 : 1, 'count': count}),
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
    if (!const [1, 2].contains(map['version']) || count is! int || count < 2 || count > 12)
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

// Frozen v1 positions. Never derive old IDs from the current picker order.
const legacyCollageStyles = ['Grid','Columns','Cover','Offset','Mosaic','Cascade',
  'Triptych','Film','Pinned','Hanging','Scatter'];
const legacyCollagePapers = ['Porcelain','Ink','Sand','Lilac','Sage','Cork'];

int collageChoice(Map<String,dynamic> data, String key, List<String> choices) {
  final legacy = key == 'style' ? legacyCollageStyles : legacyCollagePapers;
  final index = data[key];
  final id = data['version'] == 1
      ? (index is int && index >= 0 && index < legacy.length ? legacy[index] : null)
      : data['${key}Id'];
  if (id is! String) throw const FormatException();
  final selected = choices.indexOf(id);
  return selected < 0 ? 0 : selected;
}

// Keep an independent working copy so deleting a project cannot break undo.
class CollageSource {
  final File _file;
  CollageSource._(this._file);
  static Future<CollageSource> snapshot(Uint8List bytes) async {
    final dir = await Directory.systemTemp.createTemp('or-collage-');
    try {
      return CollageSource._(await File('${dir.path}/source.png').writeAsBytes(bytes));
    } catch (_) {
      await dir.delete(recursive: true);
      rethrow;
    }
  }
  Future<Uint8List> read() => _file.readAsBytes();
  Future<void> dispose() async {
    try { await _file.parent.delete(recursive: true); } on FileSystemException {
      // The system may already have evicted the temporary file.
    }
  }
}
