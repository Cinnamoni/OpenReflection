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
  for(final removing in [false,true]) for(final accepted in [false,true]){
    testWidgets('Backgrounding during a bookmark write preserves persisted bookmarks (removing=$removing, accepted=$accepted)',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      Completer<bool>? hold;
      final saves=<Map>[];
      String? persisted;
      Map last={};
      int renders=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime','Manga','People'],
            'defaultColor':1,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Natural'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'optionPreview':return png;
          case 'saveProject':
            final args=Map.of(call.arguments as Map);saves.add(args);
            final ok=hold==null?true:await hold!.future;
            if(ok)persisted=args['state'] as String;
            return ok;
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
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
      final toolsButton=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Tools');
      Future<void> openVersion()async{
        await tap(find.byTooltip('Tools'));await tap(find.text('History'));
        await tap(find.text('1 · Start'));
      }
      List bookmarks(Map save)=>jsonDecode(save['state'])['bookmarks'] as List;
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Fill'));await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
      final source=saves.last['id'],before=Map.of(last),beforeRenders=renders;
      if(removing){
        await openVersion();await tap(find.text('Bookmark'));
        expect(bookmarks(saves.last),hasLength(1));
      }
      final action=removing?'Remove bookmark':'Bookmark';
      hold=Completer<bool>();
      await openVersion();await tap(find.text(action));
      expect(bookmarks(saves.last),hasLength(removing?0:1));
      final attempt=saves.last;
      final count=saves.length;
      // Inactive/paused lifecycle events normally flush the project. While
      // a bookmark transaction is outstanding these snapshots can contain
      // the tentative bookmark, even if that transaction later fails.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(tester.widget<IconButton>(toolsButton).onPressed,isNull);
      hold!.complete(accepted);hold=null;await tester.pumpAndSettle();
      expect((jsonDecode(persisted!)['bookmarks'] as List),hasLength(accepted?(removing?0:1):(removing?1:0)),
        reason:'Lifecycle must not persist a failed tentative bookmark snapshot');
      expect(saves,hasLength(count),reason:'The bookmark transaction already owns a native flush');
      expect(saves.last,attempt);
      expect(last,before);expect(renders,beforeRenders);
      final errorVisible=find.text('Could not save project. Please try again.').evaluate().isNotEmpty;
      await openVersion();
      if(accepted){
        expect(find.text(removing?'Bookmark':'Remove bookmark'),findsOneWidget);
        expect(errorVisible,isFalse);
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      }else{
        expect(find.text(action),findsOneWidget,reason:'A rejected bookmark write must roll back after backgrounding');
        expect(errorVisible,isTrue,reason:'Report the rejected save');
        await tap(find.text(action));
        expect(bookmarks(saves.last),hasLength(removing?0:1));
      }
      expect((jsonDecode(persisted!)['bookmarks'] as List),hasLength(removing?0:1));
      expect(saves.last['id'],source);
      expect(last,before);expect(renders,beforeRenders);
      expect(tester.widget<IconButton>(toolsButton).onPressed,isNotNull);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
