// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final small in [const Size(480,320),const Size(320,240)])
  testWidgets('Windows batch workspace stays usable in a magnified short window ($small)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const longName='Artwork A — winter landscape, final version.png';
    const folder='C:/out/Finished photographs/Winter collection';
    String? saved;final held=Completer<String?>();final renders=<Map>[],cancelled=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'desktopBatchQueue':return saved;
        case 'saveDesktopBatchQueue':saved=call.arguments as String;return true;
        case 'chooseBatchPhotos':return ['C:/photos/$longName','C:/photos/Artwork B.png'];
        case 'chooseFolder':return folder;
        case 'desktopBatchProgress':return true;
        case 'renderBatchItem':renders.add(Map.of(call.arguments as Map));return held.future;
        case 'cancelBatchItem':cancelled.add(call.arguments as String);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last,'Batch processing');await tester.pumpAndSettle();
    await tester.tap(find.text('Batch processing').last);await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar,'Batch processing'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('windows-batch-add')));await tester.pumpAndSettle();
    expect(app.readDesktopBatchQueue(saved).map((j)=>j.state),['Queued','Queued']);
    final toolbar=find.byKey(const ValueKey('windows-batch-toolbar'));
    final status=find.byKey(const ValueKey('windows-batch-status'));
    expect(tester.getRect(toolbar).right,lessThanOrEqualTo(tester.getRect(status).left),
      reason:'A wide desktop queue keeps its summary separate from command buttons.');
    final firstJob=find.byKey(const ValueKey('windows-batch-job-0'));
    expect(tester.widget<ListTile>(firstJob).dense,isTrue);
    final jobName=find.byKey(const ValueKey('windows-batch-name-0'));
    final jobDestination=find.byKey(const ValueKey('windows-batch-destination-0'));
    expect(tester.widget<Text>(jobName).maxLines,1);
    expect(tester.widget<Text>(jobDestination).maxLines,1);
    expect(find.descendant(of:firstJob,matching:find.byTooltip(folder)),findsOneWidget);
    final addContext=tester.element(find.byKey(const ValueKey('windows-batch-add')));
    expect(FilledButtonTheme.of(addContext).style!.minimumSize!.resolve({})!.height,38);
    final rtl=small.width==320;
    if(rtl)app.selectAppLanguage('ar');
    tester.view.physicalSize=small;tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(toolbar)),rtl?TextDirection.rtl:TextDirection.ltr);
    expect(tester.getRect(status).top,greaterThanOrEqualTo(tester.getRect(toolbar).bottom),
      reason:'Magnified short windows stack the summary without trapping commands.');
    expect(tester.takeException(),isNull,reason:'Batch controls and jobs must fit or scroll');
    Finder scroll()=>find.byType(Scrollable).first;
    Future<void> tap(Finder item,{bool settle=true})async{
      if(item.evaluate().isEmpty)await tester.scrollUntilVisible(item,80,scrollable:scroll(),maxScrolls:40);
      await tester.ensureVisible(item);await tester.pump();
      expect(item.hitTestable(),findsOneWidget);await tester.tap(item);await tester.pump();
      if(settle)await tester.pumpAndSettle();
    }
    await tap(find.text(app.tr('Start batch')),settle:false);
    expect(renders.length,1);expect(tester.takeException(),isNull);
    await tap(find.text(app.tr('Cancel batch')),settle:false);
    expect(cancelled,[renders.single['requestId']]);
    held.complete(null);await tester.pumpAndSettle();
    expect(app.readDesktopBatchQueue(saved).map((j)=>j.state),['Cancelled','Cancelled']);
    final first=find.byKey(const ValueKey('windows-batch-job-0'));
    if(first.evaluate().isEmpty)await tester.scrollUntilVisible(first,80,scrollable:scroll(),maxScrolls:40);
    await Scrollable.ensureVisible(tester.element(first),alignment:.5);await tester.pumpAndSettle();
    expect(first.hitTestable(),findsOneWidget);expect(tester.takeException(),isNull);
    expect(tester.widget<Text>(jobName).data,longName);
    expect(tester.widget<Text>(jobName).maxLines,isNull);
    expect(tester.widget<Text>(jobDestination).data,folder);
    expect(tester.widget<Text>(jobDestination).maxLines,isNull);
    expect(tester.getSize(jobName).height,greaterThan(40),reason:'The filename wraps instead of being clipped to one large-text line');
    await Scrollable.ensureVisible(tester.element(jobName),alignment:.5);await tester.pumpAndSettle();
    expect(jobName.hitTestable(),findsOneWidget);
    expect(renders.single['source'],'C:/photos/$longName');
    expect(renders.single['folder'],folder);
    final retry=find.descendant(of:first,matching:find.text(app.tr('Queue retry')));
    await tap(retry);
    expect(app.readDesktopBatchQueue(saved).map((j)=>j.state),['Queued','Cancelled']);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
    app.selectAppLanguage('en');
  });
}
