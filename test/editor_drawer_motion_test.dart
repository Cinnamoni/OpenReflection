// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final reduced in [false,true]){
    testWidgets('Drawer content follows its collapse and reopen without exposing hidden controls (reduced=$reduced)',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      final comparisons=<Map>[];
      bool failProof=false;
      Completer<Object?>? delayedProof;
      int renders=0,drafts=0;
      String? presentation;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'androidPresentation':presentation=call.arguments as String?;return null;
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'saveProject':return true;
          case 'inkProof':
            final args=call.arguments as Map;
            if(args['proofSlot']=='audition'){
              comparisons.add(args);
              if(failProof)return null;
              if(delayedProof!=null)return delayedProof!.future;
            }
            return png;
          case 'optionPreview':
          case 'snapshot':return png;
          case 'draft':drafts++;return {'texture':300};
          case 'render':renders++;return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      final panel=find.byKey(const ValueKey('editor-controls-panel'));
      final fit=find.descendant(of:panel,matching:find.text('Fit'));
      final body=find.byKey(const ValueKey('drawer-content-opacity'));
      final art=find.byType(Texture).first;
      final stableArt=tester.getRect(art),stablePanel=tester.getRect(panel);
      final rendering=renders,drafting=drafts;
      expect(stablePanel.height,lessThanOrEqualTo(216));
      expect(stablePanel.height,greaterThan(48));
      expect(fit.hitTestable(),findsOneWidget);
      await tester.tap(find.byTooltip('Hide controls'));await tester.pump();
      if(reduced){
        expect(fit,findsNothing);
        expect(tester.getSize(panel).height,closeTo(48,.1));
        await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
      }else{
        expect(tester.getSize(panel).height,closeTo(stablePanel.height,1));
        expect(fit,findsOneWidget,reason:'Do not remove the controls while the drawer is still present.');
        expect(fit.hitTestable(),findsNothing);
        final lock=find.ancestor(of:fit,matching:find.byType(ExcludeFocus));
        expect(lock.evaluate().any((e)=>(e.widget as ExcludeFocus).excluding),isTrue);
        final semantics=find.ancestor(of:fit,matching:find.byType(ExcludeSemantics));
        expect(semantics.evaluate().any((e)=>(e.widget as ExcludeSemantics).excluding),isTrue);
        expect(tester.widget<Opacity>(body).opacity,closeTo(1,.01));
        await tester.pump(const Duration(milliseconds:55));
        expect(tester.getSize(panel).height,inExclusiveRange(70,stablePanel.height));
        final midway=tester.widget<Opacity>(body).opacity;
        expect(midway,inExclusiveRange(0,1));
        // Reopen mid-collapse: retain one subtree and continue from its
        // current presentation, not a jump or a second set of controls.
        await tester.tap(find.byTooltip('Show controls'));await tester.pump();
        expect(fit,findsOneWidget);
        expect(tester.widget<Opacity>(body).opacity,closeTo(midway,.02));
        await tester.pumpAndSettle();
        expect(fit.hitTestable(),findsOneWidget);
        expect(tester.widget<Opacity>(body).opacity,1);
        await tester.tap(find.byTooltip('Hide controls'));await tester.pumpAndSettle();
        expect(fit,findsNothing);
        expect(tester.getSize(panel).height,closeTo(48,.1));
        await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
      }
      expect(tester.getRect(art),stableArt);
      expect(tester.getRect(panel),stablePanel);
      expect(fit.hitTestable(),findsOneWidget);
      // The expanded controls must also stay in their outgoing layout,
      // not swap to the compact tray before the larger surface closes.
      await tester.drag(find.byKey(const ValueKey('drawerHandle')),const Offset(0,-110));
      await tester.pumpAndSettle();
      final expanded=find.descendant(of:panel,matching:find.text('Reset section'));
      for(final name in ['Mixer','Selective','Lab','Simulation','History']){
        expect(find.byKey(ValueKey('pro-tool-$name')),findsOneWidget);
      }
      expect(find.byKey(const ValueKey('pro-dither-preview')),findsOneWidget);
      final mode=find.byKey(const ValueKey('android-switch-editor-mode'));
      for(final pro in [false,true]){
        await tester.ensureVisible(mode);await tester.pumpAndSettle();
        await tester.tap(mode);await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pro-dither-preview')),pro?findsOneWidget:findsNothing);
        expect(renders,rendering);
      }
      expect(expanded,findsOneWidget);
      expect(tester.getSize(panel).height,greaterThan(stablePanel.height));
      await tester.tap(find.byTooltip('Hide controls'));await tester.pump();
      if(reduced){
        expect(expanded,findsNothing);
      }else{
        expect(expanded,findsOneWidget);
        expect(expanded.hitTestable(),findsNothing);
      }
      await tester.pumpAndSettle();
      expect(expanded,findsNothing);
      expect(tester.getSize(panel).height,closeTo(48,.1));
      await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
      expect(tester.getRect(panel),stablePanel);
      expect(tester.getRect(art),stableArt);
      await tester.tap(find.widgetWithText(TextButton,'Adjust'));await tester.pumpAndSettle();
      final shortcut=find.byKey(const ValueKey('adjust-shortcut-Contrast'));
      await tester.tap(shortcut);await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('value-Contrast')),findsOneWidget);
      expect(tester.getSize(panel).height,lessThanOrEqualTo(216));
      await tester.tap(find.widgetWithText(TextButton,'Frame'));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton,'Adjust'));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('value-Contrast')),findsOneWidget);
      expect(tester.getSize(panel).height,lessThanOrEqualTo(216));
      for(final size in const [Size(320,780),Size(360,740),Size(390,844)]){
        tester.view.physicalSize=size;
        await tester.pumpAndSettle();
        final viewport=find.byKey(const ValueKey('auto-preview-pane'));
        void trace(String state){
          final pane=tester.getRect(viewport);
          final artwork=tester.getRect(art);
          debugPrint('Android geometry $size $state reduced=$reduced '
            'panel=${tester.getRect(panel)} viewport=$pane proof=$artwork');
          expect(artwork.width/artwork.height,closeTo(.75,.01));
          expect(pane.inflate(1).contains(artwork.center),isTrue);
        }
        trace('compact');
        final compact=tester.getRect(panel);
        final proof=tester.getRect(art);
        final available=tester.getRect(viewport);
        expect(compact.height,lessThanOrEqualTo(216));
        expect(available.bottom,lessThanOrEqualTo(compact.top+1));
        expect(proof.height,greaterThan(0));
        final home=tester.getRect(find.byKey(const ValueKey('windows-editor-home')));
        await tester.tap(find.byTooltip('Hide controls'));
        await tester.pumpAndSettle();
        expect(tester.getSize(panel).height,closeTo(48,.1));
        trace('collapsed');
        expect(tester.getSize(viewport).height,greaterThan(available.height));
        await tester.tap(find.byTooltip('Show controls'));
        await tester.pumpAndSettle();
        await tester.drag(find.byKey(const ValueKey('drawerHandle')),const Offset(0,-110));
        await tester.pumpAndSettle();
        trace('expanded');
        expect(tester.getSize(panel).height,greaterThan(compact.height));
        await tester.tap(find.byTooltip('Hide controls'));await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
        expect(tester.getRect(art),proof);
        expect(tester.getRect(find.byKey(const ValueKey('windows-editor-home'))),home);
        expect(find.byKey(const ValueKey('value-Contrast')),findsOneWidget);
      }
      expect(renders,rendering);expect(drafts,drafting);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      final ui=jsonDecode(presentation!);
      expect(ui['adjust'],'Contrast');
      expect(ui['version'],1);
      expect(ui['tab'],'Adjust');
      expect(ui['section'],'Adjust');
      expect(ui['pro'],isTrue);
      expect(ui['id'],isNotEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      await tester.drag(find.byKey(const ValueKey('drawerHandle')),const Offset(0,-110));
      await tester.pumpAndSettle();
      final compare=find.byKey(const ValueKey('pro-dither-preview'));
      await tester.ensureVisible(compare);await tester.pumpAndSettle();
      await tester.tap(compare);await tester.pumpAndSettle();
      final swap=find.byKey(const ValueKey('dither-compare-swap'));
      TransformationController inspection()=>tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer).last).transformationController!;
      final zoom=Matrix4.identity()..translate(-24.0,-36.0)..scale(2.0);
      inspection().value=zoom.clone();
      await tester.pump();
      final viewportBounds=tester.getRect(find.byType(InteractiveViewer).last);
      delayedProof=Completer<Object?>();
      await tester.tap(swap);await tester.pump();
      await tester.pump(const Duration(milliseconds:100));
      final pendingArtwork=find.byKey(const ValueKey('audition-pending-art'));
      expect(pendingArtwork,findsOneWidget);
      final pendingViewport=find.ancestor(of:pendingArtwork,matching:find.byType(InteractiveViewer));
      expect(pendingViewport,findsOneWidget,reason:'The pending selected artwork should preserve the same inspected area rather than briefly zooming out.');
      expect(tester.widget<InteractiveViewer>(pendingViewport).transformationController!.value,zoom);
      expect(tester.getRect(pendingViewport),viewportBounds);
      final paintedArtwork=tester.getRect(pendingArtwork);
      expect(paintedArtwork.width,closeTo(viewportBounds.width*2,.1));
      expect(paintedArtwork.topLeft,viewportBounds.topLeft+const Offset(-24,-36));
      expect(find.ancestor(of:find.text('Preparing…'),matching:find.byType(InteractiveViewer)),findsNothing);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Apply')).onPressed,isNull);
      delayedProof!.complete(png);delayedProof=null;
      await tester.pumpAndSettle();
      expect(inspection().value,zoom);
      await tester.tap(swap);await tester.pumpAndSettle();
      expect(inspection().value,zoom);
      expect(comparisons,hasLength(3));
      expect(comparisons.first['previewWidth'],1200);
      expect(comparisons[1]['Dither'],isNot(comparisons.first['Dither']));
      expect(comparisons.last,comparisons.first);
      await tester.pageBack();await tester.pumpAndSettle();
      expect(renders,rendering);
      await tester.ensureVisible(compare);await tester.pumpAndSettle();
      await tester.tap(compare);await tester.pumpAndSettle();
      failProof=true;
      await tester.tap(swap);await tester.pumpAndSettle();
      final apply=find.widgetWithText(FilledButton,'Apply');
      expect(tester.widget<FilledButton>(apply).onPressed,isNull);
      expect(renders,rendering);
      failProof=false;
      await tester.tap(find.text('Retry preview'));await tester.pumpAndSettle();
      await tester.tap(apply);await tester.pumpAndSettle();
      expect(swap,findsNothing);
      expect(renders,rendering+1);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
