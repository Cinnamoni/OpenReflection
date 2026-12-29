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
  test('batch queue roundtrip never treats interrupted work as complete',(){
    final job=app.DesktopBatchJob('a.png','output','catalog',{'Saturation':100},state:'Rendering');
    final saved=app.encodeDesktopBatchQueue([job]);
    final row=app.readDesktopBatchQueue(saved).single;
    expect(row.state,'Interrupted');
    expect(row.recipe,{'Saturation':100});
    expect(row.output,isEmpty);
    expect(()=>app.readDesktopBatchQueue('{"version":2,"jobs":[]}'),throwsFormatException);
  });
  testWidgets('Windows batch workspace persists acknowledged per-image progress',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final pending=Completer<String>();
    final renders=<Map>[];
    String? saved;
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
        case 'chooseBatchPhotos':return ['C:/photos/a.png','C:/photos/b.png'];
        case 'chooseFolder':return 'C:/out';
        case 'renderBatchItem':
          renders.add(Map.of(call.arguments as Map));
          if(renders.length==1)return pending.future;
          throw PlatformException(code:'missing',message:'Source missing');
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
      await tester.tap(find.text('Batch processing').last);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar,'Batch processing'),findsOneWidget);
    }
    await open();
    await tester.tap(find.byKey(const ValueKey('windows-batch-add')));await tester.pumpAndSettle();
    expect(app.readDesktopBatchQueue(saved).map((j)=>j.state),['Queued','Queued']);
    await tester.tap(find.text('Start batch'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(renders.length,1);
    expect(find.text('Rendering'),findsOneWidget);
    expect(app.readDesktopBatchQueue(saved).first.state,'Interrupted');
    pending.complete('C:/out/a-OpenReflection.png');
    await tester.pumpAndSettle();
    expect(renders.length,2);
    final rows=app.readDesktopBatchQueue(saved);
    expect(rows.map((j)=>j.state),['Completed','Failed']);
    expect(rows.first.output,'C:/out/a-OpenReflection.png');
    expect(rows.last.error,contains('Source missing'));
    expect(renders.first['recipe']['zoom'],1.0);
    await tester.pageBack();await tester.pumpAndSettle();
    await open();
    expect(find.text('Completed'),findsOneWidget);
    expect(find.text('Failed'),findsOneWidget);
    expect(renders.length,2);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
