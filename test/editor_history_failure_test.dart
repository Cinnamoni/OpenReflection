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

  testWidgets('History compare handles failed and stale proofs without changing the edit',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Uint8List?>();
    Map last={};
    int comparisons=0;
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
        case 'optionPreview':case 'snapshot':return png;
        case 'inkProof':
          comparisons++;
          if(comparisons==1)throw PlatformException(code:'history-proof',message:'Preview allocation failed');
          if(comparisons==2)return null;
          if(comparisons==3)return pending.future;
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
    await tap(find.text('Fill'));
    expect(last['fill'],1);

    final compare=find.widgetWithText(AppBar,'Compare');
    Future<void> openHistoryCompare()async{
      await tap(find.byTooltip('Tools'));
      await tap(find.text('History'));
      await tap(find.text('1 · Start'));
      await tap(find.text('Compare with current'));
    }

    // Native errors and absent previews must be recoverable, not an uncaught
    // Future exception or a silent return that alters the edit/history.
    final before=Map.of(last);
    await openHistoryCompare();
    expect(comparisons,1);
    expect(find.text('Preview unavailable'),findsOneWidget);
    expect(compare,findsNothing);
    expect(last,before);
    expect(tester.takeException(),isNull);
    await openHistoryCompare();
    expect(comparisons,2);
    expect(find.text('Preview unavailable'),findsOneWidget);
    expect(compare,findsNothing);
    expect(last,before);

    // The menu closes before native proof work finishes. Editing meanwhile
    // must not open a stale comparison against the new editor generation.
    await openHistoryCompare();
    expect(comparisons,3);
    expect(compare,findsNothing);
    await tap(find.text('Fit'));
    expect(last['fill'],0);
    final changed=Map.of(last);
    pending.complete(png);
    await tester.pumpAndSettle();
    expect(compare,findsNothing);
    expect(last,changed);

    // A fresh successful comparison still restores the selected history state.
    await tap(find.text('Fill'));
    expect(last['fill'],1);
    await openHistoryCompare();
    expect(comparisons,4);
    expect(compare,findsOneWidget);
    await tap(find.text('Use A'));
    expect(last['fill'],0);
    expect(compare,findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
