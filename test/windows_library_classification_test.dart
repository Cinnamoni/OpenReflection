// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  const a='1234567890123456',b='1234567890123457',c='1234567890123458';
  const fav='abc123.e13',sent='1700000000000-abcdef.e13';
  test('classification validates kind-scoped identities, rating and named labels',(){
    final result=app.DesktopLibraryClassification.decode(jsonEncode({
      'project/$a':{'rating':5,'label':'red'},
      'favorite/$fav':{'rating':0,'label':'blue'},
      'sent/$sent':{'rating':2,'label':''},
    }))!;
    expect(result['project/$a']!.ratingName,'5 stars');
    expect(result['favorite/$fav']!.labelName,'Blue');
    expect(result['sent/$sent']!.ratingName,'2 stars');
    expect(app.DesktopLibraryClassification.decode('{"project/$a":{"rating":6,"label":""}}'),isNull);
    expect(app.DesktopLibraryClassification.decode('{"project/../bad":{"rating":4,"label":""}}'),isNull);
    expect(app.DesktopLibraryClassification.decode('{"project/$a":{"rating":4,"label":"unknown"}}'),isNull);
    expect(app.DesktopLibraryClassification.decode('{"project/$a":{"rating":4.5,"label":""}}'),isNull);
    expect(app.DesktopLibraryClassification.decode('{}'),isEmpty);
  });
  for(final desktop in [true,false]){
    testWidgets('Windows Library assigns and clears record classification, filters and restores ($desktop)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      f.size(tester,desktop?const Size(1280,900):const Size(390,844));
      final calls=<String>[];
      final tags=<String,Map<String,dynamic>>{
        a:{'name':'Alpha proof','album':'Field studies'},
        b:{'name':'Bravo proof','album':'Field studies'},
        c:{'name':'Gamma proof','album':'Night scenes'},
      };
      // Keep the saved browse and classification stores separate in the
      // mock, as the real Windows atomic backend does.
      Map<String,dynamic> browse={};
      final metadata=<String,Map<String,dynamic>>{};
      final writes=<Map>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':jsonEncode(tags)};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':return [
            [a,1700000000001,f.png,1048576,1],
            [b,1700000000002,f.png,1048576,1],
            [c,1700000000003,f.png,1048576,1],
          ];
          case 'list':return [];
          case 'libraryIndex':return jsonEncode({'tags':tags,'trash':[], 'photos':[
            {'kind':'sent','id':sent,'project':a,'date':1700000000010,'hash':'sent-a','size':1048576},
            {'kind':'favorite','id':fav,'project':a,'date':1700000000020,'hash':'fav-a','size':100},
          ],'browse':browse});
          case 'thumb':return f.png;
          case 'librarySummaries':return '{}';
          case 'libraryEdit':return '{}';
          case 'libraryBrowse':browse=Map<String,dynamic>.from(jsonDecode(call.arguments as String));return true;
          case 'desktopLibraryClassification':return jsonEncode(metadata);
          case 'saveDesktopLibraryClassification':
            final request=jsonDecode(call.arguments as String) as Map;
            writes.add(request);
            for(final id in request['ids'] as List){
              final row={...(metadata[id]??{'rating':0,'label':''}),
                if(request.containsKey('rating'))'rating':request['rating'],
                if(request.containsKey('label'))'label':request['label']};
              if(row['rating']==0&&row['label']=='')metadata.remove(id);else metadata[id]=row;
            }
            return jsonEncode(metadata);
        }
        return null;
      });
      Future<void> open()async{
        app.main();await tester.pumpAndSettle();
        final entry=desktop?find.byKey(const ValueKey('windows-home-library')):find.byTooltip('Manage library');
        await tester.tap(entry);await tester.pumpAndSettle();
      }
      Finder record(String identity)=>find.byKey(ValueKey('record-$identity'));
      Future<void> tap(Finder finder)async{
        if(finder.evaluate().isEmpty&&find.byKey(const ValueKey('windows-tool-dialog')).evaluate().isNotEmpty){
          await tester.scrollUntilVisible(finder,160,scrollable:find.descendant(of:find.byKey(const ValueKey('windows-tool-dialog')),matching:find.byType(Scrollable)).last);
        }
        await tester.ensureVisible(finder);await tester.pump();await tester.tap(finder);await tester.pumpAndSettle();
      }
      Future<void> chooseAction(String label)async{
        final action=find.text(label);
        if(action.evaluate().isEmpty){
          final sheet=find.byKey(const ValueKey('windows-tool-dialog'));
          await tester.scrollUntilVisible(action,180,scrollable:find.descendant(of:sheet,matching:find.byType(Scrollable)).last);
        }
        await tap(action);
      }
      Future<void> edit(String id,String action,Finder option)async{
        await tap(record(id));await chooseAction(action);await tap(option);
      }
      await open();
      expect(record('project/$a'),findsOneWidget);
      if(!desktop){
        await tap(record('project/$a'));
        expect(find.text('Star rating'),findsNothing);
        expect(find.text('Colour label'),findsNothing);
        expect(calls.where((call)=>call.contains('DesktopLibraryClassification')||call=='desktopLibraryClassification'),isEmpty);
      }else{
        await edit('project/$a','Star rating',find.byKey(const ValueKey('library-rating-5')));
        expect(metadata['project/$a'],{'rating':5,'label':''});
        await edit('project/$a','Colour label',find.byKey(const ValueKey('library-colour-blue')));
        expect(metadata['project/$a'],{'rating':5,'label':'blue'});
        expect(find.byTooltip('5 stars · Blue'),findsOneWidget);
        // Reopen the actual classification chooser: it follows the shared
        // desktop form and highlights only the persisted value. At short
        // heights / 200% the entire form, including Cancel, can scroll.
        await tap(record('project/$a'));await chooseAction('Star rating');
        final form=find.byKey(const ValueKey('windows-form-dialog'));
        final selectedRating=find.byKey(const ValueKey('library-rating-5'));
        expect(form,findsOneWidget);
        expect(tester.widget<RadioListTile<int>>(selectedRating).selected,isTrue);
        expect(tester.widget<RadioListTile<int>>(find.byKey(const ValueKey('library-rating-4'))).selected,isFalse);
        final priorWrites=writes.length;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(()=>app.selectAppLanguage('en'));
        app.selectAppLanguage('ar');
        tester.view.physicalSize=const Size(560,390);
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('windows-form-dialog')),findsOneWidget);
        expect(Directionality.of(tester.element(form)),TextDirection.rtl);
        await tester.ensureVisible(selectedRating);await tester.pumpAndSettle();
        expect(selectedRating.hitTestable(),findsOneWidget);
        expect(tester.takeException(),isNull);
        final cancel=find.descendant(of:form,matching:find.byType(TextButton));
        await tap(cancel);
        expect(writes.length,priorWrites);
        expect(metadata['project/$a'],{'rating':5,'label':'blue'});
        app.selectAppLanguage('en');tester.view.physicalSize=const Size(1280,900);
        tester.platformDispatcher.clearTextScaleFactorTestValue();await tester.pumpAndSettle();
        await edit('project/$b','Star rating',find.byKey(const ValueKey('library-rating-2')));
        // Set a colour for two selected records without changing stars.
        await tester.longPress(record('project/$a'));await tester.pumpAndSettle();
        await tap(record('project/$b'));
        await tap(find.widgetWithText(FilledButton,'Actions'));
        await chooseAction('Colour label');
        await tap(find.byKey(const ValueKey('library-colour-green')));
        expect(metadata['project/$a'],{'rating':5,'label':'green'});
        expect(metadata['project/$b'],{'rating':2,'label':'green'});
        expect(find.text('2 selected'),findsOneWidget);
        await tap(find.byTooltip('Clear selection'));
        await tap(find.byTooltip('Sort and filter'));
        await tap(find.byKey(const ValueKey('library-order-Highest rating')));
        await tap(find.byKey(const ValueKey('library-filter-Star rating:5 stars')));
        await tap(find.widgetWithText(FilledButton,'Done'));
        expect(record('project/$a'),findsOneWidget);
        expect(record('project/$b'),findsNothing);expect(record('project/$c'),findsNothing);
        expect(browse['0']['filters']['Star rating'],'5 stars');
        // A restart restores the rating filter, metadata and independent
        // album information, and the sorted/filtered result is the same.
        await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
        await open();
        expect(record('project/$a'),findsOneWidget);expect(record('project/$b'),findsNothing);
        expect(find.byTooltip('5 stars · Green'),findsOneWidget);
        await tap(find.byTooltip('Sort and filter'));
        await tap(find.byKey(const ValueKey('library-filter-Star rating:5 stars')));
        await tap(find.byKey(const ValueKey('library-filter-Colour label:Green')));
        await tap(find.widgetWithText(FilledButton,'Done'));
        expect(record('project/$a'),findsOneWidget);expect(record('project/$b'),findsOneWidget);expect(record('project/$c'),findsNothing);
        expect(tester.getTopLeft(record('project/$a')).dx,lessThan(tester.getTopLeft(record('project/$b')).dx));
        // Separately classified favourite proof does not inherit the linked project's stars.
        await tap(find.byKey(const ValueKey('home-favourites')));
        expect(record('favorite/$fav'),findsOneWidget);
        expect(find.byTooltip('5 stars · Green'),findsNothing);
        await edit('favorite/$fav','Star rating',find.byKey(const ValueKey('library-rating-3')));
        expect(metadata['favorite/$fav'],{'rating':3,'label':''});
        expect(metadata['project/$a']!['rating'],5);
        await tap(find.byKey(const ValueKey('home-recent')));
        await edit('project/$a','Star rating',find.byKey(const ValueKey('library-rating-0')));
        expect(metadata['project/$a'],{'rating':0,'label':'green'});
        await edit('project/$a','Colour label',find.byKey(const ValueKey('library-colour-')));
        expect(metadata['project/$a'],isNull);
        expect(metadata['project/$b'],{'rating':2,'label':'green'});
        expect(writes.length,7);
        expect(tags[a]!['album'],'Field studies');
        expect(calls.where((name)=>['render','draft','libraryPin','libraryAlbum','libraryTrash','saveProject','libraryRemoval'].contains(name)),isEmpty);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
