// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,large,contrast) in [(false,false,false,false),(true,false,false,false),(false,true,false,false),(false,false,true,false),(false,false,false,true)]){
    testWidgets('Editor tray exposes only the current controls during section changes (reduced=$reduced,power=$power,large=$large,contrast=$contrast)',(tester)async{
      tester.view.physicalSize=const Size(390,844);
      tester.view.devicePixelRatio=1;tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final semantics=tester.ensureSemantics();
      try{
        final png=onePixelPng();
        int renders=0,drafts=0;final saved=<Map>[];
        final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(app.bridge,(call)async{
          switch(call.method){
            case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
              'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],
              'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
            case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'appearance':large?'Light':'Dark','highContrast':contrast,
              if(power)'renderBudget':'Power saving'};
            case 'projects':case 'list':return [];
            case 'pick':return true;
            case 'source':return [77,800,1000,1];
            case 'saveProject':saved.add(Map.of(call.arguments as Map));return true;
            case 'snapshot':return png;
            case 'draft':drafts++;return {'texture':300};
            case 'render':renders++;return {'texture':1200,'thumb':png};
          }
          return null;
        });
        addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
        app.main();await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
        final frame=find.byTooltip('Frame options'),rotate=find.byTooltip('Rotate');
        expect(frame.hitTestable(),findsOneWidget);
        expect(rotate,findsOneWidget);
        final color=find.widgetWithText(TextButton,app.tr('Color')),dither=find.widgetWithText(TextButton,'Dither');
        final beforeRenders=renders,beforeDrafts=drafts,beforeSaves=saved.length;
        final dock=tester.getRect(frame);
        final reveal=find.byKey(const ValueKey('editor-options-reveal'));
        double opacity()=>tester.widget<Opacity>(reveal).opacity;
        expect(opacity(),1,reason:'Opening the editor does not replay a section transition');
        await tester.ensureVisible(color);await tester.pumpAndSettle();
        await tester.tap(color);await tester.pump();
        print('TRAY reduced=$reduced power=$power large=$large old options=${frame.evaluate().length} rotate=${rotate.evaluate().length} old semantics=${find.bySemanticsLabel('Frame options').evaluate().length}');
        expect(frame,findsNothing,reason:'The outgoing control must not remain mounted or accessible');
        expect(rotate,findsNothing);
        expect(find.bySemanticsLabel('Frame options'),findsNothing);
        final colorOptions=find.byTooltip('Colour options');
        expect(colorOptions.hitTestable(),findsOneWidget);
        expect(tester.getRect(colorOptions),dock);
        if(reduced||power||contrast)expect(opacity(),1);
        else{
          expect(opacity(),closeTo(.72,.01));
          await tester.pump();await tester.pump(const Duration(milliseconds:45));
          expect(opacity(),inExclusiveRange(.72,1));
        }
        // Retarget before the first reveal has settled; only the latest
        // controls may receive input, even at the first visible frame.
        if(dither.hitTestable().evaluate().isEmpty){
          await tester.ensureVisible(dither);await tester.pumpAndSettle();
        }
        final rail=find.descendant(of:find.byKey(const ValueKey('editor-controls-panel')),matching:
          find.byWidgetPredicate((w)=>w is SingleChildScrollView&&w.scrollDirection==Axis.horizontal));
        final visible=tester.getRect(rail),target=tester.getRect(dither);
        await tester.tapAt(target.intersect(visible).center);await tester.pump();
        expect(colorOptions,findsNothing);
        expect(find.bySemanticsLabel('Colour options'),findsNothing);
        final finish=find.byTooltip('Dither options');
        expect(finish.hitTestable(),findsOneWidget);
        expect(tester.getRect(finish),dock);
        if(reduced||power||contrast)expect(opacity(),1);
        else expect(opacity(),closeTo(.72,.01));
        expect(renders,beforeRenders);expect(drafts,beforeDrafts);expect(saved.length,beforeSaves);
        await tester.tap(finish);await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('option-panel-Dither')),findsOneWidget);
        expect(renders,beforeRenders);expect(drafts,beforeDrafts);
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }finally{semantics.dispose();}
    });
  }
}
