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
  for(final configuration in [
    (mode:'Full',reduced:false,moves:true),
    (mode:'Adaptive',reduced:false,moves:true),
    (mode:'Off',reduced:false,moves:false),
    (mode:'Full',reduced:true,moves:false),
    (mode:'Minimal',reduced:false,moves:false),
  ]){
    testWidgets('desktop adjustment inspector respects motion policy ${configuration.mode} reduced=${configuration.reduced}',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.platformDispatcher.accessibilityFeaturesTestValue=
        FakeAccessibilityFeatures(disableAnimations:configuration.reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      tester.view.physicalSize=const Size(1280,800);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      Map? lastRecipe;
      int renders=0,saves=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':configuration.mode};
          case 'claimLaunchAnimation':return false;
          case 'projects':case 'list':return [];
          case 'pick':case 'saveProject':return true;
          case 'saveDesktopLayout':saves++;return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);
            return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pumpAndSettle();
      final pane=find.byKey(const ValueKey('windows-inspector-pane'));
      final toggle=find.byKey(const ValueKey('windows-toggle-inspector'));
      final canvas=find.byKey(const ValueKey('windows-canvas-pane'));
      final paper=find.byKey(const ValueKey('drawer-paper-preview'));
      final history=find.byKey(const ValueKey('windows-history-toggle'));
      final recipe=Map.of(lastRecipe!),count=renders;
      final canvasElement=tester.element(canvas),paperElement=tester.element(paper);
      final wide=tester.getSize(pane).width;
      expect(wide,350);
      await tester.tap(toggle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds:40));
      final mid=tester.getSize(pane).width;
      if(configuration.moves){
        expect(mid,greaterThan(48));
        expect(mid,lessThan(wide));
        expect(paper.hitTestable(),findsNothing);
        expect(tester.widgetList<ExcludeFocus>(find.ancestor(of:paper,
          matching:find.byType(ExcludeFocus))).any((w)=>w.excluding),isTrue);
        expect(tester.widgetList<ExcludeSemantics>(find.ancestor(of:paper,
          matching:find.byType(ExcludeSemantics))).any((w)=>w.excluding),isTrue);
        await tester.tap(toggle);
        await tester.pump();
        expect(tester.getSize(pane).width,closeTo(mid,1));
        await tester.pump(const Duration(milliseconds:40));
        expect(tester.getSize(pane).width,greaterThan(mid));
        await tester.pumpAndSettle();
        expect(tester.getSize(pane).width,wide);
        expect(tester.element(paper),same(paperElement));
        await tester.tap(toggle);
        await tester.pumpAndSettle();
      }else{
        expect(mid,48);
      }
      expect(tester.getSize(pane).width,48);
      expect(paper,findsNothing);
      await tester.tap(toggle);
      await tester.pump();
      if(configuration.moves){
        await tester.pump(const Duration(milliseconds:40));
        expect(tester.getSize(pane).width,greaterThan(48));
        expect(tester.getSize(pane).width,lessThan(wide));
        expect(paper.hitTestable(),findsNothing);
      }else{
        expect(tester.getSize(pane).width,wide);
      }
      await tester.pumpAndSettle();
      expect(tester.element(paper),same(paperElement));
      expect(tester.element(canvas),same(canvasElement));
      expect(tester.getSize(canvas).width,greaterThanOrEqualTo(360));
      expect(saves,configuration.moves?4:2);

      // Section changes reveal only the active controls; the common header
      // and artwork keep their identity. No transition for continuous edits.
      await tester.tap(find.byKey(const ValueKey('windows-section-Frame')));
      await tester.pumpAndSettle();
      final sectionReveal=find.byKey(const ValueKey('windows-adjustment-section-reveal'));
      final historyReveal=find.byKey(const ValueKey('windows-adjustment-history-reveal'));
      await tester.tap(find.byKey(const ValueKey('windows-section-Adjust')));
      await tester.pump();
      expect(sectionReveal,findsOneWidget);
      expect(tester.widget<Opacity>(sectionReveal).opacity,configuration.moves?lessThan(1):1);
      expect(tester.element(paper),same(paperElement));
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(sectionReveal).opacity,1);
      expect(find.byTooltip('Brightness +1'),findsOneWidget);
      final tile=find.byKey(const PageStorageKey('windows-adjustments-Adjust'));
      final heading=find.descendant(of:tile,matching:find.byType(ListTile)).first;
      final expandedHeight=tester.getSize(tile).height;
      await tester.tap(heading);await tester.pump();
      await tester.pump(const Duration(milliseconds:30));
      final partialHeight=tester.getSize(tile).height;
      await tester.pumpAndSettle();
      final closedHeight=tester.getSize(tile).height;
      expect(closedHeight,lessThan(expandedHeight));
      expect(partialHeight,configuration.moves?greaterThan(closedHeight):closedHeight);
      await tester.tap(heading);await tester.pumpAndSettle();
      expect(tester.getSize(tile).height,expandedHeight);
      await tester.tap(history);
      await tester.pump();
      expect(historyReveal,findsOneWidget);
      expect(tester.widget<Opacity>(historyReveal).opacity,configuration.moves?lessThan(1):1);
      expect(find.byTooltip('Brightness +1'),findsNothing);
      expect(find.byKey(const ValueKey('windows-history-stage-0')),findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(historyReveal).opacity,1);
      await tester.tap(history);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Brightness +1'),findsOneWidget);
      expect(lastRecipe,recipe);
      expect(renders,count);

      // Scroll a shorter inspector, then hide/show using its fixed header.
      // The same ScrollPosition and selected adjustment must survive.
      tester.view.physicalSize=const Size(1280,600);
      await tester.pumpAndSettle();
      final scroll=find.descendant(of:pane,matching:find.byType(Scrollable)).first;
      final position=tester.state<ScrollableState>(scroll).position;
      expect(position.maxScrollExtent,greaterThan(0));
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final offset=position.pixels;
      await tester.tap(toggle);await tester.pumpAndSettle();
      await tester.tap(toggle);await tester.pumpAndSettle();
      expect(tester.state<ScrollableState>(scroll).position,same(position));
      expect(position.pixels,offset);
      expect(history.hitTestable(),findsOneWidget);
      await tester.tap(history);await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('windows-history-stage-0')).hitTestable(),findsOneWidget);
      await tester.tap(history);await tester.pumpAndSettle();
      final restored=tester.state<ScrollableState>(scroll).position;
      expect(restored.pixels,offset);
      restored.jumpTo(0);await tester.pumpAndSettle();
      tester.view.physicalSize=const Size(1280,800);
      await tester.pumpAndSettle();
      expect(lastRecipe,recipe);
      expect(renders,count);
      if(configuration.moves){
        // Resize the open inspector directly and then collapse both sides
        // while narrowing the workspace, preserving the minimum proof size.
        tester.view.physicalSize=const Size(1160,740);
        await tester.pumpAndSettle();
        final divider=find.byKey(const ValueKey('windows-inspector-divider'));
        final drag=await tester.startGesture(tester.getCenter(divider));
        await drag.moveBy(const Offset(-48,0));
        await tester.pump();
        final dragged=tester.getSize(pane).width;
        expect(dragged,greaterThan(wide));
        await drag.up();await tester.pumpAndSettle();
        expect(tester.getSize(pane).width,dragged);
        await tester.tap(toggle);await tester.pump();
        await tester.pump(const Duration(milliseconds:25));
        final navToggle=find.byKey(const ValueKey('windows-toggle-navigation'));
        await tester.tap(navToggle);await tester.pump();
        tester.view.physicalSize=const Size(1120,720);
        await tester.pump(const Duration(milliseconds:25));
        expect(tester.getSize(canvas).width,greaterThanOrEqualTo(360));
        tester.platformDispatcher.accessibilityFeaturesTestValue=
          const FakeAccessibilityFeatures(disableAnimations:true);
        await tester.pump();
        expect(tester.getSize(pane).width,48);
        await tester.tap(toggle);await tester.pump();
        expect(tester.getSize(pane).width,dragged);
        expect(tester.getSize(canvas).width,greaterThanOrEqualTo(360));
        expect(tester.element(canvas),same(canvasElement));
        expect(lastRecipe,recipe);
        expect(renders,count);
      }
      final field=find.descendant(of:find.byKey(const ValueKey("windows-inline-value-Brightness")),matching:find.byType(TextField));
      await tester.ensureVisible(field);
      await tester.enterText(field,"99999");
      await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pump();
      expect(lastRecipe,recipe);expect(renders,count);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text,recipe['Brightness'].toString());
      await tester.enterText(field,"12");
      await tester.testTextInput.receiveAction(TextInputAction.done);await tester.pumpAndSettle();
      expect(lastRecipe!["Brightness"],12);
      await tester.tap(find.byTooltip("Reset · Brightness"));await tester.pumpAndSettle();
      expect(lastRecipe!["Brightness"],recipe["Brightness"]);
      // Dragging a real adjustment does not restart section/history reveals.
      final slider=find.byKey(const ValueKey('value-Brightness'));
      await tester.ensureVisible(slider);
      final slide=await tester.startGesture(tester.getCenter(slider));
      await slide.moveBy(const Offset(30,0));await tester.pump();
      expect(tester.widget<Opacity>(sectionReveal).opacity,1);
      expect(tester.widget<Opacity>(historyReveal).opacity,1);
      await slide.up();await tester.pumpAndSettle();
      expect(lastRecipe!['Brightness'],isNot(recipe['Brightness']));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
