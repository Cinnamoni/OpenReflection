// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final reduced in [false,true]){
    testWidgets('Favourite confirmation has a stable target and immediate acknowledged mark: reduced=$reduced',(tester)async{
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      f.size(tester,const Size(390,844));f.mock();app.main();await tester.pumpAndSettle();
      final gate=Completer<bool>();
      bool committed=false;
      final sent={'kind':'sent','id':'s','date':1700000000000,'hash':'same','size':100};
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'projects':case 'list':return [];
          case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[sent,
            if(committed){...sent,'kind':'favorite','id':'f'}]});
          case 'libraryPin':committed=await gate.future;return committed;
          case 'thumb':return f.png;
        }
        return null;
      });
      await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
      final tile=find.byKey(const ValueKey('record-sent/s'));
      final star=find.descendant(of:tile,matching:find.byType(IconButton));
      Finder glyph(IconData data)=>find.descendant(of:star,matching:find.byIcon(data));
      final scale=find.descendant(of:star,matching:find.byKey(const ValueKey('library-favourite-motion')));
      final target=tester.getRect(star);
      expect(glyph(Icons.favorite_border),findsOneWidget);
      await tester.tap(star);await tester.pump();
      expect(glyph(Icons.hourglass_top),findsOneWidget);
      expect(glyph(Icons.favorite),findsNothing);
      expect(tester.widget<IconButton>(star).tooltip,'Saving…');
      expect(tester.getRect(star),target);
      await tester.pump(const Duration(milliseconds:150));
      expect(glyph(Icons.favorite),findsNothing);
      gate.complete(true);await tester.pump();await tester.pump();
      expect(glyph(Icons.favorite),findsOneWidget);
      expect(glyph(Icons.hourglass_top),findsNothing);
      expect(tester.widget<IconButton>(star).tooltip,'Unfavourite');
      expect(tester.getRect(star),target);
      expect(tester.widget<Icon>(glyph(Icons.favorite)).color,app.accent);
      expect(scale,findsOneWidget);
      double visualScale()=>tester.widget<Transform>(scale).transform.storage[0];
      if(reduced){
        expect(visualScale(),1);
      }else{
        expect(visualScale(),lessThan(1));
        await tester.pump(const Duration(milliseconds:95));
        expect(visualScale(),greaterThan(1));
      }
      await tester.pumpAndSettle();
      expect(visualScale(),closeTo(1,.001));
      expect(tester.getRect(star),target);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Library accepts several favourites while the first full-size render is pending',(tester)async{
    f.size(tester,const Size(390,844));f.mock();app.main();await tester.pumpAndSettle();
    final gates={for(final id in ['a','b','c'])id:Completer<bool>()};
    final pins=<String>[],committed=<String>{};
    var indexes=0,projects=0;
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':projects++;return [for(final id in ['a','b','c'])[id,1700000000000-id.codeUnitAt(0),f.png,100]];
        case 'list':return <String>[];
        case 'libraryIndex':
          indexes++;return jsonEncode({'tags':{for(final id in committed)id:{'star':true}},
            'trash':[],'photos':[for(final id in committed){'kind':'favorite','id':'f$id','project':id,
              'date':1700000000000,'hash':'h$id','size':100}]});
        case 'libraryEdit':return jsonEncode(app.editorDefaults(1));
        case 'libraryPin':
          final id=call.arguments['id'] as String;
          pins.add(id);
          final ok=await gates[id]!.future;
          if(ok)committed.add(id);
          return ok;
        case 'thumb':return f.png;
      }
      return null;
    });
    await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
    Finder star(String id)=>find.descendant(of:find.byKey(ValueKey('record-project/$id')),matching:find.byType(IconButton));
    Future<void> tapStar(String id)async{
      await tester.tap(star(id),warnIfMissed:false);await tester.pump();
    }
    final indexStart=indexes,projectStart=projects;
    await tapStar('a');
    expect(pins,['a']);
    // The native project raster is still being generated. These independent
    // taps must be captured without waiting seconds for the first save.
    await tester.pump(const Duration(milliseconds:20));
    await tapStar('b');
    await tester.pump(const Duration(milliseconds:20));
    await tapStar('c');
    await tester.pump(const Duration(milliseconds:20));
    expect(pins,['a']);expect(indexes,indexStart);
    for(final id in ['a','b','c']){
      expect(tester.widget<IconButton>(star(id)).tooltip,'Saving…');
      expect(tester.widget<IconButton>(star(id)).onPressed,isNull);
    }
    gates['a']!.complete(true);await tester.pump();await tester.pump(const Duration(milliseconds:30));
    expect(pins,['a','b'],reason:'The second tap must have been queued, not swallowed');
    expect(tester.widget<IconButton>(star('a')).tooltip,'Unfavourite');
    gates['b']!.complete(false);await tester.pump();await tester.pump(const Duration(milliseconds:30));
    expect(pins,['a','b','c']);
    gates['c']!.complete(true);await tester.pumpAndSettle();
    expect(committed,{'a','c'});
    expect(indexes,indexStart+1,reason:'One authoritative index refresh for the batch');
    expect(projects,projectStart+1);
    expect(tester.widget<IconButton>(star('a')).tooltip,'Unfavourite');
    expect(tester.widget<IconButton>(star('b')).tooltip,'Favourite');
    expect(tester.widget<IconButton>(star('c')).tooltip,'Unfavourite');
    expect(find.text('Could not save favourites'),findsOneWidget);
    gates['b']=Completer<bool>();
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    await tapStar('b');expect(pins,['a','b','c','b']);
    gates['b']!.complete(true);await tester.pumpAndSettle();
    expect(committed,{'a','b','c'});
    expect(tester.widget<IconButton>(star('b')).tooltip,'Unfavourite');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Bulk favourites deduplicate a delivery, protect distinct projects and accept taps during refresh',(tester)async{
    f.size(tester,const Size(390,844));f.mock();app.main();await tester.pumpAndSettle();
    final gates={for(final id in ['s1','s3','s4'])id:Completer<bool>()};
    final reindex=Completer<void>();
    final pins=<String>[],protected=<String>{},favorites=<String,Map<String,dynamic>>{};
    final deliveries=[
      for(final i in [1,2,3,4]){'kind':'sent','id':'s$i','date':1700000000000-i,
        'hash':i==4?'other':'same','project':i<=2?'p1':i==3?'p2':'p3','size':100},
    ];
    var indexes=0;
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [for(final id in ['p1','p2','p3'])[id,1700000000000,f.png,100]];
        case 'list':return <String>[];
        case 'libraryIndex':
          indexes++;
          final snapshot=jsonEncode({'tags':{for(final id in protected)id:{'star':true}},
            'trash':[],'photos':[...deliveries,...favorites.values]});
          if(indexes==2)await reindex.future;
          return snapshot;
        case 'libraryPin':
          final id=call.arguments['id'] as String;
          final row=deliveries.singleWhere((r)=>r['id']==id);
          pins.add(id);
          final ok=await gates[id]!.future;
          if(ok){
            protected.add(row['project'] as String);
            final hash=row['hash'] as String;
            favorites.putIfAbsent(hash,()=>{...row,'kind':'favorite','id':'f$hash'});
          }
          return ok;
        case 'thumb':return f.png;
      }
      return null;
    });
    await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    Finder photo(String id)=>find.byKey(ValueKey('record-sent/$id'));
    Finder star(String id)=>find.descendant(of:photo(id),matching:find.byType(IconButton));
    await tester.longPress(photo('s1'));await tester.pumpAndSettle();
    await tester.tap(photo('s2'));await tester.pumpAndSettle();
    await tester.tap(photo('s3'));await tester.pumpAndSettle();
    await tester.tap(find.text('Actions'));await tester.pumpAndSettle();
    await tester.tap(find.text('Favourite'));await tester.pumpAndSettle();
    expect(pins,['s1']);
    for(final id in ['s1','s2','s3'])expect(tester.widget<IconButton>(star(id)).tooltip,'Saving…');
    gates['s1']!.complete(true);await tester.pump();await tester.pump(const Duration(milliseconds:30));
    expect(pins,['s1','s3'],reason:'The same raster on a different project must still be pinned');
    gates['s3']!.complete(true);await tester.pump();await tester.pump(const Duration(milliseconds:30));
    expect(indexes,2);
    await tester.tap(star('s4'));await tester.pump();
    expect(tester.widget<IconButton>(star('s4')).tooltip,'Saving…');
    expect(pins,['s1','s3']);
    reindex.complete();await tester.pump();await tester.pump(const Duration(milliseconds:30));
    expect(pins,['s1','s3','s4']);
    gates['s4']!.complete(true);await tester.pumpAndSettle();
    expect(indexes,3);
    expect(protected,{'p1','p2','p3'});expect(favorites.length,2);
    for(final id in ['s1','s2','s3','s4'])expect(tester.widget<IconButton>(star(id)).tooltip,'Unfavourite');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Acknowledged favourite stays confirmed if the library refresh fails',(tester)async{
    f.size(tester,const Size(390,844));f.mock();app.main();await tester.pumpAndSettle();
    var indexes=0,pins=0,removals=0;
    final sent={'kind':'sent','id':'s','date':1700000000000,'hash':'same','size':100};
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'projects':case 'list':return [];
        case 'libraryIndex':
          indexes++;
          if(indexes==2)throw StateError('Index read interrupted');
          return jsonEncode({'tags':{},'trash':[],'photos':[sent,
            if(pins>0){...sent,'kind':'favorite','id':'f'}]});
        case 'libraryPin':pins++;return true;
        case 'libraryTrash':removals++;return 'trash';
        case 'thumb':return f.png;
      }
      return null;
    });
    await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    final star=find.descendant(of:find.byKey(const ValueKey('record-sent/s')),matching:find.byType(IconButton));
    await tester.tap(star);await tester.pumpAndSettle();
    expect(pins,1);expect(indexes,2);
    expect(tester.widget<IconButton>(star).tooltip,'Unfavourite');
    expect(tester.widget<IconButton>(star).onPressed,isNull,reason:'Do not remove an unknown favourite record');
    await tester.tap(star,warnIfMissed:false);await tester.pumpAndSettle();
    expect(pins,1);expect(removals,0);
    await tester.tap(find.text('Could not load photos · Retry'));await tester.pumpAndSettle();
    expect(indexes,3);expect(pins,1);
    expect(tester.widget<IconButton>(star).tooltip,'Unfavourite');
    expect(tester.widget<IconButton>(star).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
