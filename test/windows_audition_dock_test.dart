// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows live audition uses aligned option rows and preserves the verified choice on reflow ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),proofs=<Map>[],renders=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','Seascape'],
          'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
          'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','proEdit':true,'languageCode':language};
        case 'projects':case 'list':return [];
        case 'pick':case 'saveProject':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'inkProof':return png;
        case 'optionPreview':
          final args=Map.of(call.arguments as Map);
          if(args['proofSlot']=='audition'){proofs.add(args);return {'texture':90};}
          return png;
        case 'render':renders.add(Map.of(call.arguments as Map));return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    final pro=find.byKey(const ValueKey('windows-mode-pro'));
    if(tester.widget<TextButton>(pro).onPressed!=null)await tap(pro);
    await tap(find.byKey(const ValueKey('windows-section-Looks')));
    final inspector=find.byKey(const PageStorageKey('windows-adjustment-list'));
    final options=find.descendant(of:inspector,matching:find.text(app.tr('Options')));
    if(options.evaluate().isEmpty)await tester.scrollUntilVisible(options,150,
      scrollable:find.descendant(of:inspector,matching:find.byType(Scrollable)).first);
    await tap(options);
    await tap(find.byTooltip(app.tr('Try options live')));
    final route=find.widgetWithText(AppBar,app.tr('Try options live'));
    final dock=find.byKey(const ValueKey('windows-audition-dock'));
    final strip=find.byKey(const ValueKey('windows-audition-options'));
    final first=find.byKey(const ValueKey('windows-audition-option-0'));
    final second=find.byKey(const ValueKey('windows-audition-option-1'));
    final viewer=find.byType(InteractiveViewer).last;
    final apply=find.widgetWithText(FilledButton,app.tr('Apply'));
    expect(route,findsOneWidget);expect(dock,findsOneWidget);
    final one=tester.getRect(first),two=tester.getRect(second);
    expect(one.left,two.left);expect(one.right,two.right);
    expect(two.top-one.bottom,closeTo(8,.01));
    expect(tester.widget<ListView>(strip).scrollDirection,Axis.vertical);
    expect(tester.getRect(dock).overlaps(tester.getRect(viewer)),isFalse);
    final before=renders.length;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);await tester.pumpAndSettle();
    expect(proofs.last['Profile'],1);
    expect(renders.length,before);
    final proofCount=proofs.length,element=tester.element(viewer);
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(dock,findsNothing);
    expect(tester.widget<ListView>(strip).scrollDirection,Axis.horizontal);
    expect(tester.element(viewer),same(element));
    expect(proofs.length,proofCount);
    expect(apply.hitTestable(),findsOneWidget);
    await tester.tap(apply);
    tester.view.physicalSize=const Size(1280,900);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();
    expect(route,findsNothing);
    expect(renders.length,before+1);
    expect(renders.last['Profile'],1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
