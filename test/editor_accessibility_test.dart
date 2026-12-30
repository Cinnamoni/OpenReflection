// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  testWidgets('Opening and editing a photo at 320px with 200% text keeps controls usable',(tester)async{
    tester.view.physicalSize=const Size(320,780);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng();
    final renders=<Map>[],refreshes=<Map>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {
          'Profile':['Default','Anime','Cel Shade','Skipper Balanced'],'Color':[
            'Off',...List<String>.filled(39,''),'Skipper'],'defaultColor':40,'languageCode':'en',
          'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[1],
          'projectTags':'{}',
        };
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}'};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'render':renders.add(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'refreshProof':refreshes.add(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'saveProject':case 'releaseSource':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('home-choose-photo')));
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    expect(renders,isNotEmpty);
    expect(tester.takeException(),isNull);
    final largePane=tester.getRect(find.byKey(const ValueKey('auto-preview-pane')));
    final largeControls=tester.getRect(find.byKey(const ValueKey('editor-controls-panel')));
    debugPrint('Android geometry 320x780 200% panel=$largeControls viewport=$largePane');
    expect(largePane.height,greaterThan(0));
    expect(largePane.bottom,lessThanOrEqualTo(largeControls.top+1));
    final pin=find.byTooltip('Pin A');
    final paper=find.byKey(const ValueKey('drawer-paper-preview'));
    final loupe=find.byWidgetPredicate((w)=>w is PopupMenuButton<int>&&w.tooltip=='Loupe magnification');
    final fold=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Hide controls');
    final pinButton=find.byKey(const ValueKey('drawer-pin'));
    for(final control in [pinButton,paper,loupe,fold]){
      expect(control.hitTestable(),findsOneWidget);
      expect(tester.getSize(control).width,greaterThanOrEqualTo(48),reason:'width of $control');
      expect(tester.getSize(control).height,greaterThanOrEqualTo(48),reason:'height of $control');
    }
    final semantics=tester.ensureSemantics();
    try{
      expect(find.bySemanticsLabel('E Ink preview'),findsWidgets);
      await tester.tap(pin);await tester.pumpAndSettle();
      expect(find.byTooltip('Clear A').hitTestable(),findsOneWidget);
      await tester.tap(find.byTooltip('Clear A'));await tester.pumpAndSettle();
      expect(pin.hitTestable(),findsOneWidget);
      await tester.tap(paper);await tester.pumpAndSettle();
      expect(refreshes.last['paper'],1);
      expect(tester.widget<Switch>(paper).value,isTrue);
      await tester.tap(loupe);await tester.pumpAndSettle();
      await tester.tap(find.text('4×'));await tester.pumpAndSettle();
      await tester.tap(fold);await tester.pumpAndSettle();
      expect(find.byTooltip('Show controls').hitTestable(),findsOneWidget);
      await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
      expect(find.byTooltip('Hide controls').hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    }finally{semantics.dispose();}

  });
}
