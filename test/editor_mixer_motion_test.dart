// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,rtl) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)]){
    testWidgets('Mixer reveals only the clipped swatch at the correct motion setting (reduced=$reduced,power=$power,rtl=$rtl)',(tester)async{
      tester.view.physicalSize=const Size(480,840);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng();
      final requests=<Completer<int?>>[];
      final coordinates=<Map>[];
      int proofs=0,renders=0,writes=0;
      final code=rtl?'ar':'en';
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'languageCode':code,'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
            'defaultColor':1,'Color':['Off','Skipper','Amber Light'],'Dither':['Profile default','Adaptive'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'languageCode':code,
            'appearance':reduced?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'setting':writes++;return true;
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'inkProof':return png;
          case 'optionPreview':if(call.arguments['previewChannel']=='mixer')proofs++;return png;
          case 'sampleHue':
            coordinates.add(Map.of(call.arguments as Map));
            final sample=Completer<int?>();requests.add(sample);return sample.future;
          case 'render':renders++;return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'saveProject':writes++;return true;
          case 'smartImage':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.text(app.tr('Choose photo')));
      await tap(find.text(app.tr('Color')));
      await tap(find.byTooltip('${app.tr('Color')} options'));
      final panel=find.byKey(const ValueKey('option-panel-Color'));
      for(final label in ['Advanced colour','Mixer']){
        final t=find.text(app.tr(label));
        if(t.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(t,180,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
        await tap(t);
      }
      expect(find.widgetWithText(AppBar,app.tr('Mixer')),findsOneWidget);
      tester.view.physicalSize=reduced?const Size(320,640):const Size(360,740);
      tester.platformDispatcher.textScaleFactorTestValue=reduced?2:1;
      await tester.pumpAndSettle();
      final rail=find.byWidgetPredicate((w)=>w is ListView&&w.scrollDirection==Axis.horizontal);
      final controller=tester.widget<ListView>(rail).controller!;
      final photo=find.byType(Image).last;
      final rect=tester.getRect(photo);
      final railRect=tester.getRect(rail);
      final initial=controller.offset,extent=controller.position.viewportDimension;
      final proofCount=proofs,renderCount=renders,writeCount=writes;
      expect(initial,0);
      expect(proofCount,1);
      final selected=find.text(app.tr('Red'));
      expect(selected,findsOneWidget);
      Future<void> sample(int band)async{
        final count=requests.length;
        await tester.tap(photo);await tester.pump();
        expect(requests.length,count+1);
        requests.last.complete(band);await tester.pump();await tester.pump();
      }
      void visible(String label){
        final r=tester.getRect(find.byTooltip(app.tr(label)));
        expect(r.left,greaterThanOrEqualTo(railRect.left-.01));
        expect(r.right,lessThanOrEqualTo(railRect.right+.01));
      }
      // Green is already entirely visible, even in the compact rail.
      await sample(3);
      expect(find.text(app.tr('Green')),findsOneWidget);
      await tester.pumpAndSettle();
      print('MIXER reduced=$reduced power=$power rtl=$rtl initial=$initial visible=${controller.offset} extent=$extent');
      expect(controller.offset,initial,reason:'A visible swatch must not be re-centred');
      visible('Green');
      // Select the first swatch whose trailing edge is clipped.
      final clipped=(extent/56).floor();
      final label=['Red','Orange','Yellow','Green','Cyan','Blue','Purple','Magenta','Skin'][clipped];
      final end=(clipped+1)*56.0;
      final target=(end-extent).clamp(0,controller.position.maxScrollExtent).toDouble();
      expect(target,greaterThan(0));
      await sample(clipped);
      final first=controller.offset;
      await tester.pump();
      await tester.pump(const Duration(milliseconds:55));
      final middle=controller.offset;
      if(reduced||power){expect(first,closeTo(target,.01));expect(middle,closeTo(target,.01));}
      else{expect(first,initial);expect(middle,inExclusiveRange(initial,target));}
      await tester.pumpAndSettle();
      expect(controller.offset,closeTo(target,.01));
      visible(label);
      expect(find.text(app.tr(label)),findsOneWidget);
      expect(tester.getRect(photo),rect);
      // Sampling a different fully visible swatch from the current offset
      // must not shift the rail; a user choice wins over an outstanding sample.
      await sample(3);await tester.pumpAndSettle();
      expect(controller.offset,closeTo(target,.01));
      await tester.tap(photo);await tester.pump();
      await tester.tap(find.byTooltip(app.tr('Green')));await tester.pumpAndSettle();
      requests.last.complete(8);await tester.pumpAndSettle();
      expect(find.text(app.tr('Green')),findsOneWidget);
      expect(controller.offset,closeTo(target,.01));
      if(!reduced&&!power){
        // An explicit swatch tap can also interrupt a reveal already
        // running, rather than carrying the newly selected band away.
        await sample(8);await tester.pump();await tester.pump(const Duration(milliseconds:45));
        final underway=controller.offset;
        expect(underway,inExclusiveRange(target,controller.position.maxScrollExtent));
        visible('Green');
        // Invoke the swatch action while the reveal is in flight. A real
        // first tap can be consumed by the Scrollable to stop its motion.
        final swatch=find.ancestor(of:find.byTooltip(app.tr('Green')),matching:find.byType(IconButton));
        tester.widget<IconButton>(swatch).onPressed!();await tester.pumpAndSettle();
        expect(controller.offset,closeTo(underway,.01));
        expect(find.text(app.tr('Green')),findsOneWidget);
      }
      // A swatch behind the leading edge comes back only far enough.
      await sample(0);await tester.pumpAndSettle();
      expect(controller.offset,0);visible('Red');
      expect(find.text(app.tr('Red')),findsOneWidget);
      expect(tester.getRect(photo),rect);
      expect(proofs,proofCount);expect(renders,renderCount);expect(writes,writeCount);
      expect(coordinates.every((c)=>c['x']==coordinates.first['x']&&c['y']==coordinates.first['y']),isTrue);
      expect(coordinates.first['x'],inInclusiveRange(599,600));expect(coordinates.first['y'],inInclusiveRange(799,800));
      await tap(find.text(app.tr('Apply')));
      expect(find.widgetWithText(AppBar,app.tr('Mixer')),findsNothing);
      expect(renders,renderCount);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
