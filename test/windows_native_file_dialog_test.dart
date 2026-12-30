// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> dialogs;
  late List<Map<String,Object?>> work;
  late WindowsFileActions actions;

  setUp((){
    dialogs=[];
    work=[];
    actions=WindowsFileActions((method,args,{paths})async{
      work.add({'method':method,'args':args,'paths':paths});
      return method=='batchZip'?2:true;
    });
  });
  tearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));

  void select(Future<Object?> Function(MethodCall) answer){
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      dialogs.add(call);
      expect(call.method,'choose');
      return answer(call);
    });
  }

  test('Windows import opens one native dialog and passes selected Unicode path to the renderer',()async{
    final chosen=Completer<Object?>();
    select((_)=>chosen.future);
    const photo=r'C:\Users\Example\Pictures\Fjell 写真.jpg';
    final imported=actions.invoke('pick',null);
    await Future<void>.delayed(Duration.zero);
    expect(dialogs.single.arguments,{
      'save':false,'multiple':false,'name':'',
      'description':'Photos (PNG, JPEG, BMP, GIF)',
      'title':'Open file','allFiles':'All files',
      'extensions':['png','jpg','jpeg','bmp','gif'],
    });
    expect(work,isEmpty);
    chosen.complete([photo]);
    expect(await imported,isTrue);
    expect(work,[{'method':'pick','args':null,'paths':[photo]}]);
  });

  test('Windows Recent receives only successful reopenable file operations',()async{
    const photo=r'C:\Photos\Fjell 写真.jpg',png=r'C:\Exports\Proof.png',
      look=r'C:\Styles\Warm.orlook',lut=r'C:\Styles\Warm.orlut',
      bin=r'C:\Styles\Generic.bin',zip=r'C:\Exports\Bundle.zip';
    final recorded=<String>[];
    Object? selected;
    Object? reply=true;
    final bridge=WindowsFileActions((method,args,{paths})async{
      if(reply is Error)throw reply!;return reply;
    },recentFile:(path)async{recorded.add(path);});
    select((_)async=>selected);
    selected=[photo];
    expect(await bridge.invoke('pick',null),true);
    expect(await bridge.invoke('pickPaths',[photo]),true);
    reply=false;
    expect(await bridge.invoke('pick',null),false);
    expect(await bridge.invoke('pickPaths',[photo]),false);
    selected=null;reply=true;
    expect(await bridge.invoke('pick',null),false);
    selected=[png];
    expect(await bridge.invoke('export',true),true);
    selected=[zip];
    expect(await bridge.invoke('libraryExport',[{'id':'a'},{'id':'b'}]),true);
    selected=[lut];
    expect(await bridge.invoke('importPlus',null),true);
    selected=[bin];
    expect(await bridge.invoke('importPlus',null),true);
    expect(await bridge.invoke('importPlusPath',lut),true);
    selected=[look];reply='{"format":"orlook-1"}';
    expect(await bridge.invoke('importLookDocument',null),{'bytes':reply,'path':look});
    expect(await bridge.invoke('importLookPath',look),reply);
    // Both look routes explicitly record only after UI validation and save.
    await bridge.invoke('recordRecentFile',look);
    await bridge.invoke('recordRecentFile',zip);
    await bridge.invoke('recordRecentFile','relative.png');
    reply=StateError('Failed import');
    await expectLater(bridge.invoke('pickPaths',[photo]),throwsStateError);
    expect(recorded,[photo,photo,png,lut,lut,look]);
  });

  test('An unavailable Shell never converts successful imports into failures',()async{
    final bridge=WindowsFileActions((method,args,{paths})async=>true,
      recentFile:(path)async=>throw PlatformException(code:'shell_disabled'));
    expect(await bridge.invoke('pickPaths',[r'C:\Photos\ok.png']),true);
    await bridge.invoke('recordRecentFile',r'C:\Looks\ok.orlook');
  });

  test('Windows cancellation and dialog failure do not invoke the worker; a retry can import',()async{
    int attempt=0;
    select((_)async{
      attempt++;
      if(attempt==1)return null;
      if(attempt==2)throw PlatformException(code:'file_dialog',message:'Picker unavailable');
      return [r'C:\Photos\retry.png'];
    });
    expect(await actions.invoke('pick',null),isFalse);
    await expectLater(actions.invoke('pick',null),throwsA(isA<PlatformException>()));
    expect(work,isEmpty);
    expect(await actions.invoke('pick',null),isTrue);
    expect(dialogs,hasLength(3));
    expect(work.single['paths'],[r'C:\Photos\retry.png']);
  });

  test('Windows collage replacement is single selection while Add is multiple',()async{
    select((call)async=>
      (call.arguments as Map)['multiple']==true
        ?[r'C:\Photos\first.png',r'C:\Photos\second.jpg']
        :[r'C:\Photos\replacement.png']);
    await actions.invoke('photos',false);
    await actions.invoke('photos',true);
    expect(dialogs.map((call)=>(call.arguments as Map)['multiple']),[false,true]);
    expect(work[0],{'method':'photos','args':false,'paths':[r'C:\Photos\replacement.png']});
    expect(work[1],{'method':'photos','args':true,'paths':[r'C:\Photos\first.png',r'C:\Photos\second.jpg']});
  });

  test('Windows batch cancels before touching the renderer and sends both selected inputs and output',()async{
    final recipe={'Color':42,'Strength':100};
    int count=0;
    const a=r'C:\Photos\a.jpg',b=r'C:\Photos\b.png',zip=r'C:\Exports\batch.zip';
    select((call)async{
      count++;
      if(count==1)return null;
      if(count==3)return null;
      return (call.arguments as Map)['save']==true?[zip]:[a,b];
    });
    expect(await actions.invoke('batchZip',recipe),isNull);
    expect(dialogs,hasLength(1));
    expect(await actions.invoke('batchZip',recipe),isNull);
    expect(dialogs,hasLength(3));
    expect(work,isEmpty);
    expect(await actions.invoke('batchZip',recipe),2);
    expect(work.single,{'method':'batchZip','args':recipe,'paths':[a,b,zip]});
    expect((dialogs.last.arguments as Map)['name'],'OpenReflection.zip');
  });

  test('Windows native save and import routes preserve their existing arguments and cancellation values',()async{
    final cases=<String,Map<String,Object?>>{
      'export':{'args':true,'save':true,'ext':['png'],'name':'OpenReflection.png','cancel':false},
      'sharePhoto':{'args':false,'save':true,'ext':['png'],'name':'OpenReflection.png','cancel':false},
      'libraryExport':{'args':[{'id':'one'},{'id':'two'}],'save':true,'ext':['zip'],'name':'OpenReflection.zip','cancel':false},
      'workspaceSave':{'args':['settings'],'save':true,'ext':['zip'],'name':'OpenReflection-workspace.zip','cancel':false},
      'workspaceRestore':{'args':['projects'],'save':false,'ext':['zip'],'name':'','cancel':false},
      'exportCalibrationLut':{'args':'Skipper','save':true,'ext':['bin'],'name':'OpenReflection-calibration.bin','cancel':false},
      'importLook':{'args':null,'save':false,'ext':['orlook'],'name':'','cancel':null},
      'exportLook':{'args':'look','save':true,'ext':['orlook'],'name':'OpenReflection.orlook','cancel':false},
      'importPlus':{'args':null,'save':false,'ext':['orlut','bin'],'name':'','cancel':false},
      'photos':{'args':true,'save':false,'ext':['png','jpg','jpeg','bmp','gif'],'name':'','cancel':null},
    };
    const file=r'C:\Photos\chosen.file';
    for(final entry in cases.entries){
      final details=entry.value;
      select((_)async=>null);
      final previous=work.length;
      expect(await actions.invoke(entry.key,details['args']),details['cancel'],reason:entry.key);
      expect(work,hasLength(previous));
      final options=dialogs.last.arguments as Map;
      expect(options['save'],details['save'],reason:entry.key);
      expect(options['extensions'],details['ext'],reason:entry.key);
      expect(options['name'],details['name'],reason:entry.key);
      select((_)async=>[file]);
      expect(await actions.invoke(entry.key,details['args']),isTrue);
      expect(work.last,{'method':entry.key,'args':details['args'],'paths':[file]});
    }
    final before=dialogs.length;
    await actions.invoke('settings',null);
    expect(dialogs,hasLength(before));
    expect(work.last,{'method':'settings','args':null,'paths':null});
  });
  test('Explorer drop reuses selected photo and collage requests without opening a picker',()async{
    const a=r'C:\Photos\Fjell 写真.JPG',b=r'C:\Photos\second.png';
    select((_)async=>throw StateError('No input picker expected'));
    expect(await actions.invoke('pickPaths',[a]),true);
    expect(await actions.invoke('photosPaths',[a,b]),true);
    expect(work,[
      {'method':'pick','args':null,'paths':[a]},
      {'method':'photos','args':true,'paths':[a,b]},
    ]);
    for(final invalid in [[],[a,b],[r'C:\Photos\bad.zip']]){
      await expectLater(actions.invoke('pickPaths',invalid),throwsArgumentError);
    }
    await expectLater(actions.invoke('photosPaths',List.filled(13,a)),throwsArgumentError);
    expect(work,hasLength(2));
    expect(dialogs,isEmpty);
  });

  test('Dropped batch prompts only for destination and preserves recipe and paths',()async{
    const a=r'C:\Photos\a.png',b=r'C:\Photos\b.jpg',out=r'C:\Exports\batch.zip';
    final args={'recipe':{'Color':42},'paths':[a,b]};
    select((_)async=>null);
    expect(await actions.invoke('batchPaths',args),isNull);
    expect(work,isEmpty);
    select((_)async=>[out]);
    expect(await actions.invoke('batchPaths',args),2);
    expect(dialogs,hasLength(2));
    expect(dialogs.every((call)=>(call.arguments as Map)['save']==true),true);
    expect(work.single,{'method':'batchZip','args':args['recipe'],'paths':[a,b,out]});
    WindowsFileActions.lastExportPath=null;
  });

  test('Clipboard import and export preserve bytes without invoking file dialogs',()async{
    final bytes=Uint8List.fromList([137,80,78,71]);
    Object? clipboard;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='readClipboardImage')return clipboard;
      expect(call.method,'writeClipboardImage');
      expect(call.arguments,bytes);
      clipboard=call.arguments;
      return true;
    });
    final bridge=WindowsFileActions((method,args,{paths})async{
      work.add({'method':method,'args':args,'paths':paths});
      return method=='copyImage'?bytes:true;
    });
    expect(await bridge.invoke('pastePhoto',null),false);
    expect(work,isEmpty);
    expect(await bridge.invoke('copyRenderedImage',null),true);
    expect(await bridge.invoke('pastePhoto',null),true);
    expect(work,[
      {'method':'copyImage','args':null,'paths':null},
      {'method':'pickClipboard','args':bytes,'paths':null},
    ]);
    clipboard=Uint8List(0);
    await expectLater(bridge.invoke('pastePhoto',null),throwsArgumentError);
    expect(work,hasLength(2));
  });
  test('Folder import lists supported top-level photos consistently and never truncates',()async{
    final dir=await Directory.systemTemp.createTemp('openreflection-folder');
    addTearDown(()=>dir.delete(recursive:true));
    for(final name in ['b.png','A.JPG','写真.gif','notes.txt']){
      await File('${dir.path}/$name').writeAsBytes([0]);
    }
    await Directory('${dir.path}/nested').create();
    await File('${dir.path}/nested/nested.png').writeAsBytes([0]);
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      expect(call.method,'chooseFolder');expect(call.arguments,'import');
      return dir.path;
    });
    final selected=await actions.invoke('chooseImageFolder',null) as List;
    expect(selected.map((path)=>File(path).uri.pathSegments.last),['A.JPG','b.png','写真.gif']);
    expect(work,isEmpty);
    for(var i=0;i<10;i++)await File('${dir.path}/more$i.png').writeAsBytes([0]);
    expect(await actions.invoke('chooseImageFolder',null),hasLength(13));
    for(var i=13;i<256;i++)await File('${dir.path}/extra$i.png').create();
    expect(await actions.invoke('chooseImageFolder',null),hasLength(256));
    await File('${dir.path}/overflow.jpg').create();
    await expectLater(actions.invoke('chooseImageFolder',null),throwsArgumentError);
    expect(work,isEmpty);
  });

  test('Windows filename templates validate tokens, separators, and reserved names',(){
    final date=DateTime(2026,1,2,3,4,5);
    const prefs=DesktopFilePreferences(template:'Frame-[date]_[time]');
    expect(prefs.fileName(date),'Frame-2026-01-02_03-04-05.png');
    for(final invalid in ['','../file','A:B','CON','lpt1','Name[unknown]','Trailing ']){
      expect(DesktopFilePreferences.validTemplate(invalid),false,reason:invalid);
    }
    expect(DesktopFilePreferences.fromJson({'folder':42,'template':'CON'}).toJson(),
      const DesktopFilePreferences().toJson());
    expect(DesktopFilePreferences.fromJson(prefs.toJson()).toJson(),prefs.toJson());
  });

  test('Default folder export bypasses picker and remembers actual collision-safe result',()async{
    const folder=r'C:\Exports',result=r'C:\Exports\Frame-2.png';
    WindowsFileActions.filePreferences=const DesktopFilePreferences(folder:folder,template:'Frame');
    addTearDown((){
      WindowsFileActions.filePreferences=const DesktopFilePreferences();
      WindowsFileActions.lastExportPath=null;
    });
    select((_)async=>throw StateError('No picker expected'));
    final bridge=WindowsFileActions((method,args,{paths})async{
      work.add({'method':method,'args':args,'paths':paths});
      return result;
    });
    expect(await bridge.invoke('exportDefault',null),true);
    expect(work.single,{'method':'exportUnique','args':'Frame.png','paths':[folder]});
    expect(WindowsFileActions.lastExportPath,result);
    expect(dialogs,isEmpty);
  });

  test('Reveal uses only the last successful selected export path',()async{
    const output=r'C:\Exports\Fjell.png';
    WindowsFileActions.lastExportPath=null;
    expect(await WindowsFileActions.revealLastExport(),false);
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='choose')return [output];
      expect(call.method,'revealExport');expect(call.arguments,output);
      return true;
    });
    expect(await actions.invoke('export',false),true);
    expect(await WindowsFileActions.revealLastExport(),true);
    expect(await WindowsFileActions.revealExport(''),false);
    expect(await WindowsFileActions.revealExport('bad\u0000path'),false);
    expect(await WindowsFileActions.revealExport(output),true);
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async=>null);
    expect(await actions.invoke('export',false),false);
    expect(WindowsFileActions.lastExportPath,output);
    WindowsFileActions.lastExportPath=null;
  });
}
