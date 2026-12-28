// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,grid,searchOnly) in [(false,false,true,true),(true,false,true,true),(false,true,true,true),(false,false,false,true),(false,false,true,false)]){
    testWidgets('Catalogue favourite uses one stable glyph and respects motion preferences (reduced=$reduced,power=$power,grid=$grid,search=$searchOnly)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng(),shelves=<Map>[];
      int previews=0,renders=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Skipper Balanced','Skipper Refined','Skipper Ideal'],
            'Color':['Off','Skipper','Skipper Refined','Ideal'],'defaultColor':1,'Dither':['Profile default','Skipper Balanced'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':reduced?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;return {'texture':33};
          case 'draft':return {'texture':22};
          case 'snapshot':return png;
          case 'smartImage':return [];
          case 'optionPreview':previews++;return png;
          case 'optionShelf':shelves.add(jsonDecode(call.arguments as String));return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        expect(f.last.hitTestable(),findsOneWidget);
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Profile'));await tap(find.byTooltip('Profile options'));
      await tap(find.byKey(const ValueKey('option-choice-Profile')));
      await tap(find.byTooltip('Thumbnail size'));await tap(find.text(grid?'Large thumbnails':'List view'));
      if(searchOnly){await tester.enterText(find.byType(TextField),'Skipper Refined');await tester.pumpAndSettle();}
      final favourite=find.byTooltip('Favourite Skipper Balanced');
      if(favourite.evaluate().isEmpty)await tester.scrollUntilVisible(favourite,150,scrollable:find.byType(Scrollable).last);
      await tester.ensureVisible(favourite);await tester.pumpAndSettle();
      expect(favourite.hitTestable(),findsOneWidget);
      final buttonBefore=tester.getRect(favourite),beforeRender=renders,beforePreviews=previews;
      await tester.tap(favourite);await tester.pump();await tester.pump();
      final selected=find.byTooltip('Remove Skipper Balanced from favourites');
      expect(selected,findsOneWidget);
      final heart=find.descendant(of:selected,matching:find.byIcon(Icons.favorite));
      final outline=find.descendant(of:selected,matching:find.byIcon(Icons.favorite_border));
      print('CATALOGUE reduced=$reduced power=$power grid=$grid hearts=${heart.evaluate().length} outlines=${outline.evaluate().length}');
      expect(heart,findsOneWidget);
      expect(outline,findsNothing,reason:'The new glyph should appear immediately without overlapping an outdated heart.');
      expect(tester.getRect(selected),buttonBefore);
      final motion=find.descendant(of:selected,matching:find.byKey(const ValueKey('catalogue-favourite-motion')));
      double scale()=>tester.widget<Transform>(motion).transform.storage[0];
      final first=scale();await tester.pump(const Duration(milliseconds:50));final middle=scale();
      if(reduced||power){expect(first,1);expect(middle,1);}
      else{expect(first,closeTo(.90,.01));expect(middle,inExclusiveRange(.90,1));}
      await tester.pumpAndSettle();expect(scale(),1);
      expect(tester.getRect(selected),buttonBefore);
      expect(shelves,hasLength(1));expect(shelves.single['stars/Profile'],['Skipper Refined']);
      expect(previews,beforePreviews);expect(renders,beforeRender);
      await tester.tap(selected);await tester.pump();await tester.pump();
      expect(find.descendant(of:favourite,matching:find.byIcon(Icons.favorite_border)),findsOneWidget);
      expect(find.descendant(of:favourite,matching:find.byIcon(Icons.favorite)),findsNothing);
      await tester.pumpAndSettle();
      expect(shelves,hasLength(2));expect(shelves.last['stars/Profile'],isEmpty);
      expect(previews,beforePreviews);expect(renders,beforeRender);
      expect(tester.getRect(favourite),buttonBefore);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
