// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Lab actions remain usable at 320px with 200% text',
      (tester) async {
    tester.view.physicalSize=const Size(320,780);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Uint8List?>();
    int sheets=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}',
          'Profile':['Default','Anime','Manga','People'],'defaultColor':1,
          'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive',
            'Adaptive ordered','No Dithering'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':case 'inkProof':return png;
        case 'labSheet':
          sheets++;
          return sheets==1?pending.future:png;
        case 'render':case 'draft':
          return {'texture':1200,'width':1200,'resize':'cached',
            'prepared':true,'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();

    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Switch to Pro Edit'));
    await tap(find.byTooltip('Tools'));
    final labItem=find.text('Lab');
    if(labItem.hitTestable().evaluate().isEmpty){
      await tester.scrollUntilVisible(labItem,150,scrollable:find.byType(Scrollable).last);
    }
    await tap(labItem);
    expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
    expect(tester.takeException(),isNull);
    Finder action(String label)=>find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==label);
    final sheet=action('Test sheet'),apply=action('Use A');
    expect(tester.getSize(find.text('Lab')).width,greaterThan(20),reason:'The title must not be squeezed away by toolbar actions');
    for(final control in [sheet,apply,action('Reset zoom')]){
      expect(control.hitTestable(),findsOneWidget);
      expect(tester.getSize(control).width,greaterThanOrEqualTo(48));
      expect(tester.getSize(control).height,greaterThanOrEqualTo(48));
    }
    await tester.tap(sheet);await tester.pumpAndSettle();
    expect(sheets,1);
    expect(tester.widget<IconButton>(action('Preparing…')).onPressed,isNull);
    expect(tester.widget<IconButton>(apply).onPressed,isNull);
    pending.complete(null);await tester.pumpAndSettle();
    expect(find.text('Preview unavailable'),findsOneWidget);
    await tester.tap(apply);await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar,'Lab'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
