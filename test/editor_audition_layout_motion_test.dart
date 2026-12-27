// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (large,reduced,power) in [(false,false,false),(true,true,false),(false,false,true)]){
    testWidgets('Audition keeps artwork and cards aligned when names wrap (large=$large,reduced=$reduced,power=$power)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      int proofs=0, renders=0, thumbRequests=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','Seascape'],
            'defaultColor':1,'Color':['Off','Skipper','Amber Light'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark','renderBudget':power?'Power saving':'Balanced'};
          case 'setting':case 'saveProject':return true;
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'inkProof':return png;
          case 'optionPreview':
            if(call.arguments['proofSlot']=='audition'){proofs++;return {'texture':90};}
            if(call.arguments['previewWidth']==120)thumbRequests++;
            return png;
          case 'render':renders++;return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'smartImage':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
        await tester.pumpAndSettle();expect(f.hitTestable(),findsWidgets);
        await tester.tap(f.hitTestable().last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      await tap(find.text('Profile'));
      await tap(find.byTooltip('Profile options'));
      await tap(find.byTooltip('Try options live'));
      expect(find.widgetWithText(AppBar,'Try options live'),findsOneWidget);
      final strip=find.byWidgetPredicate((w)=>w is ListView&&w.scrollDirection==Axis.horizontal);
      final photos=find.descendant(of:strip,matching:find.byType(Image));
      final first=photos.at(0),second=photos.at(1),third=photos.at(2);
      expect(first,findsOneWidget);expect(second,findsOneWidget);
      final firstRect=tester.getRect(first),secondRect=tester.getRect(second),thirdRect=tester.getRect(third);
      debugPrint('Audition tile artwork heights: ${firstRect.height} and ${secondRect.height} and ${thirdRect.height}');
      final viewer=find.byType(InteractiveViewer);
      final before=tester.getRect(viewer);
      final requests=thumbRequests,beforeRenders=renders;
      final choice=find.descendant(of:strip,matching:find.text('Anime Classic'));
      await tap(choice);
      final after=tester.getRect(viewer);
      debugPrint('Audition preview changed from $before to $after');
      expect(after,before,reason:'Changing only the option must not resize or move the large proof');
      expect(firstRect.height,closeTo(secondRect.height,.1),reason:'Filmstrip artwork uses one aligned height');
      expect(firstRect.height,closeTo(thirdRect.height,.1));
      expect(tester.getRect(first),firstRect);
      expect(tester.getRect(second),secondRect);
      expect(find.ancestor(of:choice,matching:find.byType(Semantics)).evaluate()
        .any((e)=>(e.widget as Semantics).properties.selected==true),isTrue);
      final material=tester.widget<Material>(find.ancestor(of:choice,matching:find.byWidgetPredicate((w)=>
        w is Material&&w.shape is RoundedRectangleBorder)).first);
      expect(material.animationDuration,reduced||power?Duration.zero:const Duration(milliseconds:140));
      expect(proofs,2);expect(renders,beforeRenders);expect(thumbRequests,requests);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
