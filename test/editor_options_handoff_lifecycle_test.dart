// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (tool,catalogue) in [('Try options live',false),('Compare colours',false),('Mixer',false),('Try options live',true)]){
    testWidgets('Editor $tool waits for a fresh foreground request (catalogue=$catalogue)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      final png=onePixelPng();
      int renders=0,previews=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime'],'Color':['Off','Skipper','Amber Light'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':jsonEncode({}),'proEdit':true,'animationMode':'Full'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200};
          case 'draft':return {'texture':300};
          case 'optionPreview':
            if(call.arguments['proofSlot']=='audition'){previews++;return {'texture':90};}
            return png;
          case 'inkProof':previews++;return {'texture':call.arguments['proofSlot']=='a'?91:92};
          case 'snapshot':return png;
          case 'smartImage':return [];
          case 'saveProject':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder finder)async{
        await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
        expect(finder.last.hitTestable(),findsOneWidget);
        await tester.tap(finder.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
      final before=Map.of(last),count=renders;
      final incoming=tool=='Compare colours'?find.byType(app.ColourComparison,skipOffstage:false)
        :find.widgetWithText(AppBar,tool,skipOffstage:false);
      final group=tool=='Try options live'?'Looks':'Color';
      Future<Finder> action({required bool panelOpen})async{
        if(!panelOpen){
          await tap(find.text(app.tr(group)));await tap(find.byTooltip('${app.tr(group)} options'));
        }
        if(catalogue){
          await tap(find.byKey(const ValueKey('option-choice-Profile')));
          return find.descendant(of:find.byType(BottomSheet).last,matching:find.byTooltip(tool));
        }
        if(tool=='Mixer'){
          final advanced=find.widgetWithText(ExpansionTile,'Advanced colour');
          if(advanced.evaluate().isEmpty){
            await tester.scrollUntilVisible(advanced,140,
              scrollable:find.descendant(of:find.byKey(const ValueKey('option-panel-Color')),
                matching:find.byType(Scrollable)).first);
          }
          // The editor intentionally remembers whether this section is
          // expanded when opening the next panel.
          if(!tester.widget<ExpansionTile>(advanced).initiallyExpanded)await tap(advanced);
        }
        return tool=='Try options live'?find.byTooltip(tool):find.text(tool);
      }
      final trigger=await action(panelOpen:false);
      await tester.ensureVisible(trigger.last);await tester.pumpAndSettle();
      expect(trigger.last.hitTestable(),findsOneWidget);
      final nativeBefore=previews;
      await tester.tap(trigger.last);
      // Android loses focus before the departing panel/catalogue has
      // finished its 140ms exit. Its successor must not appear on return.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();await tester.pumpAndSettle();
      expect(incoming,findsNothing,reason:'A delayed handoff cannot present a new tool while inactive');
      expect(previews,nativeBefore);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(incoming,findsNothing);
      expect(last,before);expect(renders,count);
      // A fresh tap still reaches exactly one live tool on the same photo.
      final retry=await action(panelOpen:catalogue);
      await tap(retry);
      expect(incoming,findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(incoming,findsNothing);
      expect(last,before);expect(renders,count);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
