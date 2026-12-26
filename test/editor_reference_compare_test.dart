import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('A/B comparison cannot reopen a cleared reference and can retry missing previews',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Uint8List?>();
    Map last={};
    int snapshots=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':
          return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People','Nature'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'inkProof':return png;
        case 'snapshot':
          snapshots++;
          if(snapshots==1)return null;
          if(snapshots==3)return pending.future;
          return png;
        case 'render':
          last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,
            'processing':10,'display':1};
        case 'draft':
          return {'texture':300,'width':300,'resize':'cached','prepared':true,
            'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();

    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    await tap(find.text('Fit'));
    expect(last['fill'],0);
    final compare=find.widgetWithText(AppBar,'Compare');
    // Missing native bytes should leave Pin A available for retry.
    await tap(find.text('Pin A'));
    expect(snapshots,1);
    expect(find.text('Preview unavailable'),findsOneWidget);
    expect(find.text('Pin A'),findsOneWidget);
    await tap(find.text('Pin A'));
    expect(snapshots,2);
    expect(find.text('Clear A'),findsOneWidget);
    await tap(find.text('Fill'));
    expect(last['fill'],1);
    // The native snapshot is delayed. The editor is still usable, including
    // Clear A. Completing the obsolete comparison must not reopen the route.
    await tap(find.text('A/B'));
    expect(snapshots,3);
    expect(compare,findsNothing);
    await tap(find.text('Clear A'));
    final changed=Map.of(last);
    pending.complete(png);
    await tester.pumpAndSettle();
    expect(compare,findsNothing);
    expect(find.text('Pin A'),findsOneWidget);
    expect(last,changed);
    // A fresh comparison still lets the user restore the pinned edit.
    await tap(find.text('Fit'));
    await tap(find.text('Pin A'));
    await tap(find.text('Fill'));
    await tap(find.text('A/B'));
    expect(compare,findsOneWidget);
    await tap(find.byKey(const ValueKey('compare-axis')));
    expect(find.byIcon(Icons.swap_vert),findsOneWidget);
    await tester.drag(find.byIcon(Icons.swap_vert),const Offset(0,45));
    await tester.pumpAndSettle();
    await tap(find.text('Use A'));
    expect(last['fill'],0);
    expect(compare,findsNothing);
    expect(find.text('Pin A'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
