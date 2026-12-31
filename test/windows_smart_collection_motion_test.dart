// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  const a='1234567890123456';
  for(final (mode,reduced) in [('Full',false),('Off',false),('Full',true)]){
    testWidgets('Smart collection dialogs finish before changing Library ($mode, reduced $reduced)',(tester)async{
      f.size(tester,const Size(1280,900));
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final views=<Map<String,dynamic>>[],calls=<String>[];
      final tags={a:{'name':'Artwork','album':'Field studies'}};
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':'en','projectTags':jsonEncode(tags)};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':mode,'motionConstrained':false};
          case 'projects':return [[a,1700000000001,f.png,1048576,1]];
          case 'list':return [];
          case 'libraryIndex':return jsonEncode({'tags':tags,'trash':[],'photos':[],'browse':{}});
          case 'thumb':return f.png;
          case 'librarySummaries':return jsonEncode({a:{'Profile':0}});
          case 'libraryEdit':return jsonEncode({'Profile':0});
          case 'libraryBrowse':return true;
          case 'desktopLibraryClassification':return '{}';
          case 'desktopSmartCollections':return jsonEncode(views);
          case 'saveDesktopSmartCollection':
            final next=Map<String,dynamic>.from(jsonDecode(call.arguments as String));
            final index=views.indexWhere((view)=>view['id']==next['id']);
            if(index<0)views.add(next);else views[index]=next;
            return jsonEncode(views);
        }
        return null;
      });
      addTearDown(()=>f.messenger.setMockMethodCallHandler(app.bridge,null));
      Finder key(String value)=>find.byKey(ValueKey(value));
      Future<void> tap(Finder finder)async{
        await tester.ensureVisible(finder);await tester.pumpAndSettle();
        await tester.tap(finder);await tester.pumpAndSettle();
      }
      final animate=mode=='Full'&&!reduced;
      final active=find.byKey(const ValueKey('windows-smart-active'),skipOffstage:false);
      int writes()=>calls.where((name)=>name=='saveDesktopSmartCollection').length;
      Future<void> complete(Finder action,{required int expectedWrites,required bool wasActive})async{
        await tester.ensureVisible(action);await tester.pumpAndSettle();
        final route=ModalRoute.of(tester.element(action))!;
        expect(route.transitionDuration==Duration.zero,!animate);
        expect(route.reverseTransitionDuration==Duration.zero,!animate);
        final before=writes();
        final animation=route.animation!;
        bool reverseSeen=false;
        await tester.tap(action);await tester.pump();
        for(var frame=0;frame<25;frame++){
          if(animation.status==AnimationStatus.reverse){
            reverseSeen=true;
            expect(writes(),before,reason:'Do not change the Library behind the closing dialog');
            expect(active,wasActive?findsOneWidget:findsNothing);
          }
          await tester.pump(const Duration(milliseconds:16));
        }
        await tester.pumpAndSettle();
        expect(reverseSeen,animate);
        expect(writes(),expectedWrites);
        expect(tester.takeException(),isNull);
      }
      app.main();await tester.pumpAndSettle();
      await tap(key('windows-home-library'));
      await tap(key('windows-smart-menu'));
      await tap(find.text('New smart collection'));
      await tester.enterText(key('windows-smart-name'),'First view');await tester.pumpAndSettle();
      await complete(key('windows-smart-save'),expectedWrites:1,wasActive:false);
      expect(views.single['name'],'First view');
      expect(active,findsOneWidget);
      await tap(key('windows-smart-edit'));
      await tester.enterText(key('windows-smart-name'),'Edited view');await tester.pumpAndSettle();
      await complete(key('windows-smart-save'),expectedWrites:2,wasActive:true);
      expect(views.single['name'],'Edited view');
      expect(active,findsOneWidget);
      await tap(key('windows-smart-edit'));
      await tester.enterText(key('windows-smart-name'),'Cancelled edit');await tester.pumpAndSettle();
      await complete(find.widgetWithText(TextButton,'Cancel'),expectedWrites:2,wasActive:true);
      expect(active,findsOneWidget);
      expect(views.single['name'],'Edited view');
      expect(key('record-project/$a'),findsOneWidget);
      expect(calls.where((name)=>['saveProject','libraryDelete','libraryTrash','removeDesktopSmartCollection','render','draft'].contains(name)),isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
