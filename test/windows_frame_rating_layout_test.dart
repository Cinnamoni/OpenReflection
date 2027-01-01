// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  const id='1700000000000-abcdef.e13';
  for(final language in ['en','ar'])testWidgets(
    'Windows frame rating stays explicit and readable at double text ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      addTearDown(()=>app.selectAppLanguage('en'));
      const wide=Size(1280,850);
      f.size(tester,wide);
      final feedback=<Map>[],unexpected=<String>[];
      bool exited=false,overlap=false;
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','learnAuto':true,'animationMode':'Full'};
          case 'projects':case 'list':return [];
          case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
            {'kind':'sent','id':id,'date':1700000000000,'hash':'sent-rating','size':100,'frame':'skipper'}
          ]});
          case 'thumb':return f.png;
          case 'libraryBrowse':return true;
          case 'desktopLibraryClassification':return '{}';
          case 'frameFeedback':
            overlap=overlap||!exited;
            feedback.add(Map.of(call.arguments as Map));return true;
          case 'ratingTarget':case 'saveProject':case 'render':case 'draft':case 'send':
            unexpected.add(call.method);return null;
        }
        return null;
      });
      Finder by(String key)=>find.byKey(ValueKey(key));
      final form=by('windows-form-dialog'),cancel=by('windows-frame-rating-cancel');
      Finder vote(String label)=>by('windows-frame-rating-$label');
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      Future<ModalRoute<dynamic>> openRating()async{
        await tap(by('record-sent/$id'));
        final rating=find.text(app.tr('Rate frame result'));
        if(rating.evaluate().isEmpty){
          await tester.scrollUntilVisible(rating,120,
            scrollable:find.descendant(of:by('windows-tool-dialog'),matching:find.byType(Scrollable)).last);
        }
        await tap(rating);
        expect(form,findsOneWidget);
        expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
        return ModalRoute.of(tester.element(form))!;
      }
      Future<void> shortView()async{
        tester.view.physicalSize=const Size(460,340);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(Directionality.of(tester.element(form)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
        for(final label in app.frameRatings){
          final button=vote(label);
          await tester.ensureVisible(button);await tester.pumpAndSettle();
          expect(button.hitTestable(),findsOneWidget);
          expect(find.descendant(of:button,matching:find.text(app.tr(label))),findsOneWidget);
          expect(tester.getSize(button).height,greaterThanOrEqualTo(34));
        }
        await tester.ensureVisible(cancel);await tester.pumpAndSettle();
        expect(cancel.hitTestable(),findsOneWidget);
        expect(tester.takeException(),isNull);
      }
      try{
        app.main();await tester.pumpAndSettle();
        await tap(by('windows-home-library'));await tap(by('home-sent'));
        await openRating();
        final first=vote(app.frameRatings.first),last=vote(app.frameRatings.last);
        expect(tester.getRect(first).width,closeTo(tester.getRect(last).width,1));
        await shortView();await tap(cancel);
        expect(feedback,isEmpty);
        expect(form,findsNothing);
        tester.view.physicalSize=wide;tester.platformDispatcher.textScaleFactorTestValue=1;
        await tester.pumpAndSettle();
        final route=await openRating();
        route.completed.then((_)=>exited=true);
        await shortView();
        final choice=vote('Too dark');
        await tester.ensureVisible(choice);await tester.pumpAndSettle();
        expect(feedback,isEmpty);
        await tester.tap(choice);await tester.pump();
        expect(feedback,isEmpty);
        await tester.pumpAndSettle();
        expect(exited,isTrue);expect(overlap,isFalse);
        expect(feedback,[{'name':id,'frame':'skipper','rating':'Too dark'}]);
        expect(unexpected,isEmpty);
        expect(form,findsNothing);
        expect(by('record-sent/$id'),findsOneWidget);
        expect(tester.takeException(),isNull);
      }finally{
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;
        app.selectAppLanguage('en');
      }
    });
}
