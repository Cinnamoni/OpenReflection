// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async{await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final png=onePixelPng();
  const catalogue={
    'Profile':['Default','People'],'Color':['Off','Standard'],'defaultColor':1,
    'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
    'showTour':true,'languageCode':'en',
  };
  late List<MethodCall> calls;
  late String hardware;
  late int? remaining;
  late int failures;
  late Completer<bool>? pending;
  late Completer<int?>? pendingCount;
  void mock({int? count=1,String device='skipper',int fail=0,Completer<bool>? wait,Completer<int?>? countWait,Completer<List<dynamic>>? projectsWait}){
    calls=[];hardware=device;remaining=count;failures=fail;pending=wait;pendingCount=countWait;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return catalogue;
        case 'settings':return {'hardware':hardware,'presets':'{}','defaultProfile':'People','proEdit':true};
        case 'setHardware':hardware=call.arguments as String;return true;
        case 'projects':return projectsWait==null?[]:await projectsWait.future;
        case 'sharedImportCount':return pendingCount==null?remaining:await pendingCount!.future;
        case 'importSharedPhoto':
          if(failures>0){failures--;throw PlatformException(code:'unreadable');}
          return pending==null?true:await pending!.future;
        case 'finishSharedImport':remaining=null;return null;
        case 'importSharedCollage':return [for(int i=0;i<2;i++){'id':i+1,'w':2200,'h':800,'png':png}];
        case 'source':return [11,1800,2400,7];
        case 'draft':return {'texture':22};
        case 'render':return {'texture':33,'thumb':png};
        case 'saveProject':return true;
        case 'releaseSource':return true;
        case 'collageCrop':return png;
        case 'design':return true;
      }
      return null;
    });
  }
  setUp(()=>app.norwegian=false);
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  void size(WidgetTester tester){
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  List<MethodCall> named(String method)=>calls.where((c)=>c.method==method).toList();
  test('Android image shares have one modern target; classic book filters remain',(){
    final xml=File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final target=RegExp(r'<activity android:name="org.openreflection.handoff.ShareImport"[^>]*>.*?</activity>',dotAll:true).firstMatch(xml)!.group(0)!;
    // Two sends may differ only in EXTRA_STREAM. Each needs a fresh editor
    // even when a previous task is still showing its photo.
    expect(target,contains('android:documentLaunchMode="always"'));
    expect(target,contains('android:autoRemoveFromRecents="true"'));
    expect(target,isNot(contains('android:launchMode="singleTask"')));
    expect(RegExp('android:documentLaunchMode="always"').allMatches(xml).length,1);
    expect(target,contains('android.intent.action.SEND'));
    expect(target,contains('android.intent.action.SEND_MULTIPLE'));
    expect(target,contains('android:mimeType="image/*"'));
    expect(target,isNot(contains('android:noHistory="true"')));
    expect(target,isNot(contains('Theme.NoDisplay')));
    expect(target,contains('flutter_deeplinking_enabled'));
    final native=File('android/app/src/main/java/org/openreflection/handoff/ShareImport.java').readAsStringSync();
    expect(native,contains('class ShareImport extends FlutterHome'));
    final create=native.substring(native.indexOf('void onCreate(Bundle state)'));
    expect(create.indexOf('setIntent(editorIntent'),lessThan(create.indexOf('super.onCreate(state)')),
      reason:'Only the sanitized intent may reach Flutter while the original Activity holds the grant');
    expect(RegExp(r'android:name="android.intent.action.SEND"').allMatches(xml).length,1);
    expect(RegExp(r'android:name="android.intent.action.SEND_MULTIPLE"').allMatches(xml).length,1);
    expect(xml,contains('android:name="org.openreflection.handoff.ShareImport\$Editor" android:exported="false"'));
    final classic=RegExp(r'<activity android:name="org.openreflection.handoff.Main"[^>]*>.*?</activity>',dotAll:true).firstMatch(xml)!.group(0)!;
    expect(classic,contains('android.intent.action.VIEW'));
    expect(classic,contains('application/pdf'));
  });
  test('Pending Android share state survives Activity recreation without trusting sender extras',(){
    final host=File('android/app/src/main/java/org/openreflection/handoff/FlutterHome.java').readAsStringSync();
    expect(host,contains('savedInstanceState.containsKey("pendingSharedCount")'));
    expect(host,contains('savedInstanceState.getParcelableArrayList("pendingSharedPhotos")'));
    expect(host,contains('state.putParcelableArrayList("pendingSharedPhotos"'));
    expect(host,contains('state.putInt("pendingSharedCount",sharedCount)'));
    expect(host,contains('if(sharedLaunch&&!shareConsumed)'));
    final native=File('android/app/src/main/java/org/openreflection/handoff/ShareImport.java').readAsStringSync();
    expect(native,contains('setIntent(initial);'));
    expect(native,contains('incomingEditors.addLast(editorIntent'));
    expect(native,contains('void onPostResume()'));
    final delivery=native.substring(native.indexOf('void onNewIntent('),native.indexOf('void onPause()'));
    expect(delivery,contains('dispatchPendingShares();'));
    final resume=native.substring(native.indexOf('void onPostResume()'),native.indexOf('void dispatchPendingShares()'));
    expect(resume,contains('dispatchPendingShares();'));
    expect(native,contains('if(!resumed||isFinishing()||isDestroyed())return;'));
    expect(native,contains('startEditor(this,incomingEditors.removeFirst())'));
    expect(native,contains('state.getParcelableArrayList("queuedSharedEditors")'));
    expect(native,contains('state.putParcelableArrayList("queuedSharedEditors"'));
  });
  testWidgets('Shared image uses current opening profile, renders and saves like Home', (tester)async{
    size(tester);mock();
    app.main();await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
    expect(find.byKey(const ValueKey('startup-flight')),findsNothing);
    expect(named('pick'),isEmpty);
    expect(named('importSharedPhoto').length,1);
    expect(named('source').length,1);
    final values=named('render').last.arguments as Map;
    expect(values['Profile'],1);
    expect(values['Color'],1);
    expect(values['zoom'],1);
    expect(named('finishSharedImport').length,1);
    await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(named('saveProject'),isNotEmpty);
    final saved=named('saveProject').last.arguments as Map;
    expect(saved['epoch'],7);
    expect(jsonDecode(saved['state'])['edit']['Profile'],1);
    expect(named('importSharedPhoto').length,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('A pending share lookup cannot expose Home actions before the automatic import',(tester)async{
    final lookup=Completer<int?>();
    size(tester);mock(countWait:lookup);
    app.main();await tester.pump();await tester.pump(const Duration(milliseconds:400));
    expect(named('sharedImportCount').length,1);
    expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
    expect(find.byKey(const ValueKey('home-choose-photo')),findsNothing);
    expect(named('importSharedPhoto'),isEmpty);
    expect(named('projects'),isEmpty,reason:'Do not queue project I/O before a pending share');
    lookup.complete(1);await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(named('importSharedPhoto').length,1);
    expect(named('finishSharedImport').length,1);
    expect(named('projects').length,1);
    expect(calls.indexWhere((c)=>c.method=='projects'),greaterThan(calls.indexWhere((c)=>c.method=='importSharedPhoto')));
    expect(named('pick'),isEmpty);
    expect(tester.takeException(),isNull);
  });
  testWidgets('A failed share lookup offers Retry instead of exposing Home or losing the share',(tester)async{
    final lookup=Completer<int?>();
    size(tester);mock(countWait:lookup);
    app.main();await tester.pump();await tester.pump(const Duration(milliseconds:400));
    lookup.completeError(PlatformException(code:'temporary'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
    expect(named('finishSharedImport'),isEmpty);
    expect(named('projects'),isEmpty);
    pendingCount=null;
    await tester.tap(find.widgetWithText(FilledButton,'Retry'));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(named('sharedImportCount').length,2);
    expect(named('projects').length,1);
    expect(named('importSharedPhoto').length,1);
    expect(named('finishSharedImport').length,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('A deferred shared decode keeps Home actions disabled without another picker',(tester)async{
    final reply=Completer<bool>();
    size(tester);mock(wait:reply);
    app.main();await tester.pump();
    await tester.pump(const Duration(milliseconds:400));
    expect(named('importSharedPhoto').length,1);
    expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
    expect(find.text('Opening photos…'),findsOneWidget);
    expect(find.byType(CircularProgressIndicator),findsOneWidget);
    expect(named('source'),isEmpty);
    expect(named('pick'),isEmpty);
    expect(named('projects'),isEmpty,reason:'The shared decode has priority over the library');
    reply.complete(true);await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(named('finishSharedImport').length,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('A slow project index does not block the shared image editor',(tester)async{
    final index=Completer<List<dynamic>>();
    size(tester);mock(projectsWait:index);
    app.main();await tester.pumpAndSettle();
    expect(named('importSharedPhoto').length,1);
    expect(named('render'),isNotEmpty);
    expect(named('finishSharedImport').length,1);
    expect(named('projects').length,1);
    expect(find.text('Done'),findsOneWidget);
    index.complete([]);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
  });
  testWidgets('First-ever share waits for frame choice and then enters the editor', (tester)async{
    size(tester);mock(device:'');
    app.main();await tester.pumpAndSettle();
    expect(find.text('Choose your frame'),findsOneWidget);
    expect(named('importSharedPhoto'),isEmpty);
    await tester.tap(find.text('Skipper · 13.3″'));await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(named('setHardware').length,1);
    expect(named('importSharedPhoto').length,1);
    expect(named('pick'),isEmpty);
    expect(tester.takeException(),isNull);
  });
  testWidgets('A temporarily unreadable share can retry without choosing again',(tester)async{
    size(tester);mock(fail:1);
    app.main();await tester.pumpAndSettle();
    expect(find.widgetWithText(AlertDialog,'Could not open photo'),findsOneWidget);
    expect(named('render'),isEmpty);
    expect(named('finishSharedImport'),isEmpty);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(named('importSharedPhoto').length,2);
    expect(named('pick'),isEmpty);
    expect(named('finishSharedImport').length,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Cancel unreadable share leaves the ordinary Home and no project',(tester)async{
    size(tester);mock(fail:1);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(named('render'),isEmpty);
    expect(named('saveProject'),isEmpty);
    expect(named('finishSharedImport').length,1);
    expect(tester.takeException(),isNull);
  });
  for(final count in [0,13]){
    testWidgets('Invalid share count $count does not decode or create projects',(tester)async{
      size(tester);mock(count:count);
      app.main();await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
      expect(named('render'),isEmpty);
      expect(named('importSharedPhoto'),isEmpty);
      expect(named('importSharedCollage'),isEmpty);
      expect(named('finishSharedImport').length,1);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Multiple shared photos open the current collage directly',(tester)async{
    size(tester);mock(count:2);
    await tester.runAsync(()async{app.main();});
    await tester.pump();
    Future<void> waitFor(bool Function() done)async{
      for(int i=0;i<150&&!done();i++){
        await tester.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:15));});
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(done(),true);
    }
    await waitFor(()=>find.text('Open in editor').evaluate().isNotEmpty);
    expect(find.widgetWithText(AppBar,'Collage'),findsOneWidget);
    expect(named('photos'),isEmpty);
    expect(named('finishSharedImport'),isEmpty);
    await tester.runAsync(()async{await tester.tap(find.text('Open in editor'));});
    await waitFor(()=>named('render').isNotEmpty&&named('finishSharedImport').isNotEmpty&&find.text('Done').evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(named('collageCrop').length,2);
    expect(named('design').length,1);
    expect(named('finishSharedImport').length,1);
    expect((named('render').last.arguments as Map)['Profile'],1);
    expect(tester.takeException(),isNull);
  });
}
