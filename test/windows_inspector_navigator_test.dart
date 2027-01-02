// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadLanguagePacks);
  for(final language in ['en','ar']){
    testWidgets('Windows inspector navigator supports mouse and keyboard without editing ($language)',(tester)async{
      tester.view.physicalSize=const Size(1440,960);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(()=>app.selectAppLanguage('en'));
      final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGMMKF/MwMDAwMDAxAAD2FgANjEBci055h0AAAAASUVORK5CYII=');
      int renders=0,drafts=0,snapshots=0,writes=0;
      Map recipe={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':case 'list':case 'smartImage':return [];
          case 'pick':case 'releaseSource':return true;
          case 'saveProject':writes++;return true;
          case 'source':return [-1,800,1000,1];
          case 'snapshot':snapshots++;return png;
          case 'draft':drafts++;return null;
          case 'render':renders++;recipe=Map.of(call.arguments as Map);return {'bytes':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      Finder by(String key)=>find.byKey(ValueKey(key));
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      try{
        app.main();await tester.pumpAndSettle();
        await tap(by('home-choose-photo'));
        await tester.pump(const Duration(seconds:1));
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:100)));
        await tester.pumpAndSettle();
        final proof=by('editor-byte-proof'),map=by('windows-navigator-map'),region=by('windows-navigator-region');
        expect(proof,findsOneWidget);expect(map,findsNothing);expect(renders,greaterThan(0));
        final initial=(renders,drafts,snapshots,writes),before=Map.of(recipe);
        final approved=(tester.widget<Image>(proof).image as MemoryImage).bytes;
        await tap(by('windows-canvas-zoom'));await tap(by('windows-zoom-2.0'));
        final list=find.byKey(const PageStorageKey('windows-adjustment-list'));
        await tester.scrollUntilVisible(map,260,scrollable:find.descendant(of:list,matching:find.byType(Scrollable)).first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(map);await tester.pumpAndSettle();
        expect(map.hitTestable(),findsOneWidget);
        final bounds=tester.getRect(map);
        expect(bounds.size,const Size(108,144));
        final first=tester.getRect(region);
        expect(first.width,closeTo(bounds.width/2,.01));expect(first.height,closeTo(bounds.height/2,.01));
        expect(first.center.dx,closeTo(bounds.center.dx,.01));expect(first.center.dy,closeTo(bounds.center.dy,.01));
        await tester.tapAt(bounds.topLeft+Offset(bounds.width*.25,bounds.height*.5));
        await tester.pumpAndSettle();
        expect(Focus.of(tester.element(map)).hasFocus,isTrue);
        final left=tester.getRect(region);
        expect(left.left,closeTo(bounds.left,.01));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);await tester.pumpAndSettle();
        final right=tester.getRect(region);
        expect(right.center.dx-left.center.dx,closeTo(bounds.width/8,.01));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);await tester.pumpAndSettle();
        final down=tester.getRect(region);
        expect(down.center.dy-right.center.dy,closeTo(bounds.height/8,.01));
        expect(down.center.dx,closeTo(right.center.dx,.01));
        expect(tester.getRect(map),bounds);
        expect((renders,drafts,snapshots,writes),initial);expect(recipe,before);
        expect(identical((tester.widget<Image>(proof).image as MemoryImage).bytes,approved),isTrue);
        await tap(by('windows-canvas-zoom'));await tap(by('windows-zoom-1.0'));
        expect(map,findsNothing);expect((renders,drafts,snapshots,writes),initial);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());app.selectAppLanguage('en');
      }
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
