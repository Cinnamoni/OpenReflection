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
  test('saved view rules round trip and match live metadata, not a frozen photo list',(){
    final view=app.DesktopSmartCollection(id:a,name:'Selected blue',scope:0,order:'Highest rating',
      rules:{'Star rating':'5 stars','Colour label':'Blue','Profile':'Anime'});
    final loaded=app.DesktopSmartCollection.decode(jsonEncode([view.toJson()]))!.single;
    expect(loaded.toJson(),view.toJson());
    expect(loaded.matches({},const app.DesktopLibraryClassification(5,'blue'),classificationAvailable:true,profile:'Anime'),true);
    expect(loaded.matches({},const app.DesktopLibraryClassification(2,'blue'),classificationAvailable:true,profile:'Anime'),false);
    expect(loaded.matches({},const app.DesktopLibraryClassification(5,'red'),classificationAvailable:true,profile:'Anime'),false);
    expect(loaded.matches({},const app.DesktopLibraryClassification(5,'blue'),classificationAvailable:false,profile:'Anime'),false);
    expect(loaded.matches({},const app.DesktopLibraryClassification(5,'blue'),classificationAvailable:true,profile:'Default'),false);
    expect(app.DesktopSmartCollection.decode(jsonEncode([view.toJson(),view.toJson()])),isNull);
    expect(app.DesktopSmartCollection.decode(jsonEncode([{...view.toJson(),'rules':{'filename':'anything'}}])),isNull);
  });
  for(final desktop in [true,false]){
    testWidgets('Windows dynamic collections create, edit, remove and preserve Library state ($desktop)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      f.size(tester,desktop?const Size(1280,900):const Size(390,844));
      final tags={a:{'name':'Alpha artwork','album':'Field studies'},
        b:{'name':'Bravo artwork','album':'Night scenes'},
        c:{'name':'Gamma artwork','album':'Field studies'}};
      Map<String,dynamic> browse={};
      final metadata=<String,Map<String,dynamic>>{
        'project/$a':{'rating':5,'label':'blue'},
        'project/$b':{'rating':5,'label':'red'},
        'project/$c':{'rating':3,'label':'blue'},
      };
      final views=<Map<String,dynamic>>[];
      final calls=<String>[];
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':'en','projectTags':jsonEncode(tags)};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'projects':return [
            [a,1700000000001,f.png,1048576,1],[b,1700000000002,f.png,1048576,1],[c,1700000000003,f.png,1048576,1],
          ];
          case 'list':return [];
          case 'libraryIndex':return jsonEncode({'tags':tags,'trash':[],'photos':[],'browse':browse});
          case 'thumb':return f.png;
          case 'librarySummaries':return jsonEncode({a:{'Profile':1},b:{'Profile':1},c:{'Profile':0}});
          case 'libraryEdit':return jsonEncode({'Profile':call.arguments==c?0:1});
          case 'libraryBrowse':browse=Map<String,dynamic>.from(jsonDecode(call.arguments as String));return true;
          case 'desktopLibraryClassification':return jsonEncode(metadata);
          case 'saveDesktopLibraryClassification':
            final request=jsonDecode(call.arguments as String) as Map;
            for(final id in request['ids'] as List){
              final update={...(metadata[id]??{'rating':0,'label':''}),
                if(request.containsKey('rating'))'rating':request['rating'],
                if(request.containsKey('label'))'label':request['label']};
              metadata[id]=update;
            }
            return jsonEncode(metadata);
          case 'desktopSmartCollections':return jsonEncode(views);
          case 'saveDesktopSmartCollection':
            final next=Map<String,dynamic>.from(jsonDecode(call.arguments as String));
            final index=views.indexWhere((view)=>view['id']==next['id']);
            if(index<0)views.add(next);else views[index]=next;
            return jsonEncode(views);
          case 'removeDesktopSmartCollection':
            views.removeWhere((view)=>view['id']==call.arguments);return jsonEncode(views);
        }
        return null;
      });
      Future<void> openLibrary()async{
        app.main();await tester.pumpAndSettle();
        final entry=desktop?find.byKey(const ValueKey('windows-home-library')):find.byTooltip('Manage library');
        await tester.tap(entry);await tester.pumpAndSettle();
      }
      Finder record(String id)=>find.byKey(ValueKey('record-project/$id'));
      final menu=find.byKey(const ValueKey('windows-smart-menu'));
      final active=find.byKey(const ValueKey('windows-smart-active'));
      Future<void> tap(Finder finder)async{
        if(finder.evaluate().isEmpty&&find.byKey(const ValueKey('windows-tool-dialog')).evaluate().isNotEmpty)
          await tester.scrollUntilVisible(finder,160,scrollable:find.descendant(of:find.byKey(const ValueKey('windows-tool-dialog')),matching:find.byType(Scrollable)).last);
        await tester.ensureVisible(finder);await tester.pump();await tester.tap(finder);await tester.pumpAndSettle();
      }
      Future<void> selectRule(String key,String value)async{
        final picker=find.byKey(ValueKey('windows-smart-rule:$key'));
        await tap(picker);
        await tap(find.text(value).hitTestable().last);
      }
      Future<void> classify(String id,String action,Finder choice)async{
        await tap(record(id));await tap(find.text(action));await tap(choice);
      }
      Future<void> openSaved()async{
        await tap(menu);await tap(find.byKey(ValueKey('windows-smart-open:${views.single['id']}')));
      }
      await openLibrary();
      if(!desktop){
        expect(menu,findsNothing);expect(active,findsNothing);
        expect(calls.where((call)=>call=='desktopSmartCollections'),isEmpty);
      }else{
        final album=find.byKey(const ValueKey('windows-library-album:Field studies'));
        await tap(album);
        await tester.enterText(find.byType(TextField),'Alpha');await tester.pumpAndSettle();
        expect(record(a),findsOneWidget);expect(record(b),findsNothing);expect(record(c),findsNothing);
        await tap(menu);await tap(find.text('New smart collection'));
        await tester.enterText(find.byKey(const ValueKey('windows-smart-name')),'Blue Anime');
        await tester.pumpAndSettle();
        await selectRule('Album','Any'); // separate from the ordinary album filter
        await selectRule('Colour label','Blue');
        await selectRule('Star rating','5 stars');
        await selectRule('Profile','Anime');
        await tap(find.byKey(const ValueKey('windows-smart-save')));
        expect(active,findsOneWidget);expect(views.single['name'],'Blue Anime');
        expect(views.single['rules'],{'Colour label':'Blue','Star rating':'5 stars','Profile':'Anime'});
        expect(record(a),findsOneWidget);expect(record(b),findsNothing);expect(record(c),findsNothing);
        expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,'');
        await classify(a,'Star rating',find.byKey(const ValueKey('library-rating-2')));
        expect(record(a),findsNothing); // Live rule membership, no resaving the view.
        await tap(find.byKey(const ValueKey('windows-smart-close')));
        expect(active,findsNothing);
        expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,'Alpha');
        expect(record(a),findsOneWidget);expect(record(c),findsNothing);
        await tester.enterText(find.byType(TextField),'');await tester.pumpAndSettle();
        await tap(find.byKey(const ValueKey('windows-library-location-root')));
        await classify(b,'Colour label',find.byKey(const ValueKey('library-colour-blue')));
        await openSaved();
        expect(record(a),findsNothing);expect(record(b),findsOneWidget);expect(record(c),findsNothing);
        await tap(find.byKey(const ValueKey('windows-smart-edit')));
        await selectRule('Star rating','Any');
        await tap(find.byKey(const ValueKey('windows-smart-save')));
        expect(views.single['rules'],{'Colour label':'Blue','Profile':'Anime'});
        expect(record(a),findsOneWidget);expect(record(b),findsOneWidget);expect(record(c),findsNothing);
        tester.view.physicalSize=const Size(640,720);await tester.pumpAndSettle();
        expect(active,findsOneWidget);expect(menu,findsOneWidget);
        tester.view.physicalSize=const Size(1280,900);await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
        await openLibrary();await openSaved();
        expect(record(a),findsOneWidget);expect(record(b),findsOneWidget);expect(record(c),findsNothing);
        await tap(find.byKey(const ValueKey('windows-smart-remove')));
        await tap(find.byKey(const ValueKey('windows-smart-remove-confirm')));
        expect(views,isEmpty);expect(active,findsNothing);
        expect(record(a),findsOneWidget);expect(record(b),findsOneWidget);expect(record(c),findsOneWidget);
        expect(metadata['project/$a']!['rating'],2);expect(metadata['project/$b']!['label'],'blue');
        expect(tags[a]!['album'],'Field studies');
        expect(calls.where((name)=>['render','draft','libraryPin','libraryAlbum','libraryTrash','saveProject','libraryDelete'].contains(name)),isEmpty);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
    });
  }

  for(final lang in ['en','ar'])testWidgets('Windows smart collection form pairs and stacks in $lang, preserving Save',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,const Size(1280,900));
    final saved=<Map<String,dynamic>>[];
    final longAlbum=lang=='ar'?'دراسات تصويرية طويلة للزهور والمناظر الطبيعية في متحف الفن خلال المساء':'Botanical studies and landscape photographs from the museum in fading evening light';
    final tagged={a:{'name':'Compact artwork','album':longAlbum}};
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':lang,'projectTags':jsonEncode(tagged)};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off','languageCode':lang};
        case 'projects':return [[a,1700000000001,f.png,1048576,1]];
        case 'list':return [];
        case 'librarySummaries':return jsonEncode({a:{'Profile':0}});
        case 'libraryEdit':return jsonEncode({'Profile':0});
        case 'thumb':return f.png;
        case 'libraryBrowse':return true;
        case 'libraryIndex':return jsonEncode({'tags':tagged,'trash':[],'photos':[],'browse':{}});
        case 'desktopLibraryClassification':return '{}';
        case 'desktopSmartCollections':return jsonEncode(saved);
        case 'saveDesktopSmartCollection':
          saved.add(Map<String,dynamic>.from(jsonDecode(call.arguments as String)));
          return jsonEncode(saved);
      }
      return null;
    });
    addTearDown(()=>f.messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-home-library')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-smart-menu')));await tester.pumpAndSettle();
    await tester.tap(find.text(app.tr('New smart collection')));await tester.pumpAndSettle();
    final dialog=find.byKey(const ValueKey('windows-form-dialog'));
    expect(dialog,findsOneWidget);
    Finder field(String key)=>find.byKey(ValueKey(key));
    final scope=field('windows-smart-scope'),sort=field('windows-smart-order');
    final rating=field('windows-smart-rule:Star rating'),label=field('windows-smart-rule:Colour label');
    void aligned(Finder first,Finder second){
      final a=tester.getRect(first),b=tester.getRect(second);
      expect(a.top,closeTo(b.top,1));
      expect(a.width,closeTo(b.width,1));
      if(lang=='ar')expect(a.left-b.right,closeTo(8,1));
      else expect(b.left-a.right,closeTo(8,1));
    }
    aligned(scope,sort);aligned(rating,label);
    aligned(field('windows-smart-rule:Favourites'),field('windows-smart-rule:Sent'));
    aligned(field('windows-smart-rule:Album'),field('windows-smart-rule:Profile'));
    expect(tester.getRect(field('windows-smart-name')).width,greaterThan(tester.getRect(scope).width*2));
    await tester.enterText(find.byKey(const ValueKey('windows-smart-name')),'Compact study');
    tester.view.physicalSize=const Size(560,720);await tester.pumpAndSettle();
    expect(tester.getRect(sort).top,greaterThan(tester.getRect(scope).bottom));
    expect(tester.getRect(sort).width,closeTo(tester.getRect(scope).width,1));
    expect(tester.getRect(label).top,greaterThan(tester.getRect(rating).bottom));
    expect(tester.takeException(),isNull);
    // Magnification forces one column even at a wide window.
    tester.view.physicalSize=const Size(1280,900);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(tester.getRect(sort).top,greaterThan(tester.getRect(scope).bottom));
    expect(tester.takeException(),isNull);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final album=field('windows-smart-rule:Album');
    await tester.ensureVisible(album);await tester.pumpAndSettle();
    expect(album.hitTestable(),findsOneWidget);
    await tester.tap(album);await tester.pumpAndSettle();
    final option=find.text(longAlbum).hitTestable().last;
    expect(tester.widget<Text>(option).maxLines,isNull);
    await tester.tap(option);await tester.pumpAndSettle();
    expect(find.descendant(of:album,matching:find.byTooltip(longAlbum)),findsOneWidget);
    expect(saved,isEmpty);
    tester.view.physicalSize=const Size(480,320);await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    tester.view.physicalSize=const Size(320,240);await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    final order=find.byKey(const ValueKey('windows-smart-order'));
    await tester.ensureVisible(order);await tester.pumpAndSettle();
    expect(order.hitTestable(),findsOneWidget);
    final save=find.byKey(const ValueKey('windows-smart-save'));
    await tester.ensureVisible(save);await tester.pumpAndSettle();
    expect(save.hitTestable(),findsOneWidget);
    await tester.tap(save);await tester.pumpAndSettle();
    expect(saved.single['name'],'Compact study');
    expect(saved.single['rules'],{'Album':longAlbum});
    expect(tester.takeException(),isNull);
    final search=find.byType(TextField);
    await tester.ensureVisible(search);await tester.pumpAndSettle();
    expect(search.hitTestable(),findsOneWidget);
    final record=find.byKey(ValueKey('record-project/$a'));
    expect(record,findsOneWidget);
    expect(tester.getRect(record).top,lessThan(tester.view.physicalSize.height));
    await tester.enterText(search,'Compact');await tester.pumpAndSettle();
    expect(record,findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });

}
