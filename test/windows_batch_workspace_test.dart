// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'package:openreflection_flutter/desktop_notifications.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('batch queue roundtrip never treats interrupted work as complete',(){
    final job=app.DesktopBatchJob('a.png','output','catalog',{'Saturation':100},state:'Rendering');
    final saved=app.encodeDesktopBatchQueue([job]);
    final row=app.readDesktopBatchQueue(saved).single;
    expect(row.state,'Interrupted');
    expect(row.recipe,{'Saturation':100});
    expect(row.output,isEmpty);
    expect(()=>app.readDesktopBatchQueue('{"version":2,"jobs":[]}'),throwsFormatException);
  });
  test('remaining batch time uses measured successes and elapsed active work',(){
    expect(app.desktopBatchRemainingMs([],3,active:true,activeElapsedMs:100),isNull);
    expect(app.desktopBatchRemainingMs([4000,6000],2),10000);
    expect(app.desktopBatchRemainingMs([4000,6000],2,active:true,activeElapsedMs:1000),14000);
    expect(app.desktopBatchRemainingMs([4000,6000],2,active:true,activeElapsedMs:8000),10000);
    expect(app.desktopBatchEta(1),'00:01');
    expect(app.desktopBatchEta(61000),'01:01');
    expect(app.desktopBatchEta(3661000),'1:01:01');
  });
  test('batch taskbar payload validation and native dispatch do not invoke the renderer',()async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<MethodCall>[];
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      calls.add(call);return false; // optional Shell unavailable
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    final actions=WindowsFileActions((method,args,{paths})async=>throw StateError('Unexpected renderer request'));
    const progress={'state':'running','processed':1,'total':3};
    expect(await actions.invoke('desktopBatchProgress',progress),false);
    expect(calls.single.method,'batchProgress');expect(calls.single.arguments,progress);
    for(final bad in [
      {'state':'running','processed':4,'total':3},
      {'state':'paused','processed':0,'total':0},
      {'state':'clear','processed':1,'total':0},
      {'state':'unknown','processed':0,'total':1},
      {'state':'running','processed':0,'total':257},
    ])await expectLater(actions.invoke('desktopBatchProgress',bad),throwsArgumentError);
    expect(calls.length,1);
    expect(await actions.invoke('desktopBatchProgress',{'state':'clear','processed':0,'total':0}),false);
    expect(calls.last.arguments,{'state':'clear','processed':0,'total':0});
  });
  test('batch notifications use only a supported locale and a boolean error flag',()async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<MethodCall>[];
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      calls.add(call);return 'blocked';
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    addTearDown(()=>DesktopNotifications.restore(()async=>false));
    await DesktopNotifications.restore(()async=>false);
    expect(await DesktopNotifications.batchCompleted('en',hadErrors:false),DesktopNotificationStatus.disabled);
    expect(calls,isEmpty);
    await DesktopNotifications.save(true,(_)async=>true);
    expect(await DesktopNotifications.batchCompleted('C:/private/photo.png',hadErrors:true),
      DesktopNotificationStatus.blocked);
    expect(calls.single.method,'notifyBatchComplete');
    expect(calls.single.arguments,{'language':'en','hadErrors':true});
    await DesktopNotifications.batchCompleted('nb',hadErrors:false);
    expect(calls.last.arguments,{'language':'nb','hadErrors':false});
  });
  test('batch names and presets persist with stable indices and reject unsafe data',(){
    expect(app.DesktopBatchNames.resolve('[source]-[index]',r'C:\Photos\My photo.png',7),'My-photo-007');
    for(final pattern in ['../[source]','CON','a/thing','a.','bad\n','[unknown]','final ']){
      expect(app.DesktopBatchNames.resolve(pattern,'a.png',1),isNull,reason:pattern);
    }
    final job=app.DesktopBatchJob('C:/photos/a.png','C:/out','id',{'Profile':1},
      namePattern:'selection-[index]',nameIndex:12,state:'Paused');
    final preset=app.DesktopBatchPreset('My output','C:/out','id',{'Profile':1},'[source]-[index]');
    final json=app.encodeDesktopBatchQueue([job],presets:[preset]);
    final restored=app.readDesktopBatchQueue(json).single;
    expect(restored.outputStem,'selection-012');
    expect(restored.source,job.source);expect(restored.state,'Paused');
    expect(restored.copyWith(state:'Queued').outputStem,'selection-012');
    final saved=app.readDesktopBatchPresets(json).single;
    expect(saved.name,preset.name);expect(saved.recipe,preset.recipe);
    expect(saved.folder,preset.folder);expect(saved.namePattern,preset.namePattern);
    expect(app.readDesktopBatchPresets(app.encodeDesktopBatchQueue([job])),isEmpty);
    expect(()=>app.readDesktopBatchPresets(app.encodeDesktopBatchQueue([job],presets:[preset,preset])),
      throwsFormatException);
  });
  test('Windows batch dispatch carries a bounded request ID separately from the recipe',()async{
    final requests=<Map>[];
    final actions=WindowsFileActions((method,args,{paths})async{
      requests.add({'method':method,'args':args,'paths':paths});
      return method=='renderBatchItem'?'C:/out/photo.png':true;
    });
    const recipe={'Profile':1};
    expect(await actions.invoke('renderBatchItem',{
      'source':'C:/photos/a.png','folder':'C:/out','recipe':recipe,'requestId':'item-1',
    }),'C:/out/photo.png');
    expect(requests.single['args'],{'batchRecipe':recipe,'batchRequestId':'item-1'});
    expect(requests.single['paths'],['C:/photos/a.png','C:/out']);
    expect(await actions.invoke('renderBatchItem',{
      'source':'C:/photos/a.png','folder':'C:/out','recipe':recipe,'requestId':'item-2','outputStem':'Photo-002',
    }),'C:/out/photo.png');
    expect(requests.last['args']['batchStem'],'Photo-002');
    await expectLater(actions.invoke('renderBatchItem',{
      'source':'C:/photos/a.png','folder':'C:/out','recipe':recipe,'requestId':'item-3','outputStem':'../bad',
    }),throwsArgumentError);
    expect(await actions.invoke('cancelBatchItem','item-1'),true);
    expect(requests.last['method'],'cancelBatchItem');
    expect(requests.last['args'],'item-1');
    await expectLater(actions.invoke('renderBatchItem',{
      'source':'C:/photos/a.png','folder':'C:/out','recipe':recipe,'requestId':'',
    }),throwsArgumentError);
    WindowsFileActions.lastExportPath=null;
  });
  for(final motion in ['Full','Off'])testWidgets('Folder import waits for confirmation exit before native destination ($motion)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final sources=List.generate(13,(i)=>'C:/photos/photo-$i.png');
    String? saved,picked;
    int folders=0,writes=0,renders=0;
    bool exited=false,overlap=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':motion};
        case 'projects':case 'list':return [];
        case 'chooseImageFolder':return sources;
        case 'desktopBatchQueue':return saved;
        case 'chooseFolder':folders++;overlap=overlap||!exited;return picked;
        case 'saveDesktopBatchQueue':saved=call.arguments as String;writes++;return true;
        case 'renderBatchItem':renders++;return null;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    final photoCount=find.byKey(const ValueKey('windows-folder-import-count'));
    final instruction=find.byKey(const ValueKey('windows-folder-import-instruction'));
    Future<void> summary()async{
      expect(tester.widget<Text>(photoCount).data,'13 ${app.tr("Photos")}');
      expect(tester.widget<Text>(instruction).data,app.tr('Choose an output folder to add these photos to the batch queue.'));
      expect(tester.widget<Text>(photoCount).style!.fontSize,greaterThan(tester.widget<Text>(instruction).style!.fontSize!));
      await tester.ensureVisible(photoCount);await tester.pumpAndSettle();
      final countRect=tester.getRect(photoCount),instructionRect=tester.getRect(instruction);
      expect(countRect.left,instructionRect.left);expect(countRect.right,instructionRect.right);
      expect(instructionRect.top-countRect.bottom,greaterThanOrEqualTo(8));
      expect(photoCount.hitTestable(),findsOneWidget);
      await tester.ensureVisible(instruction);await tester.pumpAndSettle();
      expect(instruction.hitTestable(),findsOneWidget);
    }
    Future<void> enter()async{
      exited=false;
      await tester.tap(find.widgetWithText(SubmenuButton,app.tr('File')));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton,app.tr('Import image folder')));await tester.pumpAndSettle();
      expect(dialog,findsOneWidget);
      await summary();
      final route=ModalRoute.of(tester.element(dialog))!;
      route.completed.then((_)=>exited=true);
      if(motion=='Full')expect(route.transitionDuration,greaterThan(Duration.zero));
    }
    Future<void> leave()async{await tester.pageBack();await tester.pumpAndSettle();}
    await enter();
    // The conservative/default action is Cancel, including keyboard activation.
    final cancel=find.widgetWithText(TextButton,'Cancel');
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
    expect(exited,isTrue);expect(folders,0);expect(writes,0);
    await leave();
    await enter();
    await tester.tap(find.widgetWithText(FilledButton,'Choose folder'));await tester.pump();
    if(motion=='Full')expect(folders,0,reason:'Destination picker must wait for exit animation');
    await tester.pumpAndSettle();
    expect(exited,isTrue);expect(folders,1);expect(overlap,isFalse);expect(writes,0);
    await leave();
    picked='D:/exports';
    if(motion=='Off'){app.selectAppLanguage('ar');addTearDown(()=>app.selectAppLanguage('en'));await tester.pumpAndSettle();}
    await enter();
    tester.view.physicalSize=const Size(640,320);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await summary();
    final choose=find.widgetWithText(FilledButton,app.tr('Choose folder'));
    expect(Directionality.of(tester.element(choose)),motion=='Off'?TextDirection.rtl:TextDirection.ltr);
    await tester.ensureVisible(choose);await tester.pumpAndSettle();
    expect(choose.hitTestable(),findsOneWidget);
    final bounds=tester.getRect(choose);
    expect(bounds.top,greaterThanOrEqualTo(0));
    expect(bounds.bottom,lessThanOrEqualTo(320));
    expect(tester.takeException(),isNull);
    await tester.tap(choose);await tester.pumpAndSettle();
    tester.platformDispatcher.textScaleFactorTestValue=1;
    tester.view.physicalSize=const Size(1280,800);
    await tester.pumpAndSettle();
    expect(exited,isTrue);expect(folders,2);expect(overlap,isFalse);expect(writes,1);
    final rows=app.readDesktopBatchQueue(saved);
    expect(rows.map((job)=>job.source),sources);
    expect(rows.every((job)=>job.folder==picked&&job.state=='Queued'),isTrue);
    expect(renders,0);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  for(final lang in ['en','ar'])
  for(final motion in ['Full','Off','Reduced'])testWidgets('Batch rename preview is aligned, readable and explicit ($lang, $motion)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:motion=='Reduced');
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(()=>app.selectAppLanguage('en'));
    final sources=['C:/photos/a.png','C:/photos/done.png','C:/photos/long-photo-name-for-the-preview.png',
      'C:/photos/c.png','C:/photos/d.png'];
    var saved=app.encodeDesktopBatchQueue([
      for(int i=0;i<sources.length;i++)app.DesktopBatchJob(sources[i],'D:/exports','catalog',{'Profile':1},
        state:i==1?'Completed':'Queued',output:i==1?'D:/exports/done.png':''),
    ]);
    final original=saved;
    int writes=0,renders=0;
    bool exited=false,overlap=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':lang,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':motion=='Off'?'Off':'Full'};
        case 'projects':case 'list':return [];
        case 'desktopBatchQueue':return saved;
        case 'saveDesktopBatchQueue':saved=call.arguments as String;writes++;overlap=overlap||!exited;return true;
        case 'renderBatchItem':renders++;return null;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),app.tr('Batch processing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-palette-batchWorkspace')));await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar,app.tr('Batch processing')),findsOneWidget);
    expect(tester.getRect(find.widgetWithText(AppBar,app.tr('Batch processing'))).height,greaterThanOrEqualTo(48));
    final dialog=find.widgetWithText(AlertDialog,app.tr('Batch rename'));
    final pattern=find.byKey(const ValueKey('windows-batch-name-pattern'));
    final panel=find.byKey(const ValueKey('windows-batch-name-preview-panel'));
    Finder preview(int i)=>find.byKey(ValueKey('windows-batch-name-preview-$i'));
    Finder action(Type type,String label)=>find.descendant(of:dialog,matching:find.widgetWithText(type,app.tr(label)));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> open()async{
      exited=false;
      await tap(find.text(app.tr('Batch rename')));expect(dialog,findsOneWidget);
      final route=ModalRoute.of(tester.element(dialog))!;
      expect(route.transitionDuration,motion=='Full'?greaterThan(Duration.zero):Duration.zero);
      route.completed.then((_)=>exited=true);
    }
    await open();
    expect(tester.getRect(panel).left,closeTo(tester.getRect(pattern).left,1));
    expect(tester.getRect(panel).right,closeTo(tester.getRect(pattern).right,1));
    expect(preview(0),findsOneWidget);expect(preview(1),findsNothing);
    expect(preview(2),findsOneWidget);expect(preview(3),findsOneWidget);expect(preview(4),findsNothing);
    expect(tester.widget<SelectableText>(preview(2)).textDirection,TextDirection.ltr);
    await tester.enterText(pattern,'../unsafe');await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(action(FilledButton,'Apply')).onPressed,isNull);
    await tester.enterText(pattern,'named-[index]-[source]');await tester.pumpAndSettle();
    expect(tester.widget<SelectableText>(preview(2)).data,'named-003-long-photo-name-for-the-preview.png');
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    await tester.ensureVisible(preview(2));await tester.pumpAndSettle();
    expect(preview(2).hitTestable(),findsOneWidget);expect(tester.takeException(),isNull);
    await tap(action(TextButton,'Cancel'));
    expect(saved,original);expect(writes,0);
    tester.view.physicalSize=const Size(1280,850);
    tester.platformDispatcher.clearTextScaleFactorTestValue();await tester.pumpAndSettle();
    await open();await tester.enterText(pattern,'named-[index]-[source]');await tester.pumpAndSettle();
    await tester.tap(action(FilledButton,'Apply'));await tester.pump();
    if(motion=='Full'){
      expect(writes,0,reason:'Queue must remain steady while the rename dialog exits');
      expect(find.byWidgetPredicate((w)=>w is Text&&w.data=='named-001-a.png'),findsNothing,reason:'The underlying queue keeps its old filenames during exit');
      expect(dialog,findsOneWidget);
    }
    await tester.pumpAndSettle();
    expect(exited,isTrue);expect(overlap,isFalse);
    expect(find.byWidgetPredicate((w)=>w is Text&&w.data=='named-001-a.png'),findsOneWidget);
    final rows=app.readDesktopBatchQueue(saved);
    expect(rows.map((job)=>job.source),sources);
    expect(rows[1].state,'Completed');expect(rows[1].output,'D:/exports/done.png');
    expect(rows[1].namePattern,isEmpty);
    expect(rows.where((job)=>job.state=='Queued').map((job)=>job.nameIndex),[1,3,4,5]);
    expect(writes,1);expect(renders,0);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  for(final lang in ['en','ar'])
  for(final motion in ['Full','Off','Reduced'])testWidgets('Export presets show full paths and keep unavailable entries manageable ($lang, $motion)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,850);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:motion=='Reduced');
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(()=>app.selectAppLanguage('en'));
    const folder='D:/exports/2026/very-long-session-name/processed/selected/finished-photos';
    const identity='[["Default","Anime"],["Off","Skipper"],["Profile default","Adaptive"],["Profile default"],null,null]';
    var saved=app.encodeDesktopBatchQueue([
      app.DesktopBatchJob('C:/photos/a.png','D:/old',identity,{'Profile':0}),
      app.DesktopBatchJob('C:/photos/b.png','D:/old',identity,{'Profile':0},
        state:'Completed',output:'D:/old/b.png'),
    ],presets:[
      app.DesktopBatchPreset('Studio export',folder,identity,{'Profile':1},'ready-[index]'),
      app.DesktopBatchPreset('Previous catalogue','D:/archive','old-catalog',{'Profile':0},'archive-[index]'),
    ]);
    final original=saved;
    int writes=0,renders=0;
    bool exited=false,overlap=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':lang,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':motion=='Off'?'Off':'Full'};
        case 'projects':case 'list':return [];
        case 'desktopBatchQueue':return saved;
        case 'saveDesktopBatchQueue':saved=call.arguments as String;writes++;overlap=overlap||!exited;return true;
        case 'renderBatchItem':renders++;return null;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),app.tr('Batch processing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-palette-batchWorkspace')));await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar,app.tr('Batch processing')),findsOneWidget);
    final dialog=find.widgetWithText(AlertDialog,app.tr('Export presets'));
    final list=find.byKey(const ValueKey('windows-batch-preset-list'));
    Finder row(int i)=>find.byKey(ValueKey('windows-batch-preset-row-$i'));
    Finder path(int i)=>find.byKey(ValueKey('windows-batch-preset-folder-$i'));
    Finder inDialog(String label)=>find.descendant(of:dialog,matching:find.text(app.tr(label)));
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
    }
    void watch(Finder modal){
      exited=false;
      final route=ModalRoute.of(tester.element(modal))!;
      expect(route.transitionDuration,motion=='Full'?greaterThan(Duration.zero):Duration.zero);
      route.completed.then((_)=>exited=true);
    }
    Future<void> closeWithChange(Finder action)async{
      final before=saved,count=writes;
      await tester.ensureVisible(action);await tester.pumpAndSettle();
      await tester.tap(action);await tester.pump();
      if(motion=='Full'){
        expect(writes,count,reason:'The underlying batch queue must stay steady while the dialog closes');
        expect(saved,before);
      }
      await tester.pumpAndSettle();expect(exited,isTrue);expect(overlap,isFalse);expect(writes,count+1);
    }
    Future<void> open()async{
      await tap(find.text(app.tr('Export presets')));expect(dialog,findsOneWidget);
      watch(dialog);
    }
    await open();
    expect(tester.getSize(list).width,closeTo(520,1));
    expect(tester.widget<Text>(path(0)).data,folder);
    expect(tester.widget<Text>(path(0)).textDirection,TextDirection.ltr);
    expect(tester.widget<Text>(path(0)).maxLines,isNull);
    expect(tester.widget<ListTile>(row(0)).enabled,isTrue);
    expect(tester.widget<ListTile>(row(1)).enabled,isFalse);
    expect(inDialog('Catalogue changed'),findsOneWidget);
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    await tester.ensureVisible(path(0));await tester.pumpAndSettle();
    expect(path(0).hitTestable(),findsOneWidget);
    expect(tester.getSize(list).width,lessThan(520));
    expect(tester.takeException(),isNull);
    await tap(inDialog('Close'));expect(saved,original);expect(writes,0);
    await open();
    final deletePreset=find.descendant(of:row(1),matching:find.byTooltip(app.tr('Delete preset')));
    final confirmation=find.byKey(const ValueKey('windows-batch-preset-delete-dialog'));
    final cancelDelete=find.byKey(const ValueKey('windows-batch-preset-delete-cancel'));
    final confirmDelete=find.byKey(const ValueKey('windows-batch-preset-delete-confirm'));
    Future<void> openDeletion()async{
      await tap(deletePreset);
      expect(confirmation,findsOneWidget);
      expect(find.descendant(of:confirmation,matching:find.text('Previous catalogue')),findsOneWidget);
      expect(find.descendant(of:confirmation,matching:find.text(app.tr('This cannot be undone.'))),findsOneWidget);
      expect(tester.widget<TextButton>(cancelDelete).autofocus,isTrue);
      final route=ModalRoute.of(tester.element(confirmation))!;
      expect(route.transitionDuration,motion=='Full'?greaterThan(Duration.zero):Duration.zero);
      expect(saved,original);expect(writes,0);
    }
    await openDeletion();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
    expect(confirmation,findsNothing);expect(dialog,findsOneWidget);
    expect(saved,original);expect(writes,0);
    await openDeletion();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    expect(confirmation,findsNothing);expect(dialog,findsOneWidget);
    expect(saved,original);expect(writes,0);
    await openDeletion();
    final ratio=lang=='ar'?2.0:1.25;
    tester.view.devicePixelRatio=ratio;
    tester.view.physicalSize=const Size(440,310)*ratio;
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(confirmation)),lang=='ar'?TextDirection.rtl:TextDirection.ltr);
    await tester.ensureVisible(cancelDelete);await tester.pumpAndSettle();
    expect(cancelDelete.hitTestable(),findsOneWidget);
    await tester.ensureVisible(confirmDelete);await tester.pumpAndSettle();
    final deleteBounds=tester.getRect(confirmDelete);
    expect(deleteBounds.top,greaterThanOrEqualTo(0));
    expect(deleteBounds.bottom,lessThanOrEqualTo(310));
    expect(confirmDelete.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await closeWithChange(confirmDelete);
    expect(confirmation,findsNothing);expect(dialog,findsNothing);
    tester.view.devicePixelRatio=1;
    expect(app.readDesktopBatchPresets(saved).map((p)=>p.name),['Studio export']);
    expect(app.readDesktopBatchQueue(saved).first.folder,'D:/old');
    tester.view.physicalSize=const Size(1280,850);
    tester.platformDispatcher.clearTextScaleFactorTestValue();await tester.pumpAndSettle();
    await open();await closeWithChange(find.descendant(of:row(0),matching:find.text('Studio export')));
    final rows=app.readDesktopBatchQueue(saved);
    expect(rows.first.folder,folder);expect(rows.first.recipe['Profile'],1);
    expect(rows.first.outputStem,'ready-001');
    expect(rows.last.folder,'D:/old');expect(rows.last.output,'D:/old/b.png');
    expect(writes,2);expect(renders,0);expect(tester.takeException(),isNull);
    // The other two batch-job modals follow the same handoff policy.
    Future<void> jobAction(String label)async{
      await tap(find.descendant(of:find.byKey(const ValueKey('windows-batch-job-0')),matching:find.byTooltip(app.tr('Batch job actions'))));
      await tap(find.text(app.tr(label)).last);
    }
    await jobAction('Change profile');
    watch(find.byKey(const ValueKey('windows-form-dialog')));
    await closeWithChange(find.byKey(const ValueKey('windows-batch-profile-0')));
    expect(app.readDesktopBatchQueue(saved).first.recipe['Profile'],0);
    await jobAction('Save export preset');
    watch(find.byKey(const ValueKey('windows-form-dialog')));
    await tester.enterText(find.byKey(const ValueKey('windows-batch-preset-name')),'New export');await tester.pumpAndSettle();
    await closeWithChange(find.widgetWithText(FilledButton,app.tr('Save')));
    expect(app.readDesktopBatchPresets(saved).last.name,'New export');
    expect(app.readDesktopBatchPresets(saved).last.recipe['Profile'],0);
    expect(writes,4);expect(renders,0);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  testWidgets('Windows batch pauses, restores, retries and cancels without losing committed output',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final pending=Completer<String>();
    final pendingCancel=Completer<String?>(),pendingCommit=Completer<String?>(),pendingEta=Completer<String?>();
    final cancelled=<String>[];
    final renders=<Map>[],progress=<Map>[],notifications=<Map>[];
    final notificationStates=<List<String>>[];
    String? saved;
    bool failTerminalSave=false;
    String nativeStatus='submitted';
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method!='notifyBatchComplete')return null;
      notifications.add(Map.of(call.arguments as Map));
      // The last terminal result must already be durably acknowledged.
      notificationStates.add(app.readDesktopBatchQueue(saved).map((j)=>j.state).toList());
      if(nativeStatus=='throw')throw PlatformException(code:'native-unavailable');
      return nativeStatus;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    addTearDown(()=>DesktopNotifications.restore(()async=>false));
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'desktopNotifications':return true;
        case 'desktopBatchQueue':return saved;
        case 'saveDesktopBatchQueue':
          final next=call.arguments as String;
          if(failTerminalSave&&app.readDesktopBatchQueue(next).every((j)=>['Completed','Failed'].contains(j.state)))return false;
          saved=next;return true;
        case 'chooseBatchPhotos':return ['C:/photos/a.png','C:/photos/b.png','C:/photos/c.png'];
        case 'chooseFolder':return 'C:/out';
        case 'desktopBatchProgress':progress.add(Map.of(call.arguments as Map));return progress.length!=2;
        case 'renderBatchItem':
          renders.add(Map.of(call.arguments as Map));
          if(renders.length==1)return pending.future;
          if(renders.length==2)throw PlatformException(code:'missing',message:'Source missing');
          if(renders.length==3)return pendingCancel.future;
          if(renders.length==4)return pendingCommit.future;
          if(renders.length==5)return 'C:/out/new-a.png';
          if(renders.length==6)return pendingEta.future;
          if(renders.length==8)throw PlatformException(code:'export',message:'Export failed');
          return 'C:/out/result-${renders.length}.png';
        case 'cancelBatchItem':cancelled.add(call.arguments as String);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> open()async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last,'Batch processing');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('windows-palette-batchWorkspace')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar,'Batch processing'),findsOneWidget);
    }
    await open();
    await tester.tap(find.byKey(const ValueKey('windows-batch-add')));await tester.pumpAndSettle();
    List<String> states()=>app.readDesktopBatchQueue(saved).map((j)=>j.state).toList();
    Finder job(int id)=>find.byKey(ValueKey('windows-batch-job-$id'));
    Finder retry(int id)=>find.descendant(of:job(id),matching:find.text('Queue retry'));
    expect(states(),['Queued','Queued','Queued']);
    Map status(String state,int processed,int total)=>{'state':state,'processed':processed,'total':total};
    final originalProfiles=app.readDesktopBatchQueue(saved).map((j)=>j.recipe['Profile']).toList();
    Future<void> jobAction(int row,String label)async{
      await tester.tap(find.descendant(of:job(row),matching:find.byTooltip('Batch job actions')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);await tester.pumpAndSettle();
    }
    await jobAction(1,'Change profile');
    final profileForm=find.byKey(const ValueKey('windows-form-dialog'));
    final currentProfile=find.byKey(ValueKey('windows-batch-profile-${originalProfiles[1]!.toInt()}'));
    expect(profileForm,findsOneWidget);
    expect(tester.widget<ListTile>(currentProfile).selected,isTrue);
    expect((tester.widget<ListTile>(currentProfile).leading as SizedBox).child,isA<Icon>());
    final beforeProfileCancel=saved;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(()=>app.selectAppLanguage('en'));
    app.selectAppLanguage('ar');tester.view.physicalSize=const Size(560,390);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(profileForm)),TextDirection.rtl);
    await tester.ensureVisible(currentProfile);await tester.pumpAndSettle();
    expect(currentProfile.hitTestable(),findsOneWidget);
    final cancelProfile=find.descendant(of:profileForm,matching:find.byType(TextButton));
    await tester.ensureVisible(cancelProfile);await tester.pumpAndSettle();
    expect(cancelProfile.hitTestable(),findsOneWidget);
    await tester.tap(cancelProfile);await tester.pumpAndSettle();
    expect(saved,beforeProfileCancel);expect(renders,isEmpty);
    expect(tester.takeException(),isNull);
    app.selectAppLanguage('en');tester.view.physicalSize=const Size(1280,800);
    tester.platformDispatcher.clearTextScaleFactorTestValue();await tester.pumpAndSettle();
    await jobAction(1,'Change profile');
    await tester.tap(find.byKey(const ValueKey('windows-batch-profile-1')));await tester.pumpAndSettle();
    var rows=app.readDesktopBatchQueue(saved);
    expect(rows[0].recipe['Profile'],originalProfiles[0]);
    expect(rows[1].recipe['Profile'],1);
    expect(rows[2].recipe['Profile'],originalProfiles[2]);
    await tester.tap(find.text('Batch rename'));await tester.pumpAndSettle();
    final pattern=find.byKey(const ValueKey('windows-batch-name-pattern'));
    await tester.enterText(pattern,'../unsafe');await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Apply')).onPressed,isNull);
    await tester.enterText(pattern,'named-[index]-[source]');await tester.pumpAndSettle();
    expect(tester.widget<SelectableText>(find.byKey(const ValueKey('windows-batch-name-preview-1'))).data,'named-002-b.png');
    await tester.tap(find.text('Apply'));await tester.pumpAndSettle();
    rows=app.readDesktopBatchQueue(saved);
    expect(rows.map((j)=>j.outputStem),['named-001-a','named-002-b','named-003-c']);
    expect(rows.map((j)=>j.source),['C:/photos/a.png','C:/photos/b.png','C:/photos/c.png']);
    await jobAction(1,'Save export preset');
    final presetForm=find.byKey(const ValueKey('windows-form-dialog'));
    final presetName=find.byKey(const ValueKey('windows-batch-preset-name'));
    final summary=find.byKey(const ValueKey('windows-batch-preset-summary'));
    final summaryFolder=find.byKey(const ValueKey('windows-batch-preset-summary-folder'));
    final summaryPattern=find.byKey(const ValueKey('windows-batch-preset-summary-pattern'));
    expect(presetForm,findsOneWidget);
    expect(tester.getRect(summary).left,closeTo(tester.getRect(presetName).left,1));
    expect(find.descendant(of:summary,matching:find.text('Anime')),findsOneWidget);
    expect(tester.widget<SelectableText>(summaryFolder).data,'C:/out');
    expect(tester.widget<SelectableText>(summaryFolder).textDirection,TextDirection.ltr);
    expect(tester.widget<SelectableText>(summaryPattern).data,'named-[index]-[source]');
    final savePreset=find.descendant(of:presetForm,matching:find.byType(FilledButton));
    expect(tester.widget<FilledButton>(savePreset).onPressed,isNull);
    await tester.enterText(presetName,'Anime export');await tester.pumpAndSettle();
    app.selectAppLanguage('ar');tester.view.physicalSize=const Size(560,390);
    tester.platformDispatcher.textScaleFactorTestValue=2;await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(presetForm)),TextDirection.rtl);
    expect(tester.widget<TextFormField>(presetName).initialValue,'Anime export');
    await tester.ensureVisible(summaryFolder);await tester.pumpAndSettle();
    expect(summaryFolder.hitTestable(),findsOneWidget);
    await tester.ensureVisible(savePreset);await tester.pumpAndSettle();
    expect(savePreset.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.tap(savePreset);await tester.pumpAndSettle();
    app.selectAppLanguage('en');tester.view.physicalSize=const Size(1280,800);
    tester.platformDispatcher.clearTextScaleFactorTestValue();await tester.pumpAndSettle();
    expect(app.readDesktopBatchPresets(saved).single.recipe['Profile'],1);
    await tester.pageBack();await tester.pumpAndSettle();await open();
    await tester.tap(find.text('Export presets'));await tester.pumpAndSettle();
    await tester.tap(find.text('Anime export'));await tester.pumpAndSettle();
    rows=app.readDesktopBatchQueue(saved);
    expect(rows.map((j)=>j.recipe['Profile']),[1,1,1]);
    expect(rows.map((j)=>j.outputStem),['named-001-a','named-002-b','named-003-c']);
    expect(app.readDesktopBatchPresets(saved).single.name,'Anime export');
    await jobAction(2,'Change profile');
    await tester.tap(find.byKey(const ValueKey('windows-batch-profile-0')));await tester.pumpAndSettle();
    expect(app.readDesktopBatchQueue(saved).map((j)=>j.recipe['Profile']),[1,1,0]);
    await tester.tap(find.text('Start batch'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(renders.length,1);
    expect(progress.last,status('running',0,3));
    expect(find.text('Estimating remaining time…'),findsOneWidget);
    expect(renders.first['outputStem'],'named-001-a');
    expect(renders.first['recipe']['Profile'],1);
    expect(find.text('Rendering'),findsOneWidget);
    expect(states().first,'Interrupted');
    await tester.tap(find.text('Pause after current image'));await tester.pump();
    expect(find.text('Pausing after current image'),findsOneWidget);
    pending.complete('C:/out/a-OpenReflection.png');
    await tester.pumpAndSettle();
    expect(renders.length,1);
    expect(states(),['Completed','Paused','Paused']);
    expect(progress,containsAllInOrder([status('running',1,3),status('paused',1,3)]));
    expect(progress.last,status('paused',1,3));
    expect(notifications,isEmpty);
    expect(app.readDesktopBatchQueue(saved).first.output,'C:/out/a-OpenReflection.png');
    expect(renders.first['recipe']['zoom'],1.0);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(progress.last,status('clear',0,0));
    await open();
    expect(find.text('Paused'),findsNWidgets(2));
    await tester.tap(find.text('Resume batch'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(renders.length,3);
    expect(progress,containsAllInOrder([status('running',0,2),status('running',1,2)]));
    expect(progress.last,status('running',1,2));
    expect(renders[1]['recipe']['Profile'],1);
    expect(renders[2]['recipe']['Profile'],0);
    expect(renders[2]['outputStem'],'named-003-c');
    expect(states(),['Completed','Failed','Interrupted']);
    expect(app.readDesktopBatchQueue(saved)[1].error,contains('Source missing'));
    await tester.tap(find.text('Cancel batch'));await tester.pump();
    expect(cancelled,[renders.last['requestId']]);
    pendingCancel.complete(null);await tester.pumpAndSettle();
    expect(states(),['Completed','Failed','Cancelled']);
    expect(progress.last,status('clear',0,0));
    expect(renders.length,3);
    await tester.tap(retry(1));await tester.pumpAndSettle();
    await tester.tap(retry(2));await tester.pumpAndSettle();
    expect(states(),['Completed','Queued','Queued']);
    expect(app.readDesktopBatchQueue(saved)[1].error,isEmpty);
    await tester.tap(find.text('Start batch'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(renders.length,4);
    expect(renders.last['source'],'C:/photos/b.png');
    expect(renders.last['outputStem'],'named-002-b');
    expect(renders.last['recipe']['Profile'],1);
    await tester.tap(find.text('Cancel batch'));await tester.pump();
    expect(cancelled,[renders[2]['requestId'],renders[3]['requestId']]);
    // The native file reservation won the cancellation race; retain its path
    // and cancel the untouched image rather than discarding a committed file.
    pendingCommit.complete('C:/out/b-OpenReflection.png');await tester.pumpAndSettle();
    expect(states(),['Completed','Completed','Cancelled']);
    expect(progress.last,status('clear',0,0));
    expect(app.readDesktopBatchQueue(saved)[1].output,'C:/out/b-OpenReflection.png');
    expect(renders.length,4);
    await tester.pageBack();await tester.pumpAndSettle();
    await open();
    expect(find.text('Completed'),findsNWidgets(2));
    expect(find.byTooltip('Reveal in Explorer'),findsNWidgets(2));
    expect(find.text('Cancelled'),findsOneWidget);
    expect(renders.length,4);
    await tester.tap(retry(2));await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel batch'));await tester.pumpAndSettle();
    expect(states(),['Completed','Completed','Cancelled']);
    expect(renders.length,4);
    expect(app.readDesktopBatchPresets(saved).single.name,'Anime export');
    await tester.tap(find.text('Export presets'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete preset'));await tester.pumpAndSettle();
    expect(app.readDesktopBatchPresets(saved).single.name,'Anime export');
    await tester.tap(find.byKey(const ValueKey('windows-batch-preset-delete-confirm')));await tester.pumpAndSettle();
    expect(app.readDesktopBatchPresets(saved),isEmpty);
    expect(states(),['Completed','Completed','Cancelled']);
    Future<void> clearAll()async{
      final before=states();
      await tester.tap(find.widgetWithText(TextButton,'Clear all'));await tester.pumpAndSettle();
      expect(states(),before);
      await tester.tap(find.widgetWithText(FilledButton,'Clear all'));await tester.pumpAndSettle();
      expect(states(),isEmpty);
    }
    await tester.tap(find.text('Clear completed'));await tester.pumpAndSettle();
    expect(states(),['Cancelled']);
    await clearAll();
    await tester.tap(find.byKey(const ValueKey('windows-batch-add')));await tester.pumpAndSettle();
    await tester.tap(find.text('Start batch'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(renders.length,6);
    expect(progress.last,status('running',1,3));
    expect(find.textContaining('Estimated time remaining:'),findsOneWidget);
    expect(find.text('Estimating remaining time…'),findsNothing);
    await tester.tap(find.text('Cancel batch'));await tester.pump();
    pendingEta.complete(null);await tester.pumpAndSettle();
    expect(states(),['Completed','Cancelled','Cancelled']);
    expect(progress.last,status('clear',0,0));
    expect(find.byKey(const ValueKey('windows-batch-eta')),findsNothing);
    expect(notifications,isEmpty); // no pause or cancellation requests
    Future<void> addAndFinish()async{
      await clearAll();
      await tester.tap(find.byKey(const ValueKey('windows-batch-add')));await tester.pumpAndSettle();
      await tester.tap(find.text('Start batch'));await tester.pumpAndSettle();
    }
    await addAndFinish();
    expect(states(),['Completed','Failed','Completed']);
    expect(notifications,[{'language':'en','hadErrors':true}]);
    expect(find.textContaining('1 Failed'),findsOneWidget);
    // Foreground and unavailable notification services never invalidate a
    // completed queue or suppress the durable row-by-row result.
    nativeStatus='foreground';
    await addAndFinish();
    expect(states(),['Completed','Completed','Completed']);
    expect(notifications.last,{'language':'en','hadErrors':false});
    expect(notifications.length,2);
    nativeStatus='throw';
    await addAndFinish();
    expect(states(),['Completed','Completed','Completed']);
    expect(notifications.length,3);
    await DesktopNotifications.save(false,(_)async=>true);
    await addAndFinish();
    expect(states(),['Completed','Completed','Completed']);
    expect(notifications.length,3);
    await DesktopNotifications.save(true,(_)async=>true);
    // No toast if the final terminal save fails; the stored last image
    // remains interrupted even if native render itself returned success.
    await tester.tap(find.text('Clear completed'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-batch-add')));await tester.pumpAndSettle();
    failTerminalSave=true;
    await tester.tap(find.text('Start batch'));await tester.pumpAndSettle();
    expect(states(),['Completed','Completed','Interrupted']);
    expect(find.textContaining('Could not save batch queue'),findsOneWidget);
    expect(notifications.length,3);
    expect(notificationStates,[['Completed','Failed','Completed'],
      ['Completed','Completed','Completed'],['Completed','Completed','Completed']]);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(progress.last,status('clear',0,0));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });

  testWidgets('An unreadable batch queue cannot be overwritten as an empty queue',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final calls=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'desktopBatchQueue':throw PlatformException(code:'desktop',message:'Batch queue is too large. Existing file retained.');
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last,'Batch processing');await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-palette-batchWorkspace')));await tester.pumpAndSettle();
    expect(find.textContaining('Existing file retained.'),findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('windows-batch-add'))).onPressed,isNull);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Start batch')).onPressed,isNull);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Clear completed')).onPressed,isNull);
    expect(calls.where((c)=>['saveDesktopBatchQueue','chooseBatchPhotos','renderBatchItem'].contains(c)),isEmpty);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar,'Batch processing'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });

}
