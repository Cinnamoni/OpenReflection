// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final desktop in [false,true]){
    testWidgets('Home stacks retain the full variation family and other shelves ($desktop)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      f.size(tester,desktop?const Size(1280,800):const Size(390,844));
      Map stacks={'2':[['sent/a','sent/b']]};
      bool reject=true;
      final opened=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':return [for(int i=1;i<=3;i++)['p$i',1700000000000-i,f.png,100,1]];
          case 'homeGroups':return jsonEncode({'stacks':stacks,'originals':{'p1':'p1','p2':'p1'},
            'photos':[for(int i=1;i<=2;i++){'kind':'favorite','id':'f$i','project':'p$i','date':1700000000000-i},
              for(final id in ['a','b']){'kind':'sent','id':id,'date':1700000000000}]});
          case 'list':return call.arguments==true?['f1','f2']:['a','b'];
          case 'libraryStacks':
            if(reject)return false;
            stacks=jsonDecode(call.arguments as String);return true;
          case 'openProject':opened.add(call.arguments as String);return null;
          case 'thumb':case 'projectThumb':case 'homeOriginal':return f.png;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      Finder card(int i)=>find.byKey(ValueKey('home-open-project-p$i'));
      Finder handle(int i)=>find.byKey(ValueKey('home-stack-project/p$i'));
      await tester.ensureVisible(card(1));await tester.pumpAndSettle();
      expect(card(2),findsNothing);
      expect(tester.getSize(handle(3)),const Size.square(48));
      Future<void> drop()async{
        final start=tester.getCenter(desktop?card(3):handle(3)),end=tester.getCenter(card(1));
        final drag=await tester.startGesture(start,kind:desktop?PointerDeviceKind.mouse:PointerDeviceKind.touch);
        await drag.moveTo(Offset.lerp(start,end,.4)!);await tester.pump();
        await drag.moveTo(end);await tester.pump();
        await drag.up();await tester.pumpAndSettle();
      }
      await drop();
      expect(find.text('Could not save stacks'),findsOneWidget);
      expect(card(3),findsOneWidget);
      await tester.pump(const Duration(seconds:10));await tester.pumpAndSettle();
      reject=false;await drop();
      expect(stacks['0'],[['project/p1','project/p3','project/p2']]);
      expect(stacks['2'],[['sent/a','sent/b']]);
      expect(card(3),findsNothing);
      await tester.tap(card(1));await tester.pumpAndSettle();
      final folder=find.byKey(const ValueKey('stack-folder'));
      Finder item(String id)=>find.byKey(ValueKey('stack-item-$id'));
      expect(folder,desktop?findsNothing:findsOneWidget);
      expect(desktop?card(3):item('project/p3'),findsOneWidget);
      if(!desktop){
        expect(card(3),findsNothing);
        expect(item('project/p2'),findsNothing);
        await tester.tapAt(const Offset(4,4));await tester.pumpAndSettle();
        expect(folder,findsNothing);
      }
      await tester.tap(handle(1));await tester.pumpAndSettle();
      if(!desktop)await tester.tap(find.byKey(const ValueKey('stack-options-project/p1')));await tester.pumpAndSettle();
      await tester.tap(find.text('Unstack'));await tester.pumpAndSettle();
      expect(stacks['0'],isEmpty);
      final tab=find.byKey(const ValueKey('home-favourites'));
      await tester.ensureVisible(tab);await tester.tap(tab);await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-saved-photo-f2')),findsNothing);
      await tester.tap(find.byKey(const ValueKey('home-saved-photo-f1')));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('variation-favorite/f2')),findsOneWidget);
      await tester.tap(find.byTooltip('Close').last);await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
      final first=find.byKey(const ValueKey('home-saved-photo-a'));
      final second=find.byKey(const ValueKey('home-saved-photo-b'));
      await tester.ensureVisible(first);await tester.pumpAndSettle();
      expect(second,findsNothing);
      await tester.tap(first);await tester.pumpAndSettle();
      if(desktop){
        expect(second,findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('home-stack-sent/a')));await tester.pumpAndSettle();
        await tester.tap(find.text('Collapse stack'));
      }else{
        expect(item('sent/b'),findsOneWidget);
        await tester.tap(find.descendant(of:folder,matching:find.byTooltip('Close')));
      }
      await tester.pumpAndSettle();
      expect(second,findsNothing);
      await tester.tap(find.byKey(const ValueKey('home-recent')));await tester.pumpAndSettle();
      await tester.tap(handle(3));await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('variation-project/p1')));await tester.pumpAndSettle();
      expect(card(3),findsNothing);
      await tester.tap(card(1));await tester.pumpAndSettle();
      expect(desktop?card(3):item('project/p3'),findsOneWidget);
      await tester.tap(desktop?card(1):item('project/p1'));await tester.pumpAndSettle();
      expect(folder,findsNothing);
      await tester.tap(find.byKey(const ValueKey('variation-project/p2')));await tester.pumpAndSettle();
      expect(opened,['p2']);
      await tester.tap(find.text('Cancel').last);await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }

  for(final (mode,reduced) in [('Full',false),('Full',true),('Off',false),('Minimal',false),('Adaptive',false)])
    testWidgets('Android stack menu closes before folder and metadata write ($mode,$reduced)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.android;
      try{
        f.size(tester,const Size(390,844));
        tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        Map stacks={'0':[['project/p1','project/p2']]};
        var menuExited=false,folderExited=false,overlap=false;
        final writes=<Map>[];
        f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
          switch(call.method){
            case 'claimLaunchAnimation':return false;
            case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':mode,'motionConstrained':false};
            case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
              'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
              'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
            case 'projects':return [for(int i=1;i<=3;i++)['p$i',1700000000000-i,f.png,100,1]];
            case 'homeGroups':return jsonEncode({'stacks':stacks,'photos':[]});
            case 'list':return [];
            case 'libraryStacks':
              if(!menuExited||!folderExited)overlap=true;
              stacks=jsonDecode(call.arguments as String);writes.add(stacks);return true;
            case 'thumb':case 'projectThumb':case 'homeOriginal':return f.png;
          }
          return null;
        });
        app.main();await tester.pumpAndSettle();
        final cover=find.byKey(const ValueKey('home-open-project-p1'));
        await tester.ensureVisible(cover);await tester.pumpAndSettle();
        await tester.tap(cover);await tester.pumpAndSettle();
        final folder=find.byKey(const ValueKey('stack-folder'));
        final folderRoute=ModalRoute.of(tester.element(folder))!;
        folderRoute.completed.then((_)=>folderExited=true);
        await tester.tap(find.byKey(const ValueKey('stack-options-project/p1')));
        await tester.pumpAndSettle();
        final action=find.text('Unstack');
        final menuRoute=ModalRoute.of(tester.element(action))!;
        menuRoute.completed.then((_)=>menuExited=true);
        final normal=!reduced&&(mode=='Full'||mode=='Adaptive');
        expect(menuRoute.transitionDuration,normal?const Duration(milliseconds:140):Duration.zero);
        expect(writes,isEmpty);
        await tester.tap(action);await tester.pump();
        for(int i=0;i<80;i++){
          if(!menuExited&&folderRoute.animation!.status==AnimationStatus.reverse)overlap=true;
          if(writes.isNotEmpty)break;
          await tester.pump(const Duration(milliseconds:10));
        }
        await tester.pumpAndSettle();
        expect(menuExited,isTrue);
        expect(folderExited,isTrue);
        expect(overlap,isFalse);
        expect(writes,[{'0':[]}]);
        expect(folder,findsNothing);
        expect(find.byKey(const ValueKey('home-open-project-p2')),findsOneWidget);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;
      }
    });
}
