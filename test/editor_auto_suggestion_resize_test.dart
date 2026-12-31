// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show SemanticsAction;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;


void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power) in [(false,false),(true,false),(false,true)]){
    for(final moving in [false,true]){
    testWidgets('Auto suggestions retain inspected artwork when resizing (reduced=$reduced,power=$power,moving=$moving)',(tester)async{
      tester.view.physicalSize=const Size(393,851);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGMMKF/MwMDAwMDAxAAD2FgANjEBci055h0AAAAASUVORK5CYII=');
      final original=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGN8HyDEwMDAwMDAxAAD2FgAM6sBWS/iMJoAAAAASUVORK5CYII=');
      int smartCalls=0,scoreCalls=0,renders=0,previews=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',
            for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'autoIdentity':'palette-a','derivativeBaseIdentity':'base-a','projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','learnAuto':false,if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'optionPreview':previews++;return call.arguments['originalCrop']==true?original:png;
          case 'inkProof':
            if(call.arguments['proofSlot']!=null)return {'texture':call.arguments['proofSlot']=='a'?91:92};
            return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'saveProject':return true;
          case 'smartImage':
            smartCalls++;return [for(final title in ['Contours','Softer tones','Crisper detail'])
              {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            final m=call.arguments as Map;
            if(m['autoMetrics']!=true)return 65.0;
            scoreCalls++;
            if(m['autoNative']==true)return <num>[0,0,0,0,80];
            final best=m['Profile']==1&&m['Brightness']==8;
            const detail=.5;
            return <num>[best?98:60,.5,100,detail,detail,detail,detail,detail,detail];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      final semanticsHandle=tester.ensureSemantics();
      try{
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
        await tester.pumpAndSettle();expect(f.hitTestable(),findsWidgets);
        await tester.tap(f.hitTestable().last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      final auto=find.widgetWithText(TextButton,'Auto');
      await tap(auto);await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      expect(find.text('Auto suggestions'),findsOneWidget);
      final viewer=find.byType(InteractiveViewer);
      expect(viewer,findsOneWidget);
      void checkFit(){
        final strip=find.byKey(const ValueKey('auto-result-strip'));
        final apply=find.widgetWithText(FilledButton,'Apply');
        expect(apply.hitTestable(),findsOneWidget);
        expect(viewer.hitTestable(),findsOneWidget);
        expect(tester.getRect(strip).overlaps(tester.getRect(viewer)),isFalse);
        expect(tester.getRect(strip).bottom,lessThanOrEqualTo(tester.getRect(apply).top));
        expect(find.ancestor(of:strip,matching:find.byWidgetPredicate((w)=>
          w is SingleChildScrollView&&w.scrollDirection==Axis.vertical)),findsNothing);
      }
      checkFit();
      await tester.ensureVisible(viewer);await tester.pumpAndSettle();
      final image=find.descendant(of:viewer,matching:find.byType(Image)).first;
      Rect viewport()=>tester.getRect(viewer);
      Rect pixels()=>tester.getRect(image);
      double zoom()=>pixels().width/viewport().width;
      Offset region(){
        final bounds=pixels(),centre=viewport().center;
        return Offset((centre.dx-bounds.left)/bounds.width,(centre.dy-bounds.top)/bounds.height);
      }
      // Invoke the actual proof's accessibility actions without a pinch.
      final accessible=find.byKey(const ValueKey('android-auto-preview-semantics'));
      expect(accessible,findsOneWidget);
      expect(find.bySemanticsLabel('Preview'),findsOneWidget);
      Map<CustomSemanticsAction,VoidCallback> actions()=>
        tester.widget<Semantics>(accessible).properties.customSemanticsActions!;
      Future<void> zoomAction(String label)async{
        final action=actions().keys.singleWhere((a)=>a.label==label);
        final node=tester.getSemantics(accessible);
        final id=CustomSemanticsAction.getIdentifier(action);
        expect(node.getSemanticsData().customSemanticsActionIds,contains(id));
        tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.customAction,id);
        await tester.pumpAndSettle();
      }
      List<String?> labels()=>actions().keys.map((a)=>a.label).toList();
      final beforeAccessibility=(renders,previews,scoreCalls,smartCalls,Map.of(last));
      final decoded=tester.state(image);
      expect(labels(),['Zoom in']);
      for(final expected in [2.0,4.0,8.0]){
        await zoomAction('Zoom in');
        expect(zoom(),closeTo(expected,.001));
        expect(region().dx,closeTo(.5,.01));
        expect(region().dy,closeTo(.5,.01));
      }
      expect(labels(),['Zoom out','Reset zoom']);
      await zoomAction('Zoom out');expect(zoom(),closeTo(4,.001));
      await zoomAction('Reset zoom');expect(zoom(),closeTo(1,.001));
      expect(labels(),['Zoom in']);
      expect(tester.state(image),same(decoded));
      expect([renders,previews,scoreCalls,smartCalls],
        [beforeAccessibility.$1,beforeAccessibility.$2,beforeAccessibility.$3,beforeAccessibility.$4]);
      expect(last,beforeAccessibility.$5);
      final centre=viewport().center-const Offset(20,0);
      final first=await tester.startGesture(centre-const Offset(20,0),pointer:1);
      final second=await tester.startGesture(centre+const Offset(20,0),pointer:2);
      await tester.pump();
      await first.moveTo(centre-const Offset(70,0));await second.moveTo(centre+const Offset(70,0));
      await tester.pump(const Duration(milliseconds:60));
      await first.up();await second.up();await tester.pumpAndSettle();
      if(moving){
        // Resize while the old InteractiveViewer is still decelerating.
        await tester.fling(viewer,const Offset(32,0),600);
        await tester.pump(const Duration(milliseconds:16));
      }
      final photoState=tester.state(image);
      final scale=zoom(),inspected=region();
      expect(scale,greaterThan(1.4));expect(inspected.dx,lessThan(.49));
      final before=Map.of(last),beforeRenders=renders,scored=scoreCalls,smart=smartCalls;
      tester.view.physicalSize=const Size(640,360);await tester.pump();
      expect(find.descendant(of:viewer,matching:find.byType(Image)),findsOneWidget,
        reason:'The already rendered artwork must not flash to a loading spinner');
      expect(tester.state(image),same(photoState));
      expect(region().dx,closeTo(inspected.dx,.01));
      expect(region().dy,closeTo(inspected.dy,.01));
      await tester.pump(const Duration(milliseconds:250));
      expect(zoom(),closeTo(scale,.001));
      expect(region().dx,closeTo(inspected.dx,.01),reason:'The same area of the Auto result must stay under the viewport center');
      expect(region().dy,closeTo(inspected.dy,.01));
      tester.view.physicalSize=const Size(393,851);await tester.pumpAndSettle();
      expect(region().dx,closeTo(inspected.dx,.01));expect(region().dy,closeTo(inspected.dy,.01));
      final hold=find.text('Hold to compare');
      await tester.ensureVisible(hold);await tester.pumpAndSettle();
      final finger=await tester.startGesture(tester.getCenter(hold));await tester.pumpAndSettle();
      expect(zoom(),closeTo(scale,.001));expect(region().dx,closeTo(inspected.dx,.01));
      await finger.up();await tester.pumpAndSettle();
      expect(region().dx,closeTo(inspected.dx,.01));
      await tester.ensureVisible(viewer);await tester.pumpAndSettle();
      expect(viewer.hitTestable(),findsOneWidget);
      if(moving){
        // Start a new fling immediately before resetting, so the reset owns
        // the viewport rather than competing with old gesture inertia.
        await tester.fling(viewer,const Offset(25,0),600);
        await tester.pump(const Duration(milliseconds:16));
      }
      final beforeReset=zoom(),previewCount=previews;
      final reset=find.byTooltip('Reset zoom');
      expect(reset.hitTestable(),findsOneWidget);
      await tester.tap(reset);await tester.pump();await tester.pump();
      await tester.pump(const Duration(milliseconds:50));
      final mid=zoom();
      print('AUTO RESET from=$beforeReset at50ms=$mid reduced=$reduced power=$power');
      expect(tester.state(image),same(photoState));
      if(reduced||power){expect(mid,closeTo(1,.001));}
      else{
        expect(mid,inExclusiveRange(1,beforeReset));
        final point=viewport().center-const Offset(20,0);
        final finger=await tester.startGesture(point);
        await finger.moveBy(const Offset(25,0));await tester.pump();
        final takeover=pixels();
        await tester.pump(const Duration(milliseconds:250));
        expect(pixels(),takeover,reason:'A new gesture cancels the reset animation immediately');
        await finger.up();await tester.pumpAndSettle();
        await tap(reset);
      }
      await tester.pumpAndSettle();
      expect(zoom(),closeTo(1,.001));
      expect(tester.state(image),same(photoState),reason:'Reset must retain the already decoded artwork');
      expect(previews,previewCount,reason:'Reset never requests another proof');
      // The layout key still supports source-relative inspection targets.
      await tap(find.text('Previous edit ▾'));await tap(find.text('Original'));
      await tap(find.byTooltip('Inspect changes'));
      for(int i=0;i<10&&find.text('#1').evaluate().isEmpty;i++){
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:25)));
        await tester.pumpAndSettle();
      }
      expect(find.text('#1'),findsOneWidget);
      expect(zoom(),closeTo(3,.001));
      final target=region();
      tester.view.physicalSize=const Size(640,360);await tester.pumpAndSettle();checkFit();
      expect(region().dx,closeTo(target.dx,.01));expect(region().dy,closeTo(target.dy,.01));
      tester.view.physicalSize=const Size(393,851);await tester.pumpAndSettle();
      expect(region().dx,closeTo(target.dx,.01));expect(region().dy,closeTo(target.dy,.01));
      expect(last,before);expect(renders,beforeRenders);expect(scoreCalls,scored);expect(smartCalls,smart);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      }finally{semanticsHandle.dispose();}
    });
    }
  }
}
