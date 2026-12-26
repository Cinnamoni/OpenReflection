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
  for(final removing in [false,true]){
    testWidgets('History bookmark save failure remains retryable (removing=$removing)',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      Completer<bool>? hold;
      final saves=<Map>[];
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
          case 'saveProject':saves.add(Map.of(call.arguments as Map));return hold==null?true:await hold!.future;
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
      // Before the fix, opening History again supersedes the pending visit.
      // A declined write then leaves an unsaved checkbox state in memory.
      final wasEnabled=tester.widget<IconButton>(toolsButton).onPressed!=null;
      if(wasEnabled){
        await tap(find.byTooltip('Tools'));await tap(find.text('History'));
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      }
      hold!.complete(false);hold=null;await tester.pumpAndSettle();
      expect(saves.last,attempt);
      expect(last,before);expect(renders,beforeRenders);
      final errorVisible=find.text('Could not save project. Please try again.').evaluate().isNotEmpty;
      await openVersion();
      expect(find.text(action),findsOneWidget,reason:'A rejected bookmark write must roll back even if another History visit was attempted');
      expect(errorVisible,isTrue,reason:'Report the rejected save');
      expect(wasEnabled,isFalse,reason:'No overlapping mutation while the bookmark save is pending');
      await tap(find.text(action));
      expect(bookmarks(saves.last),hasLength(removing?0:1));
      expect(saves.last['id'],source);
      expect(last,before);expect(renders,beforeRenders);
      expect(tester.widget<IconButton>(toolsButton).onPressed,isNotNull);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
