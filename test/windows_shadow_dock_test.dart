// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])testWidgets('Windows Shadow inspection docks and reflows without editing the approved photo ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng(),recipes=<Map>[];
    final saved=jsonEncode({'edit':{...app.editorDefaults(1),'Dither':1},'past':[],'future':[]});
    int renders=0,saves=0,releases=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'optionShelf':'{}','advanced':true,
          'Profile':['Default','Anime','Manga','People'],'defaultColor':1,
          'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive','Adaptive ordered','No Dithering'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'animationMode':'Off','languageCode':language};
        case 'projects':return [['a',1700000000000,png]];
        case 'list':return [];
        case 'openProject':return saved;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'shadowProof':recipes.add(Map.of(call.arguments as Map));return {'texture':93};
        case 'render':renders++;return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':saves++;return true;
        case 'closeProofTextures':releases++;return true;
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
    final resume=find.byKey(const ValueKey('home-continue-project'));
    await tap(resume.evaluate().isNotEmpty?resume:find.byKey(const ValueKey('home-open-project-a')));
    await tap(find.byKey(const ValueKey('windows-editor-tools')));
    final tool=find.text(app.tr('Shadow inspection'));
    if(tool.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(tool,150,scrollable:find.byType(Scrollable).last);
    await tap(tool);
    final route=find.widgetWithText(AppBar,app.tr('Shadow inspection'));
    final controls=find.byKey(const ValueKey('windows-shadow-controls'));
    final scroll=find.byKey(const ValueKey('windows-shadow-scroll'));
    final inspector=find.byType(app.ShadowInspector);
    final viewer=find.descendant(of:inspector,matching:find.byType(InteractiveViewer));
    final done=find.descendant(of:controls,matching:find.widgetWithText(FilledButton,app.tr('Done')));
    expect(route,findsOneWidget);expect(recipes,hasLength(1));
    final originalRender=renders,originalSave=saves;
    expect(tester.getRect(controls).overlaps(tester.getRect(viewer)),isFalse);
    expect(tester.getRect(viewer).top,lessThan(tester.getRect(controls).center.dy));
    expect(tester.getRect(viewer).bottom,greaterThan(tester.getRect(controls).center.dy));
    expect(done.hitTestable(),findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds:120));await tester.pumpAndSettle();
    expect(recipes.last['Shadow cutoff'],65);
    final beforeResize=recipes.length;
    final viewerState=tester.state(viewer);
    tester.view.physicalSize=const Size(560,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    expect(tester.state(viewer),same(viewerState));
    expect(tester.getRect(controls).top,greaterThanOrEqualTo(tester.getRect(viewer).bottom));
    expect(recipes.length,beforeResize);
    expect(done.hitTestable(),findsOneWidget);
    final endpoints=find.widgetWithText(CheckboxListTile,app.tr('Mark black/white endpoints'));
    if(endpoints.evaluate().isEmpty)await tester.scrollUntilVisible(endpoints,100,
      scrollable:find.descendant(of:scroll,matching:find.byType(Scrollable)));
    await tap(endpoints);
    expect(recipes.last['Shadow cutoff'],65);
    expect(recipes.last['shadowEndpoints'],true);
    expect(recipes.every((r)=>r['proofSession']==recipes.first['proofSession']&&r['proofSlot']=='audition'),isTrue);
    expect(renders,originalRender);expect(saves,originalSave);
    await tester.tap(done);
    tester.view.physicalSize=const Size(1280,900);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();
    expect(route,findsNothing);expect(releases,1);
    expect(renders,originalRender);expect(saves,originalSave);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
