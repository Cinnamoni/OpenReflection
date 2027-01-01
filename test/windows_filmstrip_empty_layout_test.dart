// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'windows_original_render_compare_test.dart' show fullFrame;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])
    testWidgets('Windows empty filmstrip filter preserves canvas and restores names ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const target='1700000000000';
      final png=onePixelPng(),frame=fullFrame(),calls=<MethodCall>[],saved=<String,String>{};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':language};
          case 'projects':return [[target,1700000000000,png],for(final id in saved.keys)[id,1700000000001,png]];
          case 'list':case 'smartImage':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return frame;
          case 'saveProject':
            final args=call.arguments as Map;saved[args['id'] as String]=args['state'] as String;return true;
          case 'draft':return {'texture':300};
          case 'render':return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> settle()async{
        await tester.pump();await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
      }
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await settle();
        expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await settle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      final card=find.byKey(const ValueKey('windows-filmstrip-card-$target'));
      final name=find.byKey(const ValueKey('windows-filmstrip-name-$target'));
      final strip=find.byKey(const ValueKey('windows-editor-filmstrip'));
      final empty=find.byKey(const ValueKey('windows-filmstrip-empty'));
      final showAll=find.byKey(const ValueKey('windows-filmstrip-show-all'));
      final canvas=find.byKey(const ValueKey('windows-canvas-pane'));
      final size=find.byKey(const ValueKey('windows-filmstrip-size'));
      Future<void> menu(String label)async{
        expect(card.hitTestable(),findsOneWidget);
        await tester.tap(card,buttons:kSecondaryMouseButton);await settle();
        await tap(find.widgetWithText(CheckedPopupMenuItem<String>,app.tr(label)));
      }
      await menu('Show names');
      expect(name,findsOneWidget);
      expect(tester.widget<Text>(name).style!.fontSize,
        Theme.of(tester.element(name)).textTheme.bodySmall!.fontSize);
      for(final (label,height) in [('Small',68.0),('Large',116.0)]){
        if(label=='Large'){
          tester.view.physicalSize=const Size(1080,720);
          tester.platformDispatcher.textScaleFactorTestValue=1.25;
          await settle();
        }
        await tap(size);
        await tap(find.widgetWithText(CheckedPopupMenuItem<int>,app.tr(label)));
        expect(tester.getSize(strip).height,height);
        final proof=tester.getRect(canvas),original=Map.of(saved);
        calls.clear();
        await menu('Favourites only');
        expect(strip,findsNothing);expect(empty,findsOneWidget);
        expect(tester.getSize(empty).height,height);
        expect(tester.getRect(canvas),proof);
        expect(find.descendant(of:empty,matching:find.text(app.tr('No favourites yet'))),findsOneWidget);
        expect(showAll.hitTestable(),findsOneWidget);
        await tap(showAll);
        expect(empty,findsNothing);expect(strip,findsOneWidget);
        expect(tester.getRect(canvas),proof);
        expect(name,findsOneWidget);expect(saved,original);
        expect(calls.where((c)=>['saveProject','render','draft','libraryEdit','libraryPin'].contains(c.method)),isEmpty);
        expect(tester.takeException(),isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
