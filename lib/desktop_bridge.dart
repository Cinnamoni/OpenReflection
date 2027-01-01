// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'desktop_preview_frames.dart';
import 'desktop_wire_codec.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;

/// Android retains its existing native MethodChannel. Windows talks to the
/// persistent Java renderer shipped beside the Flutter executable.
class StudioBridge extends MethodChannel {
  final String Function(String)? translate;
  const StudioBridge({this.translate}):super('org.openreflection/studio');
  @override
  Future<T?> invokeMethod<T>(String method,[dynamic arguments]) {
    if(!Platform.isWindows)return super.invokeMethod<T>(method,arguments);
    return WindowsFileActions(DesktopWorker.instance.call,translate:translate,recentFile:WindowsFileActions.submitRecentFile).invoke(method,arguments).then((value)=>value as T?);
  }
}

/// Modeless Windows-owned proof window. Only approved PNG snapshots cross
/// this platform channel; no edit recipe, renderer or project is duplicated.
class DesktopPreviewPlacement {
  final bool onOtherDisplay;
  final int displayCount;
  const DesktopPreviewPlacement(this.onOtherDisplay,this.displayCount);
}
class WindowsPreviewWindow {
  static const channel=MethodChannel('org.openreflection/preview_window');
  static Future<DesktopPreviewPlacement> open({
    required Uint8List rendered,Uint8List? original,bool anotherDisplay=false,String? liveToken,
    String Function(String)? translate,
  })async{
    if(rendered.isEmpty||original?.isEmpty==true)throw ArgumentError('Empty proof snapshot');
    final reply=await channel.invokeMapMethod<String,dynamic>('open',{
      'rendered':rendered,
      if(original!=null)'original':original,
      'anotherDisplay':anotherDisplay,
      if(translate!=null)...{
        'title':'OpenReflection — ${translate(original!=null?'Detached comparison (snapshot)':
          liveToken==null?'Detached preview (snapshot)':'Live preview (last approved proof)')}',
        'sourceLabel':translate('Original crop'),'proofLabel':translate('Rendered proof'),
        'viewLabel':translate('View'),'fitLabel':'${translate('Fit')} (F)',
        'moveLabel':'${translate('Move to next display')} (M)','closeLabel':'${translate('Close')} (Esc)',
      },
      if(liveToken!=null)'liveToken':liveToken,
    });
    if(reply==null||reply['opened']!=true||reply['onOtherDisplay'] is! bool||
      reply['displayCount'] is! int||(reply['displayCount'] as int)<0){
      throw StateError('Detached preview unavailable');
    }
    return DesktopPreviewPlacement(reply['onOtherDisplay'] as bool,reply['displayCount'] as int);
  }
  // Updating an existing live window must never reopen a closed one or
  // replace a comparison snapshot that took its place.
  static Future<bool> update(String token,Uint8List rendered)async{
    if(token.isEmpty||rendered.isEmpty)throw ArgumentError('Missing live proof');
    return await channel.invokeMethod<bool>('update',{'liveToken':token,'rendered':rendered})==true;
  }
  static Future<void> closeLive(String token)async{
    await channel.invokeMethod<bool>('closeLive',token);
  }
  static Future<void> close()async{await channel.invokeMethod<bool>('close');}
}

/// Native runner owns the HWND and acknowledges its real window mode.
class WindowsWindowMode {
  static Future<void> setFullscreen(bool enabled)async{
    final actual=await WindowsFileActions.picker.invokeMethod<bool>('setFullscreen',enabled);
    if(actual!=enabled)throw StateError('Windows window mode unavailable');
  }
}

/// On Windows, select paths in the Flutter window before sending work to the
/// renderer. The JVM is headless and never owns a modal dialog.
typedef DesktopRequest = Future<Object?> Function(String method,Object? args,{List<String>? paths});

/// Local Windows preferences, deliberately excluded from project workspaces.
class DesktopFilePreferences {
  final String folder,template;
  const DesktopFilePreferences({this.folder='',this.template='OpenReflection'});
  factory DesktopFilePreferences.fromJson(Object? value){
    if(value is! Map)return const DesktopFilePreferences();
    final folder=value['folder'],template=value['template'];
    return DesktopFilePreferences(folder:folder is String&&folder.length<=32767?folder:'',
      template:template is String&&validTemplate(template)?template:'OpenReflection');
  }
  static bool validTemplate(String template){
    if(template.isEmpty||template.length>100)return false;
    final name=template.replaceAll('[date]','2026-01-01').replaceAll('[time]','12-00-00');
    return name.length<=100&&RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9 _-]*$').hasMatch(name)&&
      !name.endsWith(' ')&&!RegExp(r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$',caseSensitive:false).hasMatch(name);
  }
  String fileName(DateTime now){
    String two(int n)=>n.toString().padLeft(2,'0');
    final date='${now.year}-${two(now.month)}-${two(now.day)}';
    final time='${two(now.hour)}-${two(now.minute)}-${two(now.second)}';
    return '${template.replaceAll('[date]',date).replaceAll('[time]',time)}.png';
  }
  Map<String,String> toJson()=>{'folder':folder,'template':template};
}

class WindowsFileActions {
  final String Function(String)? translate;
  WindowsFileActions(this.request,{this.recentFile,this.translate});
  final DesktopRequest request;
  final Future<void> Function(String path)? recentFile;
  static Future<void> submitRecentFile(String path)async{
    await picker.invokeMethod<bool>('recordRecentFile',path);
  }
  // Never make a successful read or write depend on an optional Shell service.
  Future<void> _recordRecent(String path)async{
    if(launchPhotoPath([path])==null&&launchDocumentPath([path])==null)return;
    try{await recentFile?.call(path);}catch(_){/* Shell unavailable or disabled. */}
  }
  static const picker=MethodChannel('org.openreflection/file_dialog');
  static const images=['png','jpg','jpeg','bmp','gif'];
  static final lastExport=ValueNotifier<String?>(null);
  static String? get lastExportPath=>lastExport.value;
  static set lastExportPath(String? path)=>lastExport.value=path;
  static bool draggableExport(String? path)=>path!=null&&launchPhotoPath([path])!=null&&path.toLowerCase().endsWith('.png');
  static Future<bool> dragLastExport(String expectedPath)async{
    if(lastExportPath!=expectedPath||!draggableExport(expectedPath))return false;
    return await picker.invokeMethod<bool>('dragExport',expectedPath)==true;
  }
  static DesktopFilePreferences filePreferences=const DesktopFilePreferences();
  static Future<List<String>?> folderImages(String folder)async{
    final paths=<String>[];
    await for(final entity in Directory(folder).list(followLinks:false)){
      if(entity is! File||!images.contains(entity.path.split('.').last.toLowerCase()))continue;
      paths.add(entity.path);
      if(paths.length>256)throw ArgumentError('Choose a folder with up to 256 photos');
    }
    paths.sort((a,b){
      final lower=a.toLowerCase().compareTo(b.toLowerCase());
      return lower==0?a.compareTo(b):lower;
    });
    return paths;
  }
  static Future<bool> revealLastExport()async{
    final path=lastExportPath;
    return path!=null&&await revealExport(path);
  }
  static Future<bool> revealExport(String path)async{
    if(path.isEmpty||path.contains('\u0000'))return false;
    return await picker.invokeMethod<bool>('revealExport',path)==true;
  }

  Future<String?> _folder({bool importing=false})=>picker.invokeMethod<String>('chooseFolder',
    translate==null?(importing?'import':null):{'importing':importing,'title':translate!('Choose folder')});

  Future<List<String>?> _choose(List<String> extensions,String description,
      {bool multiple=false,String? saveName})async{
    final selected=await picker.invokeListMethod<String>('choose',{
      'save':saveName!=null,
      'multiple':multiple,
      'name':saveName??'',
      'description':translate?.call(description)??description,
      'title':translate?.call(saveName==null?'Open file':'Save to file')??(saveName==null?'Open file':'Save to file'),
      'allFiles':translate?.call('All files')??'All files',
      'extensions':extensions,
    });
    if(selected==null||selected.isEmpty)return null;
    if((!multiple&&selected.length!=1)||selected.any((path)=>path.isEmpty)){
      throw StateError('Invalid file selection');
    }
    return selected;
  }

  /// Explorer passes one absolute image path as a single Dart entrypoint
  /// argument, including spaces and Unicode. Do not interpret flags, URLs,
  /// relative paths or a multi-file launch as an editor/transfer command.
  static String? _launchPath(List<String> arguments){
    if(arguments.length!=1)return null;
    final path=arguments.single;
    final drive=RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path);
    final unc=RegExp(r'^\\\\[^\\/]+\\[^\\/]+\\').hasMatch(path)&&
      !path.startsWith(r'\\.\')&&!path.startsWith(r'\\?\');
    if((!drive&&!unc)||path.length>32767)return null;
    // Match the native Recent-file guard: Windows launch arguments are
    // normal filenames, not alternate data streams or invalid path syntax.
    if(path.codeUnits.any((c)=>c<32||const [34,42,60,62,63,124].contains(c))||
      path.indexOf(':',drive?2:0)>=0)return null;
    final slash=path.lastIndexOf(RegExp(r'[\\/]')),dot=path.lastIndexOf('.');
    return dot>slash+1?path:null;
  }
  static String? launchPhotoPath(List<String> arguments){
    final path=_launchPath(arguments);
    if(path==null)return null;
    try{return checkedPhotoPaths([path],max:1).single;}
    on ArgumentError{return null;}
  }
  // Document associations use only their explicit extensions. The regular
  // LUT chooser separately accepts .bin without claiming all binary files.
  static String? launchDocumentPath(List<String> arguments){
    final path=_launchPath(arguments);
    return path!=null&&['orlook','orlut'].contains(path.split('.').last.toLowerCase())?path:null;
  }

  static bool validBatchProgress(Object? args){
    if(args is! Map)return false;
    final state=args['state'],processed=args['processed'],total=args['total'];
    return processed is int&&total is int&&
      (state=='clear'?processed==0&&total==0:
        (state=='running'||state=='paused')&&total>=1&&total<=256&&processed>=0&&processed<=total);
  }

  static bool validBatchStem(String stem)=>stem.length<=100&&
    RegExp(r'^[A-Za-z0-9][A-Za-z0-9 _-]*').firstMatch(stem)?.end==stem.length&&!stem.endsWith(' ')&&
    !RegExp(r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$',caseSensitive:false).hasMatch(stem);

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
      case 'desktopBatchProgress':
        if(!validBatchProgress(args))throw ArgumentError('Invalid batch taskbar progress');
        return picker.invokeMethod<bool>('batchProgress',args);
      case 'chooseBatchPhotos':
        final selected=await _choose(images,'Photos (PNG, JPEG, BMP, GIF)',multiple:true);
        return selected==null?null:checkedPhotoPaths(selected,max:256);
      case 'renderBatchItem':
        final argsMap=args as Map;
        final paths=checkedPhotoPaths([argsMap['source']],max:1);
        final folder=argsMap['folder'];
        if(folder is! String||folder.isEmpty)throw ArgumentError('Invalid output folder');
        final requestId=argsMap['requestId'];
        if(requestId is! String||requestId.isEmpty||requestId.length>128)throw ArgumentError('Invalid batch request ID');
        final stem=argsMap['outputStem'];
        if(stem!=null&&(stem is! String||!validBatchStem(stem)))throw ArgumentError('Invalid batch output name');
        final result=await request('renderBatchItem',{'batchRecipe':argsMap['recipe'],'batchRequestId':requestId,
          if(stem!=null)'batchStem':stem},paths:[paths.single,folder]);
        if(result is String&&result.isNotEmpty)lastExportPath=result;
        return result;
      case 'chooseFolder':
        return _folder();
      case 'chooseImageFolder':
        final folder=await _folder(importing:true);
        return folder==null?null:folderImages(folder);
      case 'exportDefault':
        final preferences=filePreferences;
        if(preferences.folder.isEmpty)throw StateError('Choose a default export folder first');
        final result=await request('exportUnique',preferences.fileName(DateTime.now()),paths:[preferences.folder]);
        if(result is String&&result.isNotEmpty){lastExportPath=result;await _recordRecent(result);return true;}
        return false;
      case 'pastePhoto':
        final bytes=await picker.invokeMethod<Uint8List>('readClipboardImage');
        if(bytes==null)return false;
        if(bytes.isEmpty||bytes.length>64*1024*1024)throw ArgumentError('Invalid clipboard photo');
        return request('pickClipboard',bytes);
      case 'copyRenderedImage':
        final bytes=await request('copyImage',null);
        if(bytes is! Uint8List||bytes.isEmpty)return false;
        return picker.invokeMethod<bool>('writeClipboardImage',bytes);
      case 'recordRecentFile':
        if(args is String)await _recordRecent(args);
        return null;
      case 'pickPaths':
        final paths=checkedPhotoPaths(args,max:1);
        final result=await request('pick',null,paths:paths);
        if(result==true)await _recordRecent(paths.single);
        return result;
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
        selection=_choose(['png'],'PNG file',saveName:filePreferences.fileName(DateTime.now()));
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
      case 'importLookPath':
      case 'importPlusPath':
        final path=args is String?launchDocumentPath([args]):null;
        final look=method=='importLookPath';
        if(path==null||!path.toLowerCase().endsWith(look?'.orlook':'.orlut'))
          throw ArgumentError('Invalid OpenReflection document');
        final result=await request(look?'importLook':'importPlus',null,paths:[path]);
        if(!look&&result==true)await _recordRecent(path);
        return result;
      case 'importLookDocument':
        final paths=await _choose(['orlook'],'OpenReflection look');
        if(paths==null)return null;
        final result=await request('importLook',null,paths:paths);
        return result is String?{'bytes':result,'path':paths.single}:null;
      case 'importLook':
        cancelled=null;
        selection=_choose(['orlook'],'OpenReflection look');
        break;
      case 'exportDiagnostics':
        selection=_choose(['txt'],'Desktop diagnostics',saveName:'OpenReflection-diagnostics.txt');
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
    // ZIP, generic BIN and multi-photo/queue destinations are deliberately
    // excluded: the startup entrypoint cannot reopen those as one document.
    if(result==true&&paths.length==1&&['pick','export','sharePhoto','libraryExport','exportLook','importPlus'].contains(method))
      await _recordRecent(paths.single);
    return result;
  }
}

/// A bounded, session-only event log. No method arguments, output values,
/// raw stderr, paths or exception messages are retained or transmitted.
class DesktopDiagnosticLog extends ValueNotifier<List<DesktopDiagnosticEvent>> {
  static const capacity=128;
  DesktopDiagnosticLog():super(const []);
  void record(String method,Duration elapsed,bool succeeded){
    final safe=RegExp(r'^[A-Za-z][A-Za-z0-9]{0,40}$').hasMatch(method)?method:'request';
    value=List.unmodifiable([DesktopDiagnosticEvent(safe,elapsed,succeeded),
      ...value.take(capacity-1)]);
  }
  int _peak=0,_hits=0,_reads=0,_restarts=0,_queueMax=0,_samples=0,_queueTotal=0;
  void sample(Map data){
    int number(String key)=>data[key] is int?data[key] as int:0;
    final heap=number('heapMiB'),queue=number('queueMs');
    if(heap>_peak)_peak=heap;
    if(queue>_queueMax)_queueMax=queue;
    _samples++;_queueTotal+=queue;
    _hits=number('cacheHits');_reads=number('cacheReads');
  }
  void stderrChunk(List<int> bytes){
    // Classify a bounded prefix only. No free-form message reaches the log.
    final text=utf8.decode(bytes.take(4096).toList(),allowMalformed:true);
    record(text.contains('OutOfMemoryError')?'rendererMemory':
      text.contains('IOException')?'rendererIO':'rendererStderr',Duration.zero,false);
  }
  void restarted(){_restarts++;}
  String get exportReport=>[
    'Sampled peak Java heap (MiB): $_peak',
    'Queue mean / max (ms): ${_samples==0?0:_queueTotal~/_samples} / $_queueMax',
    'Artwork cache hits / reads: $_hits / $_reads',
    'Renderer restarts: $_restarts',report,
  ].join('\n');
  void clear(){
    _peak=_hits=_reads=_restarts=_queueMax=_samples=_queueTotal=0;
    value=const [];
  }
  String get report=>value.map((event)=>event.line).join('\n');
}
class DesktopDiagnosticEvent {
  final String method;
  final Duration elapsed;
  final bool succeeded;
  const DesktopDiagnosticEvent(this.method,this.elapsed,this.succeeded);
  String get line=>'$method · ${elapsed.inMilliseconds} ms · ${succeeded?"OK":"Error"}';
}

Duration desktopRequestLimit(String method){
  if(const {'workspaceRestore','workspaceSave','batchZip','libraryExport','renderBatchItem','photosPaths'}.contains(method)){
    return const Duration(minutes:30);
  }
  if(const {'render','scorePreviewBatch','draft','openProject'}.contains(method)){
    return const Duration(minutes:5);
  }
  return const Duration(minutes:3);
}

/// Retained Flutter drafts can outlive a Java process. Never pass a handle
/// from a previous generation to the new process, even for pruning.
class CollageHandles {
  int _next=0;
  final _ids=<int,int>{};
  int register(int nativeId){_ids[++_next]=nativeId;return _next;}
  void reset()=>_ids.clear();
  bool valid(int handle)=>_ids.containsKey(handle);
  int resolve(int handle)=>_ids[handle]??(throw StateError('Select this photo again after renderer recovery.'));
  List<int> keep(Iterable handles){
    final retained=handles.toSet();
    _ids.removeWhere((k,v)=>!retained.contains(k));
    return [for(final h in retained)if(_ids.containsKey(h))_ids[h]!];
  }
}

class DesktopWorker {
  DesktopWorker._():_launch=_launchBundled;
  // The real bridge uses the bundled process; tests exercise the identical
  // request/response lifecycle with a controlled process transport.
  DesktopWorker.forTesting(this._launch,{Duration? deadline}){_testLimit=deadline;}
  Duration? _testLimit;
  final _cancelling=<int>{};
  static final instance=DesktopWorker._();
  final Future<Process> Function() _launch;
  final diagnostics=DesktopDiagnosticLog();
  Process? _process;
  Future<Process>? _starting;
  final _waiting=<int,Completer<Object?>>{};
  final _binaryWaiting=<int>{};
  int _serial=0;
  bool _closed=false,_recovering=false;
  final _handles=CollageHandles();
  bool hasPhoto(int id)=>_handles.valid(id);
  final _active=<int>{};
  final _deadlines=<int,Timer>{},_probes=<int,Timer>{};
  final slow=ValueNotifier<int?>(null);
  final cacheProgress=ValueNotifier<double?>(null);
  void interrupt(int id){
    final p=_process;
    if(p!=null&&slow.value==id&&_waiting.containsKey(id)){
      _fail(p,StateError('Renderer interrupted'));
    }
  }
  void _cancelWatch(int id){
    _cancelling.remove(id);
    _deadlines.remove(id)?.cancel();
    _probes.remove(id)?.cancel();
    if(slow.value==id)slow.value=null;
  }
  void _watch(Process process,int id,String method,{bool active=false}){
    _cancelWatch(id);
    final limit=_testLimit??(active?desktopRequestLimit(method):const Duration(minutes:35));
    _deadlines[id]=Timer(limit,(){
      if(identical(process,_process)&&_waiting.containsKey(id)){
        _cancelling.add(id);
        diagnostics.record(active?'executionTimeout':'queueTimeout',limit,false);
        try{
          process.stdin.writeln(jsonEncode({'id':id,'method':'cancelRequest'}));
        }catch(e){_fail(process,e);return;}
        _deadlines[id]=Timer(const Duration(seconds:15),(){
          if(identical(process,_process)&&_waiting.containsKey(id)){
            _fail(process,TimeoutException('Renderer timed out during $method'));
          }
        });
      }
    });
    if(active&&limit.inMinutes>=30)return;
    _probes[id]=Timer(const Duration(seconds:20),(){
      if(!identical(_process,process)||!_waiting.containsKey(id))return;
      try{
        process.stdin.writeln(jsonEncode({'id':id,'method':'rendererPing'}));
        _probes[id]=Timer(const Duration(seconds:10),(){
          if(identical(_process,process)&&_waiting.containsKey(id))slow.value=id;
        });
      }catch(e){_fail(process,e);}
    });
  }
  final stopped=ValueNotifier<bool>(false);
  Future<List?> recover(String project)async{
    if(!_closed||_recovering)throw StateError('Renderer recovery unavailable');
    _recovering=true;_closed=false;
    try{
      await _request('catalog',null);
      await _request('settings',null);
      List? source;
      if(project.isNotEmpty){
        try{await _request('openProject',project);}
        on PlatformException{await _request('recoverImport',project);}
        final value=await _request('source',null);
        if(value is! List||value.length<5||value[3] is! int||value[4] is! Uint8List){
          throw StateError('Saved photo unavailable');
        }
        source=value;
      }
      if(_closed)throw StateError('Renderer closed during recovery');
      diagnostics.restarted();
      stopped.value=false;
      return source;
    }catch(e){
      final worker=_process;
      if(worker!=null)_fail(worker,e);
      _closed=true;
      rethrow;
    }finally{_recovering=false;}
  }

  static Future<Process> _launchBundled() async {
    final root=File(Platform.resolvedExecutable).parent.path;
    final sep=Platform.pathSeparator;
    final backend='$root${sep}backend';
    final home=Platform.environment['LOCALAPPDATA']??Platform.environment['APPDATA'];
    if(home==null)throw StateError('Windows application data folder unavailable');
    final directory=Directory('$home${sep}OpenReflection');
    return Process.start(
      '$backend${sep}runtime${sep}bin${sep}java.exe',
      ['-Dfile.encoding=UTF-8','-Djava.awt.headless=true','-Xmx1536m','-cp',
       '$backend${sep}openreflection-desktop.jar;$backend${sep}json.jar',
       'org.openreflection.handoff.DesktopHost','--desktop-storage',directory.path,root],
      workingDirectory:backend);
  }

  Future<Process> _start() async {
    final process=await _launch();
    _process=process;
    try{
      process.stdin.encoding=utf8;
      final frames=DesktopPreviewFrames();
      process.stdout.listen(
      (chunk){
        if(!identical(_process,process))return;
        try {
          for(final data in frames.add(chunk)){
          final pending=_waiting[data['id']];
          if(pending==null)continue;
          final id=data['id'] as int;
          if(data['started'] is String){
            diagnostics.sample(data);
            _active.add(id);
            if(!_cancelling.contains(id))_watch(process,id,data['started'] as String,active:true);
            continue;
          }
          if(data['cacheBuckets'] is int){
            cacheProgress.value=(data['cacheBuckets'] as int).clamp(0,256)/256;
            continue;
          }
          if(data['alive']==true){
            _probes.remove(id)?.cancel();
            if(_active.contains(id))slow.value=id;
            continue;
          }
          final cancelled=_cancelling.contains(id);
          _active.remove(id);
          _cancelWatch(id);
          if(data.containsKey('binaryPreview')&&!_binaryWaiting.contains(data['id']))
            throw const FormatException('Unrequested binary preview');
          if(cancelled&&data['result']==null){
            pending.completeError(TimeoutException('Renderer request cancelled'));
          }else if(data.containsKey('error')){
            pending.completeError(PlatformException(code:'desktop',message:data['error'].toString()));
          }else{
            final value=data['result'];
              pending.complete(data.containsKey('binaryPreview')&&value is Map&&value['rawImage']==true?
                  value['bytes']:DesktopWireCodec.decode(value));
          }
          _waiting.remove(data['id']);_binaryWaiting.remove(data['id']);
          }
        }catch(e){_fail(process,e);}
      },onError:(Object error)=>_fail(process,error),onDone:(){
        try{frames.finish();}catch(e){_fail(process,e);return;}
        _fail(process,StateError('Desktop renderer closed its output. Restart OpenReflection.'));
      });
      // An output or input pipe can close before the process exit future
      // resolves. Fail pending work immediately rather than leave a spinner.
      unawaited(process.stdin.done.then<void>((_)=>_fail(process,
        StateError('Desktop renderer closed its input. Restart OpenReflection.')),
        onError:(Object error)=>_fail(process,error)));
      // Drain diagnostics; never mix them into the request stream or expose
      // paths from Java exceptions to remote services.
      process.stderr.listen((bytes){
        if(identical(process,_process))diagnostics.stderrChunk(bytes);
      },onError:(Object _){});
      unawaited(process.exitCode.then<void>((code)=>_fail(process,
        StateError('Desktop renderer exited ($code)')),onError:(Object error)=>_fail(process,error)));
      return process;
    }catch(e){
      _fail(process,e);rethrow;
    }
  }

  Future<Process> _ensureProcess()async{
    if(_closed)throw StateError('Desktop renderer stopped. Restart OpenReflection.');
    if(_process!=null)return _process!;
    final starting=_starting??=_start();
    try{
      final process=await starting;
      // The process can exit immediately after launch but before a queued
      // caller resumes from await. Never enqueue a request on that process.
      if(_closed||!identical(_process,process))
        throw StateError('Desktop renderer stopped. Restart OpenReflection.');
      return process;
    }finally{
      // A spawn failure before any renderer exists is retryable. In contrast
      // _fail() closes a previously running worker and cannot restart it.
      if(identical(_starting,starting))_starting=null;
    }
  }

  void _fail(Process process,Object error){
    if(!identical(_process,process))return;
    _process=null;_starting=null;_closed=true;
    diagnostics.record("rendererStopped",Duration.zero,false);
    // Settle requests even if the already-broken process cannot be killed.
    try{process.kill();}catch(_){}
    for(final request in _waiting.values){request.completeError(error);}
    for(final id in _waiting.keys){_cancelWatch(id);}
    _handles.reset();_active.clear();
    _waiting.clear();_binaryWaiting.clear();
    stopped.value=true;
    // A new renderer would have lost the current source and approved image.
    // Never silently restart midway through an edit.
  }

  Future<Object?> call(String method,Object? args,{List<String>? paths}) async{
    final watch=Stopwatch()..start();
    try{
      if(_recovering)throw StateError('Renderer recovery in progress');
      if(method=='collageCrop'){
        final crop=args as Map;
        args={...crop,'id':_handles.resolve(crop['id'] as int)};
      }else if(method=='collageKeep'){
        args=_handles.keep(args as List);
      }
      final maintaining=method=='clearDesktopDiskCache'||method=='saveDesktopDiskGiB';
      if(maintaining)cacheProgress.value=0;
      final Object? result;
      try{result=await _request(method,args,paths:paths);}
      finally{if(maintaining)cacheProgress.value=null;}
      if(method=='photos'&&result is List){
        for(final row in result){row['id']=_handles.register(row['id'] as int);}
      }
      diagnostics.record(method,watch.elapsed,true);
      return result;
    }catch(_){
      diagnostics.record(method,watch.elapsed,false);
      rethrow;
    }
  }

  Future<Object?> _request(String method,Object? args,{List<String>? paths}) async{
    final process=await _ensureProcess();
    if(_closed||!identical(_process,process))
      throw StateError('Desktop renderer stopped. Restart OpenReflection.');
    final id=++_serial;
    final binary=const {'render','draft','refreshProof','optionPreview','shadowProof','inkProof','collageCrop','libraryProof','copyImage','snapshot','homeOriginal','projectThumb','thumb','desktopThumbnailSource'}.contains(method);
    final payload=args is Uint8List&&args.isNotEmpty&&args.length<=64*1024*1024&&
        const {'design','pickClipboard'}.contains(method)?args:null;
    final line=jsonEncode({'id':id,'method':method,'reportStart':true,
      if(payload!=null)'binaryInput':payload.length else 'args':DesktopWireCodec.encode(args),
      if(binary)'binaryPreview':true,
      if(paths!=null)'paths':paths});
    final result=Completer<Object?>();
    _waiting[id]=result;
    if(binary)_binaryWaiting.add(id);
    try{
      process.stdin.writeln(line);
      if(payload!=null)process.stdin.add(payload);
    }catch(e){
      _waiting.remove(id);_binaryWaiting.remove(id);
      _fail(process,e);
      rethrow;
    }
    _watch(process,id,method);
    return result.future;
  }
}
