// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (action,reduced,power,large) in [
    ('Preview',false,false,false),('Send',false,false,false),('Compare',false,false,false),
    ('Preview',false,false,true),('Preview',true,false,false),('Preview',false,true,false),
  ]){
    testWidgets('Library $action completes outgoing motion before the next page ($reduced,$power,$large)',(tester)async{
      f.size(tester,large?const Size(320,780):const Size(390,844),scale:large?2:1);
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final proofs=<String>[],reviews=<String>[],edits=<String>[];
      int sends=0,writes=0;
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
            if(power)'renderBudget':'Power saving'};
          case 'projects':return [['a',1700000000000,f.png,100,1],['b',1699990000000,f.png,100,1]];
          case 'libraryIndex':return jsonEncode({'tags':{'a':{'name':'Sunflower study'},'b':{'name':'Ocean study'}},'photos':[],'trash':[]});
          case 'list':return [];
          case 'libraryEdit':edits.add(call.arguments as String);return jsonEncode(app.editorDefaults(1));
          case 'libraryProof':proofs.add(call.arguments['id'] as String);return f.png;
          case 'libraryReview':reviews.add(call.arguments['id'] as String);return f.png;
          case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
          case 'saveProject':case 'libraryPin':case 'libraryTrash':writes++;return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
      final a=find.byKey(const ValueKey('record-project/a')),b=find.byKey(const ValueKey('record-project/b'));
      if(action=='Compare'){
        await tester.longPress(a);await tester.pumpAndSettle();
        await tester.tap(b);await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton,'Actions'));await tester.pumpAndSettle();
      }else{
        await tester.ensureVisible(a);await tester.pumpAndSettle();
        await tester.tap(a);await tester.pumpAndSettle();
      }
      final choice=find.widgetWithText(ListTile,action);
      // At double text size the sheet can defer building the Preview row.
      if(large){
        final list=find.descendant(of:find.byType(BottomSheet),matching:find.byType(Scrollable));
        await tester.scrollUntilVisible(choice,120,scrollable:list);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(choice);await tester.pumpAndSettle();
      final sheet=ModalRoute.of(tester.element(choice))! as ModalBottomSheetRoute;
      expect(sheet.sheetAnimationStyle!.duration,reduced||power?Duration.zero:const Duration(milliseconds:180));
      final incoming=action=='Send'?find.byType(app.Review,skipOffstage:false):
        find.byType(InteractiveViewer,skipOffstage:false);
      Future<(bool,bool)> sample(Finder trigger,ModalRoute<dynamic> leaving,Finder next,int Function() requests)async{
        final old=leaving.animation!,before=requests();
        bool overlap=false,prepared=false;
        await tester.tap(trigger);await tester.pump();
        void examine(){
          if(old.status==AnimationStatus.reverse){
            prepared|=requests()>before;
            for(final e in next.evaluate()){
              final route=ModalRoute.of(e);
              overlap|=route!=null&&route!=leaving;
            }
          }
        }
        examine();
        for(int i=0;i<24;i++){await tester.pump(const Duration(milliseconds:25));examine();}
        await tester.pumpAndSettle();
        return (overlap,prepared);
      }
      final first=await sample(choice,sheet,incoming,()=>proofs.length+reviews.length);
      expect(incoming,findsWidgets);
      final page=ModalRoute.of(tester.element(incoming.first))!;
      expect(page.transitionDuration,reduced||power?Duration.zero:const Duration(milliseconds:240));
      final slide=find.ancestor(of:incoming.first,matching:find.byType(SlideTransition)).first;
      expect(find.ancestor(of:slide,matching:find.byType(FadeTransition)),findsNothing,
        reason:'The next photo page is opaque, not ghosted over Library');
      bool second=false;
      if(action!='Send'){
        if(action=='Compare'){
          await tester.tap(find.widgetWithText(ChoiceChip,'B'));await tester.pumpAndSettle();
        }
        final send=find.ancestor(of:find.text(action=='Compare'?'Send B':'Send'),matching:find.byWidgetPredicate((w)=>w is FilledButton)).first;
        final phase=await sample(send,page,find.byType(app.Review,skipOffstage:false),()=>reviews.length);
        second=phase.$1;
        expect(find.byType(app.Review),findsOneWidget);
        expect(ModalRoute.of(tester.element(find.byType(app.Review)))!.transitionDuration,
          reduced||power?Duration.zero:const Duration(milliseconds:240));
      }
      print('LIBRARY HANDOFF $action first=$first second=$second reduced=$reduced power=$power large=$large');
      expect(first.$1,isFalse,reason:'Photo page cannot slide over departing action sheet');
      expect(second,isFalse,reason:'Review cannot slide over departing proof or comparison');
      if(!reduced&&!power)expect(first.$2,isTrue,reason:'Prepare actual image while actions leave');
      expect(proofs,action=='Compare'?['a','b']:action=='Preview'?['a']:[]);
      expect(reviews,action=='Compare'?['b']:['a']);
      expect(edits,action=='Compare'?['a','b']:['a']);
      expect(sends,0);expect(writes,0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
