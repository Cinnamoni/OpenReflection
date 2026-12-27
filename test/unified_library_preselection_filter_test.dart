// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (exit,reduced,power) in [('close',false,false),('back',true,false),('toggle',false,true),('missing',false,false),('favorite',false,false)]){
    testWidgets('Home preselection temporarily reveals an outside project without losing its collection filter ($exit)',(tester)async{
      f.size(tester,const Size(390,844));
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final tags={
        'a':{'name':'Outside photo','album':'Outside'},
        'b':{'name':'Kept first','album':'Kept'},
        'c':{'name':'Kept second','album':'Kept'},
      };
      final photos=[
        {'kind':'sent','id':'s1','project':'a','date':30,'hash':'first','size':100},
        {'kind':'sent','id':'s2','project':'b','date':20,'hash':'second','size':100},
      ];
      Map browse={'0':{'order':'Name','filters':{'Album':'Kept'}},
        '2':{'order':'Recent','filters':{}}};
      final browseWrites=<Map>[],pins=<Map>[],writes=<String>[];
      int indexes=0,proofs=0;
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':jsonEncode(tags),'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':reduced?'Light':'Dark',
            if(power)'renderBudget':'Power saving'};
          case 'projects':return [for(final (i,id) in ['a','b','c'].indexed)if(!(exit=='missing'&&indexes>0&&id=='a'))[id,1700000000000-i,f.png,100,1]];
          case 'libraryIndex':indexes++;return jsonEncode({'tags':tags,'photos':photos,'trash':[],'browse':browse});
          case 'list':return <String>[];
          case 'thumb':return f.png;
          case 'libraryBrowse':browse=jsonDecode(call.arguments);browseWrites.add(browse);return true;
          case 'libraryProof':proofs++;return f.png;
          case 'libraryEdit':return jsonEncode(app.editorDefaults(1));
          case 'libraryPin':
            pins.add(Map.of(call.arguments as Map));
            photos.add({'kind':'favorite','id':'f1','project':'a','date':40,'hash':'pinned','size':100});
            return true;
          default:writes.add(call.method);return null;
        }
      });
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder finder)async{
        await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
        expect(finder.last.hitTestable(),findsOneWidget);
        await tester.tap(finder.last);await tester.pumpAndSettle();
      }
      final home=find.byKey(const ValueKey('home-open-project-a'));
      await tester.ensureVisible(home);await tester.pumpAndSettle();
      expect(home.hitTestable(),findsOneWidget);
      await tester.longPress(home);await tester.pumpAndSettle();
      expect(indexes,1);
      final a=find.byKey(const ValueKey('record-project/a')),
        b=find.byKey(const ValueKey('record-project/b')),
        c=find.byKey(const ValueKey('record-project/c'));
      final beforeB=tester.getRect(b),beforeC=tester.getRect(c);
      if(exit=='missing'){expect(find.text('Library').hitTestable(),findsOneWidget);}
      else{
        expect(find.text('1 selected'),findsOneWidget);
        expect(a.hitTestable(),findsOneWidget);
        expect(find.descendant(of:a,matching:find.byType(Semantics)).evaluate()
          .any((e)=>(e.widget as Semantics).properties.selected==true),isTrue);
        expect(find.byTooltip('Clear filters'),findsNothing);
        expect(b,findsOneWidget);expect(c,findsOneWidget);
        expect(find.text('3 projects'),findsOneWidget);
        expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Actions')).onPressed,isNotNull);
        expect(browseWrites,isEmpty);
        if(exit=='close'){
          await tap(find.byTooltip('Select all'));
          expect(find.text('3 selected'),findsOneWidget);
          await tap(find.byTooltip('Clear selection'));
        }
        else if(exit=='back'){await tester.binding.handlePopRoute();await tester.pumpAndSettle();}
        else if(exit=='favorite'){
          final dock=find.byKey(const ValueKey('library-selection-dock-motion'));
          await tap(find.descendant(of:dock,matching:find.byTooltip('Favourite')));
          expect(pins,hasLength(1));expect(pins.single['id'],'a');expect(pins.single['kind'],'project');
        }else await tap(a);
      }
      print('HOME PRESELECT $exit after cancel: outside=${a.evaluate().length} filtered count=${find.text('2 projects').evaluate().length} browse=$browse');
      expect(find.text('Library').hitTestable(),findsOneWidget);
      expect(find.text('2 projects'),findsOneWidget,reason:'Cancel should restore the original filtered collection');
      expect(a,findsNothing);expect(b,findsOneWidget);expect(c,findsOneWidget);
      expect(tester.getRect(b),beforeB);expect(tester.getRect(c),beforeC);
      expect(find.byTooltip('Clear filters').hitTestable(),findsOneWidget);
      expect(tester.getTopLeft(b).dx,lessThan(tester.getTopLeft(c).dx));
      expect(browseWrites,isEmpty,reason:'Selection is not a filter edit');
      // Ordinary selection inside the restored collection must not reveal
      // the temporary outside items again.
      await tester.longPress(b);await tester.pumpAndSettle();
      expect(find.text('1 selected'),findsOneWidget);expect(a,findsNothing);
      await tap(find.byTooltip('Clear selection'));
      expect(find.text('2 projects'),findsOneWidget);
      // An unrelated sort preference must persist both collections correctly.
      await tap(find.byKey(const ValueKey('home-sent')));
      await tap(find.byTooltip('Sort and filter'));
      await tap(find.text('Oldest first'));
      await tap(find.text('Done'));
      expect(browseWrites,hasLength(1));
      expect(browse['2']['order'],'Oldest first');
      expect(browse['0'],{'order':'Name','filters':{'Album':'Kept'}});
      await tap(find.byKey(const ValueKey('home-recent')));
      expect(find.text('2 projects'),findsOneWidget);expect(a,findsNothing);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await tap(find.text('Manage'));
      expect(find.text('2 projects'),findsOneWidget);expect(a,findsNothing);
      expect(b,findsOneWidget);expect(c,findsOneWidget);
      expect(proofs,0);expect(pins,hasLength(exit=='favorite'?1:0));
      expect(writes.where((m)=>['removeProject','libraryTrash','libraryPurge','libraryPin','saveProject','projectTags','render','draft'].contains(m)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
