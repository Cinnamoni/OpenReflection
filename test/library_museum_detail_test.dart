// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (reduced,large) in [(false,false),(true,true)])testWidgets(
    'Museum opens any artwork immediately, retains its camera and routes contextual actions (reduced=$reduced,large=$large)',(tester)async{
    f.size(tester,large?const Size(320,780):const Size(390,844),scale:large?2:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.mock();
    final requests=<Completer<Uint8List?>>[],ids=<String>[],exports=<String>[];
    int thumbs=0,transfers=0;
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark','animationMode':'Full'};
        case 'projects':return [for(int i=0;i<24;i++)['p$i',100-i,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<24;i++)'p$i':{'name':'Artwork $i'}},
          'photos':[for(int i=0;i<24;i++){'kind':'favorite','id':'f$i','project':'p$i','date':100-i,
            'hash':'h$i','size':100}],'trash':[]});
        case 'list':return [];
        case 'thumb':thumbs++;return f.png;
        case 'libraryProof':
          ids.add((call.arguments as Map)['id'] as String);
          final pending=Completer<Uint8List?>();requests.add(pending);return pending.future;
        case 'libraryExport':
          exports.add((call.arguments as List).first['id'] as String);return true;
        case 'libraryReview':case 'transfer':transfers++;return null;
        case 'librarySummaries':return '{}';
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> settledTap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      await tester.tap(target);await tester.pumpAndSettle();
    }
    Future<void> timedTap(Finder target)async{
      await tester.ensureVisible(target);await tester.pump();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pump();await tester.pump(const Duration(milliseconds:400));
    }
    Future<void> back()async{
      await tester.binding.handlePopRoute();await tester.pump();
      await tester.pump(const Duration(milliseconds:400));
    }
    await settledTap(find.text('Manage'));await settledTap(find.byKey(const ValueKey('home-favourites')));
    await settledTap(find.byKey(const ValueKey('library-favourites-gallery-toggle')));
    await settledTap(find.byTooltip('Gallery room'));
    final wall=find.byKey(const ValueKey('museum-gallery-wall'));
    final prints=find.byKey(const ValueKey('museum-gallery-prints'));
    final count=find.byKey(const ValueKey('favourites-gallery-position'));
    final detail=find.byKey(const ValueKey('museum-artwork-detail'));
    final options=find.byKey(const ValueKey('museum-artwork-options'));
    Finder art(int i)=>find.byKey(ValueKey('record-favorite/f$i'));
    ValueNotifier<Offset> camera()=>((tester.widget<Flow>(prints).delegate as dynamic).camera) as ValueNotifier<Offset>;
    final original=camera(),position=camera().value,selection=tester.widget<Text>(count).data;
    final beforeThumbs=thumbs,smallArt=tester.getRect(art(2));
    expect(ids,isEmpty);
    await timedTap(art(2));expect(detail,findsOneWidget);
    expect(ids,['f2']);expect(requests.single.isCompleted,isFalse,
      reason:'Open while the native proof is still waiting');
    expect(find.text('Artwork 2'),findsOneWidget);
    final largeArt=tester.getRect(find.byType(InteractiveViewer));
    expect(largeArt.width,greaterThan(smallArt.width*2));
    expect(largeArt.height,greaterThan(smallArt.height*2));
    expect(find.byType(BackButton).hitTestable(),findsOneWidget);
    expect(options.hitTestable(),findsOneWidget);
    expect(thumbs,beforeThumbs,reason:'Keep the cached artwork while the full proof loads');
    // Cancellation of the context menu must keep the enlarged image.
    await timedTap(options);
    expect(find.text('Unfavourite'),findsOneWidget);
    expect(find.text('Preview'),findsNothing);
    await back();expect(detail,findsOneWidget);expect(requests.single.isCompleted,isFalse);
    // Back is possible before any native response; no old proof can
    // subsequently reopen the image or move the gallery.
    await back();expect(detail,findsNothing);expect(wall,findsOneWidget);
    expect(camera(),same(original));expect(camera().value,position);
    expect(tester.widget<Text>(count).data,selection);
    requests.first.complete(f.png);await tester.pump();await tester.pump(const Duration(milliseconds:300));
    expect(detail,findsNothing);expect(camera().value,position);
    // Another artwork uses its own request; failure retains the visible
    // thumbnail and offers retry without returning to the room.
    await timedTap(art(1));expect(ids,['f2','f1']);expect(detail,findsOneWidget);
    requests[1].complete(null);await tester.pump();await tester.pump(const Duration(milliseconds:100));
    expect(find.text('Retry preview'),findsOneWidget);
    await timedTap(find.text('Retry preview'));
    expect(ids,['f2','f1','f1']);
    requests[2].complete(f.png);await tester.pump();
    await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:100)));
    await tester.pump(const Duration(milliseconds:16));await tester.pump();
    expect(find.byKey(const ValueKey('museum-proof-2')),findsOneWidget);
    // The context menu routes the exact enlarged record, not the
    // previously centered record. No transfer starts from opening art.
    await timedTap(options);
    final export=find.text('Export PNG');
    if(export.evaluate().isEmpty){
      final sheet=find.descendant(of:find.byType(BottomSheet),matching:find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(export,120,scrollable:sheet);
    }
    await timedTap(export);
    await tester.pumpAndSettle();
    expect(exports,['f1']);expect(transfers,0);
    expect(detail,findsNothing);expect(wall,findsOneWidget);
    expect(camera(),same(original));expect(camera().value,position);
    expect(tester.widget<Text>(count).data,selection);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
