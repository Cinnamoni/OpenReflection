// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,reduced) in [('Full',false),('Off',false),('Full',true),('Minimal',false)]){
    testWidgets('Compare presentation menu and ink guide use one transition ($mode, reduced=$reduced)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      int renders=0,proofs=0,snapshots=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','animationMode':mode,'motionConstrained':false};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200};
          case 'draft':return {'texture':300};
          case 'optionPreview':return png;
          case 'snapshot':snapshots++;return png;
          case 'inkProof':proofs++;return png;
          case 'saveProject':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder finder)async{
        await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
        await tester.tap(finder.last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));await tap(find.text('Pin A'));
      await tap(find.text('Fit'));await tap(find.text('A/B'));
      expect(find.widgetWithText(AppBar,'Compare'),findsOneWidget);
      final before=Map.of(last),counts=[renders,proofs,snapshots];
      final button=find.byWidgetPredicate((w)=>w is PopupMenuButton<int>&&w.tooltip=='Compare');
      final menu=find.widgetWithText(PopupMenuItem<int>,'How E Ink works',skipOffstage:false);
      final sheet=find.byType(BottomSheet,skipOffstage:false);
      await tap(button);
      final popup=ModalRoute.of(tester.element(menu))!;
      final conserve=reduced||mode!='Full';
      final duration=popup.transitionDuration;
      await tester.tap(menu);await tester.pump();
      var overlap=menu.evaluate().isNotEmpty&&sheet.evaluate().isNotEmpty;
      for(var i=0;i<12;i++){
        await tester.pump(const Duration(milliseconds:35));
        overlap|=menu.evaluate().isNotEmpty&&sheet.evaluate().isNotEmpty;
      }
      await tester.pumpAndSettle();
      expect(sheet,findsOneWidget);
      expect(menu,findsNothing);
      expect(find.text('From top to bottom'),findsOneWidget);
      print('COMPARE menu $mode reduced=$reduced duration=$duration overlap=$overlap');
      expect(overlap,isFalse);
      expect(duration,conserve?Duration.zero:const Duration(milliseconds:140));
      final controller=tester.widget<BottomSheet>(sheet).animationController!;
      expect(controller.duration,conserve?Duration.zero:const Duration(milliseconds:180));
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(sheet,findsNothing);
      expect(find.widgetWithText(AppBar,'Compare'),findsOneWidget);
      final axis=find.byKey(const ValueKey('compare-axis'));
      expect(axis,findsOneWidget);
      // Selecting a different presentation preserves the split proof until
      // the popup exits, and cancelling a later choice changes nothing.
      await tap(button);
      final flip=find.widgetWithText(PopupMenuItem<int>,'Flip print',skipOffstage:false);
      await tester.tap(flip);await tester.pump();
      if(!conserve&&flip.evaluate().isNotEmpty)expect(axis,findsOneWidget);
      await tester.pumpAndSettle();
      expect(axis,findsNothing);
      await tap(button);await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(axis,findsNothing);
      await tap(button);await tap(find.text('Split view'));
      expect(axis,findsOneWidget);
      expect(last,before);
      expect([renders,proofs,snapshots],counts);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(),isNull);
    });
  }
}
