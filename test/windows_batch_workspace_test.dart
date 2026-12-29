// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';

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
    expect(await actions.invoke('cancelBatchItem','item-1'),true);
    expect(requests.last['method'],'cancelBatchItem');
    expect(requests.last['args'],'item-1');
    await expectLater(actions.invoke('renderBatchItem',{
      'source':'C:/photos/a.png','folder':'C:/out','recipe':recipe,'requestId':'',
    }),throwsArgumentError);
    WindowsFileActions.lastExportPath=null;
  });
  testWidgets('Windows batch pauses, restores, retries and cancels without losing committed output',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final pending=Completer<String>();
    final pendingCancel=Completer<String?>(),pendingCommit=Completer<String?>();
    final cancelled=<String>[];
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
        case 'chooseBatchPhotos':return ['C:/photos/a.png','C:/photos/b.png','C:/photos/c.png'];
        case 'chooseFolder':return 'C:/out';
        case 'renderBatchItem':
          renders.add(Map.of(call.arguments as Map));
          if(renders.length==1)return pending.future;
          if(renders.length==2)throw PlatformException(code:'missing',message:'Source missing');
          if(renders.length==3)return pendingCancel.future;
          if(renders.length==4)return pendingCommit.future;
          throw StateError('Unexpected batch render');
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
      await tester.tap(find.text('Batch processing').last);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar,'Batch processing'),findsOneWidget);
    }
    await open();
    await tester.tap(find.byKey(const ValueKey('windows-batch-add')));await tester.pumpAndSettle();
    List<String> states()=>app.readDesktopBatchQueue(saved).map((j)=>j.state).toList();
    Finder job(int id)=>find.byKey(ValueKey('windows-batch-job-$id'));
    Finder retry(int id)=>find.descendant(of:job(id),matching:find.text('Queue retry'));
    expect(states(),['Queued','Queued','Queued']);
    await tester.tap(find.text('Start batch'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(renders.length,1);
    expect(find.text('Rendering'),findsOneWidget);
    expect(states().first,'Interrupted');
    await tester.tap(find.text('Pause after current image'));await tester.pump();
    expect(find.text('Pausing after current image'),findsOneWidget);
    pending.complete('C:/out/a-OpenReflection.png');
    await tester.pumpAndSettle();
    expect(renders.length,1);
    expect(states(),['Completed','Paused','Paused']);
    expect(app.readDesktopBatchQueue(saved).first.output,'C:/out/a-OpenReflection.png');
    expect(renders.first['recipe']['zoom'],1.0);
    await tester.pageBack();await tester.pumpAndSettle();
    await open();
    expect(find.text('Paused'),findsNWidgets(2));
    await tester.tap(find.text('Resume batch'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(renders.length,3);
    expect(states(),['Completed','Failed','Interrupted']);
    expect(app.readDesktopBatchQueue(saved)[1].error,contains('Source missing'));
    await tester.tap(find.text('Cancel batch'));await tester.pump();
    expect(cancelled,[renders.last['requestId']]);
    pendingCancel.complete(null);await tester.pumpAndSettle();
    expect(states(),['Completed','Failed','Cancelled']);
    expect(renders.length,3);
    await tester.tap(retry(1));await tester.pumpAndSettle();
    await tester.tap(retry(2));await tester.pumpAndSettle();
    expect(states(),['Completed','Queued','Queued']);
    expect(app.readDesktopBatchQueue(saved)[1].error,isEmpty);
    await tester.tap(find.text('Start batch'));await tester.pump();
    await tester.pump(const Duration(milliseconds:100));
    expect(renders.length,4);
    expect(renders.last['source'],'C:/photos/b.png');
    await tester.tap(find.text('Cancel batch'));await tester.pump();
    expect(cancelled,[renders[2]['requestId'],renders[3]['requestId']]);
    // The native file reservation won the cancellation race; retain its path
    // and cancel the untouched image rather than discarding a committed file.
    pendingCommit.complete('C:/out/b-OpenReflection.png');await tester.pumpAndSettle();
    expect(states(),['Completed','Completed','Cancelled']);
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
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
