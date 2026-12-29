// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';

/// Android retains its existing native MethodChannel. Windows talks to the
/// persistent Java renderer shipped beside the Flutter executable.
class StudioBridge extends MethodChannel {
  const StudioBridge():super('org.openreflection/studio');
  @override
  Future<T?> invokeMethod<T>(String method,[dynamic arguments]) {
    if(!Platform.isWindows)return super.invokeMethod<T>(method,arguments);
    return WindowsFileActions(DesktopWorker.instance.call).invoke(method,arguments).then((value)=>value as T?);
  }
}

/// On Windows, select paths in the Flutter window before sending work to the
/// renderer. The JVM is headless and never owns a modal dialog.
typedef DesktopRequest = Future<Object?> Function(String method,Object? args,{List<String>? paths});

class WindowsFileActions {
  WindowsFileActions(this.request);
  final DesktopRequest request;
  static const picker=MethodChannel('org.openreflection/file_dialog');
  static const images=['png','jpg','jpeg','bmp','gif'];
  static String? lastExportPath;
  static Future<bool> revealLastExport()async{
    final path=lastExportPath;
    return path!=null&&await picker.invokeMethod<bool>('revealExport',path)==true;
  }

  Future<List<String>?> _choose(List<String> extensions,String description,
      {bool multiple=false,String? saveName})async{
    final selected=await picker.invokeListMethod<String>('choose',{
      'save':saveName!=null,
      'multiple':multiple,
      'name':saveName??'',
      'description':description,
      'extensions':extensions,
    });
    if(selected==null||selected.isEmpty)return null;
    if((!multiple&&selected.length!=1)||selected.any((path)=>path.isEmpty)){
      throw StateError('Invalid file selection');
    }
    return selected;
  }

  static List<String> checkedPhotoPaths(Object? args,{int max=12}){
    if(args is! List||args.isEmpty||args.length>max||args.any((p)=>p is! String))
      throw ArgumentError('Choose up to $max photos');
    final paths=args.cast<String>();
    if(paths.any((p)=>!images.contains(p.split('.').last.toLowerCase())||p.contains('\u0000')))
      throw ArgumentError('Unsupported photo format');
    return List<String>.of(paths);
  }

  Future<Object?> _batch(Object? recipe,List<String> inputs)async{
    final output=await _choose(['zip'],'ZIP file',saveName:'OpenReflection.zip');
    if(output==null)return null;
    final result=await request('batchZip',recipe,paths:[...inputs,...output]);
    if(result is num&&result>0)lastExportPath=output.single;
    return result;
  }

  Future<Object?> invoke(String method,Object? args)async{
    Future<List<String>?>? selection;
    Object? cancelled=false;
    switch(method){
      case 'pastePhoto':
        final bytes=await picker.invokeMethod<Uint8List>('readClipboardImage');
        if(bytes==null)return false;
        if(bytes.isEmpty||bytes.length>64*1024*1024)throw ArgumentError('Invalid clipboard photo');
        return request('pickClipboard',bytes);
      case 'copyRenderedImage':
        final bytes=await request('copyImage',null);
        if(bytes is! Uint8List||bytes.isEmpty)return false;
        return picker.invokeMethod<bool>('writeClipboardImage',bytes);
      case 'pickPaths':
        return request('pick',null,paths:checkedPhotoPaths(args,max:1));
      case 'photosPaths':
        return request('photos',true,paths:checkedPhotoPaths(args));
      case 'batchPaths':
        final batch=args as Map;
        return _batch(batch['recipe'],checkedPhotoPaths(batch['paths']));
      case 'pick':
        selection=_choose(images,'Photos (PNG, JPEG, BMP, GIF)');
        break;
      case 'photos':
        cancelled=null;
        selection=_choose(images,'Photos (PNG, JPEG, BMP, GIF)',multiple:args==true);
        break;
      case 'batchZip':
        final inputs=await _choose(images,'Photos (PNG, JPEG, BMP, GIF)',multiple:true);
        if(inputs==null)return null;
        if(inputs.length>12)throw ArgumentError('Choose up to 12 photos');
        return _batch(args,inputs);
      case 'export':
      case 'sharePhoto':
        selection=_choose(['png'],'PNG file',saveName:'OpenReflection.png');
        break;
      case 'libraryExport':
        final rows=args as List;
        if(rows.isEmpty)return false;
        final ext=rows.length==1?'png':'zip';
        selection=_choose([ext],ext.toUpperCase()+' file',saveName:'OpenReflection.$ext');
        break;
      case 'workspaceSave':
        selection=_choose(['zip'],'ZIP file',saveName:'OpenReflection-workspace.zip');
        break;
      case 'workspaceRestore':
        selection=_choose(['zip'],'Workspace ZIP');
        break;
      case 'exportCalibrationLut':
        selection=_choose(['bin'],'BIN file',saveName:'OpenReflection-calibration.bin');
        break;
      case 'importLook':
        cancelled=null;
        selection=_choose(['orlook'],'OpenReflection look');
        break;
      case 'exportLook':
        selection=_choose(['orlook'],'OpenReflection look',saveName:'OpenReflection.orlook');
        break;
      case 'importPlus':
        selection=_choose(['orlut','bin'],'OpenReflection LUT');
        break;
    }
    if(selection==null)return request(method,args);
    final paths=await selection;
    if(paths==null)return cancelled;
    final result=await request(method,args,paths:paths);
    if(result==true&&['export','sharePhoto','libraryExport'].contains(method))lastExportPath=paths.single;
    return result;
  }
}

class DesktopWorker {
  DesktopWorker._();
  static final instance=DesktopWorker._();
  Process? _process;
  Future<Process>? _starting;
  final _waiting=<int,Completer<Object?>>{};
  int _serial=0;
  bool _closed=false;

  Future<Process> _start() async {
    final root=File(Platform.resolvedExecutable).parent.path;
    final sep=Platform.pathSeparator;
    final backend='$root${sep}backend';
    final home=Platform.environment['LOCALAPPDATA']??Platform.environment['APPDATA'];
    if(home==null)throw StateError('Windows application data folder unavailable');
    final directory=Directory('$home${sep}OpenReflection');
    await directory.create(recursive:true);
    final process=await Process.start(
      '$backend${sep}runtime${sep}bin${sep}java.exe',
      ['-Dfile.encoding=UTF-8','-Djava.awt.headless=true','-Xmx1536m','-cp',
       '$backend${sep}openreflection-desktop.jar;$backend${sep}json.jar',
       'org.openreflection.handoff.DesktopHost',directory.path],
      workingDirectory:backend);
    process.stdin.encoding=utf8;
    _process=process;
    process.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(
      (line){
        try {
          final data=jsonDecode(line) as Map;
          final pending=_waiting[data['id']];
          if(pending==null)return;
          if(data.containsKey('error')){
            pending.completeError(PlatformException(code:'desktop',message:data['error'].toString()));
          }else{
            pending.complete(_decode(data['result']));
          }
          _waiting.remove(data['id']);
        }catch(e){_fail(process,e);}
      },onError:(Object error)=>_fail(process,error));
    // Drain diagnostics; never mix them into the request stream or expose
    // paths from Java exceptions to remote services.
    process.stderr.listen((_) {});
    unawaited(process.exitCode.then((code)=>_fail(process,
      StateError('Desktop renderer exited ($code)'))));
    return process;
  }

  void _fail(Process process,Object error){
    if(!identical(_process,process))return;
    _process=null;_starting=null;_closed=true;
    process.kill();
    for(final request in _waiting.values){request.completeError(error);}
    _waiting.clear();
    // A new renderer would have lost the current source and approved image.
    // Never silently restart midway through an edit.
  }

  Future<Object?> call(String method,Object? args,{List<String>? paths}) async{
    if(_closed)throw StateError('Desktop renderer stopped. Restart OpenReflection.');
    final process=_process??await (_starting??=_start());
    final id=++_serial;
    final result=Completer<Object?>();
    _waiting[id]=result;
    try{
      process.stdin.writeln(jsonEncode({'id':id,'method':method,'args':_encode(args),if(paths!=null)'paths':paths}));
    }catch(e){_waiting.remove(id);rethrow;}
    return result.future;
  }

  static Object? _encode(Object? value){
    if(value is Uint8List)return {'__or_bytes':base64Encode(value)};
    if(value is Int32List)return {'__or_ints':value.toList()};
    if(value is Map)return value.map((key,v)=>MapEntry(key.toString(),_encode(v)));
    if(value is Iterable)return value.map(_encode).toList();
    return value;
  }
  static Object? _decode(Object? value){
    if(value is Map){
      if(value.containsKey('__or_bytes'))return base64Decode(value['__or_bytes'] as String);
      if(value.containsKey('__or_ints'))return Int32List.fromList((value['__or_ints'] as List).cast<int>());
      return value.map((key,v)=>MapEntry(key,_decode(v)));
    }
    if(value is List)return value.map(_decode).toList();
    return value;
  }
}
