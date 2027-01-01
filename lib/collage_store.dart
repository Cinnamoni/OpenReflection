// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:async';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'dart:typed_data';

String _imageKey(Uint8List bytes)=>sha256.convert(bytes).toString();

/// Publish the manifest only after every immutable image is durable.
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

  static Future<void> _tail=Future.value();
  Future<T> _write<T>(Future<T> Function() action){
    final next=_tail.then((_)async{
      await root.create(recursive:true);
      final lock=await File('${root.path}/.lock').open(mode:FileMode.append);
      try{
        await lock.lock(FileLock.blockingExclusive);
        return await action();
      }finally{await lock.close();}
    });
    _tail=next.then<void>((_) {},onError:(Object _) {});
    return next;
  }
  Directory get _pool=>Directory('${root.path}/images');
  File _blob(String key){
    if(!RegExp(r'^[a-f0-9]{64}$').hasMatch(key))throw const FormatException();
    return File('${_pool.path}/$key.png');
  }
  Future<int> storageBytes()async{
    var bytes=0;
    if(await root.exists()){
      await for(final entry in root.list(recursive:true,followLinks:false)){
        if(entry is File)bytes+=await entry.length();
      }
    }
    return bytes;
  }
  // Rebuildable reference index. Never trust a missing or unreadable manifest.
  static final _index=<String,({DateTime modified,DateTime changed,int bytes,List<String> keys})>{};
  static final _maintenance=<String,Timer>{};
  void _idleCleanup(){
    _maintenance.remove(root.path)?.cancel();
    _maintenance[root.path]=Timer(const Duration(seconds:15),(){
      _maintenance.remove(root.path);
      if(root.existsSync())unawaited(_write(_collect).catchError((Object _){}));
    });
  }
  Future<void> _collect()async{
    try{
      final live=<String>{};
      await for(final dir in root.list(followLinks:false)){
        if(dir is! Directory)continue;
        final id=dir.path.split(Platform.pathSeparator).last;
        if(id.startsWith('.staging-')){
          if(DateTime.now().difference((await dir.stat()).modified).inDays>=1)await dir.delete(recursive:true);
        }else if(RegExp(r'^[0-9]{12,20}$').hasMatch(id)){
          final path='${dir.path}/board.json';
          final stamp=await File(path).stat();
          final hit=_index[path];
          if(stamp.type!=FileSystemEntityType.file)return;
          if(hit!=null&&hit.modified==stamp.modified&&hit.changed==stamp.changed&&hit.bytes==stamp.size){
            live.addAll(hit.keys);
          }else{
            final doc=await read(id);
            final keys=doc['version']==3?List<String>.from(doc['images']):<String>[];
            if(_index.length>=2048)_index.clear();
            _index[path]=(modified:stamp.modified,changed:stamp.changed,bytes:stamp.size,keys:keys);
            live.addAll(keys);
          }
        }
      }
      if(await _pool.exists()){
        await for(final file in _pool.list(followLinks:false)){
          final name=file.path.split(Platform.pathSeparator).last;
          if(file is File&&RegExp(r'^[a-f0-9]{64}\.png$').hasMatch(name)&&!live.contains(name.substring(0,64))){
            await file.delete();
          }
        }
      }
    }catch(_){/* Postpone cleanup if a manifest cannot be read. */}
  }
  Future<String> save(Map<String, dynamic> data, int count,
      Future<Uint8List> Function(int) source,{String? replace,List<String?>? known,void Function(int,String)? remember}) => _write(()async {
    if (count < 2 || count > 12) throw RangeError.range(count, 2, 12);
    await _pool.create(recursive:true);
    final images=<String>[];
    if(replace!=null)await read(replace);
    final dir = await root.createTemp('.staging-');
    try {
      for (int i = 0; i < count; i++) {
        final cached=known?[i];
        if(cached!=null&&await _blob(cached).exists()){images.add(cached);continue;}
        final bytes = await source(i);
        if (bytes.isEmpty) throw const FormatException();
        final key=await Isolate.run(()=>_imageKey(bytes));
        images.add(key);remember?.call(i,key);
        final target=_blob(key);
        if(!await target.exists()){
          final staged=await File('${dir.path}/$i.png').writeAsBytes(bytes,flush:true);
          await staged.rename(target.path);
        }
      }
      await File('${dir.path}/board.json').writeAsString(
          jsonEncode({...data, 'version':3,'images':images, 'count': count}),
          flush: true);
      if(replace!=null){
        final folder=_folder(replace);
        _index.remove('${folder.path}/board.json');
        await File('${dir.path}/board.json').rename('${folder.path}/board.json');
        try{
          for(int i=0;i<12;i++){
            final old=File('${folder.path}/$i.png');
            if(await old.exists())await old.delete();
          }
        }on FileSystemException{/* Legacy photos can be removed with this project. */}
        return replace;
      }
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      await dir.rename(_folder(id).path);
      return id;
    } finally {
      try{if(await dir.exists())await dir.delete(recursive:true);}on FileSystemException{/* stale stage */}
      _idleCleanup();
    }
  });

  Future<Map<String, dynamic>> read(String id) async {
    final map =
        jsonDecode(await File('${_folder(id).path}/board.json').readAsString())
            as Map<String, dynamic>;
    final count = map['count'];
    if (!const [1, 2, 3].contains(map['version']) || count is! int || count < 2 || count > 12)
      throw const FormatException();
    if(map['version']==3){
      final images=map['images'];
      if(images is! List||images.length!=count)throw const FormatException();
      for(final key in images){_blob(key as String);}
    }
    return map;
  }

  Future<Uint8List> image(String id,int index,{Map<String,dynamic>? manifest})async{
    final data=manifest??await read(id);
    if(index<0||index>=data['count'])throw const FormatException();
    return data['version']==3?_blob(data['images'][index]).readAsBytes():
        File('${_folder(id).path}/$index.png').readAsBytes();
  }
  Future<void> remove(String id)=>_write(()async{
    _maintenance.remove(root.path)?.cancel();
    _index.remove('${_folder(id).path}/board.json');
    await _folder(id).delete(recursive:true);
    await _collect();
  });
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
  String? key;
  static final _live=<String>{};
  static Future<void>? _cleaning;
  static Directory get _drafts=>Directory('${Directory.systemTemp.path}/openreflection-collage-drafts');
  static Future<void> _clean()async{
    try{
      await for(final entry in _drafts.list(followLinks:false)){
        if(entry is! Directory||!entry.path.split(Platform.pathSeparator).last.startsWith('or-collage-')||
            _live.contains(entry.path))continue;
        if(DateTime.now().difference((await entry.stat()).modified).inDays<2)continue;
        final files=await entry.list(followLinks:false).toList();
        if(files.length==1&&files.single is File&&files.single.path.split(Platform.pathSeparator).last=='source.png'){
          await files.single.delete();await entry.delete();
        }
      }
    }on FileSystemException{/* Best effort for abandoned drafts. */}
  }
  static Future<CollageSource> snapshot(Uint8List bytes) async {
    await _drafts.create(recursive:true);
    _cleaning??=_clean();
    final dir = await _drafts.createTemp('or-collage-');
    _live.add(dir.path);
    try {
      return CollageSource._(await File('${dir.path}/source.png').writeAsBytes(bytes));
    } catch (_) {
      _live.remove(dir.path);
      await dir.delete(recursive: true);
      rethrow;
    }
  }
  Future<Uint8List> read() => _file.readAsBytes();
  Future<void> dispose() async {
    _live.remove(_file.parent.path);
    try { await _file.parent.delete(recursive: true); } on FileSystemException {
      // The system may already have evicted the temporary file.
    }
  }
}
