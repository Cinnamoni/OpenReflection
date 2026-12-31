// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  final mock=fixtures.mock;
  final size=fixtures.size;
  final calls=fixtures.calls;
  final png=fixtures.png;
  testWidgets('An evicted request cannot overwrite a newer pending thumbnail or prevent retry',(tester)async{
    final others=Completer<Uint8List>();
    final first=<Completer<Uint8List?>>[];
    try{
      size(tester,const Size(390,844));
      mock(savedCount:89,thumbReply:(name){
        if(name!='f0.e13')return others.future;
        final reply=Completer<Uint8List?>();first.add(reply);return reply.future;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
      final gallery=find.byKey(const ValueKey('home-saved-gallery'));
      final position=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      Set<String> names()=>calls.where((c)=>c.method=='thumb').map((c)=>c.arguments['name'] as String).toSet();
      final step=position.viewportDimension/2;
      for(var i=1;i<=80&&names().length<45;i++){
        position.jumpTo((i*step).clamp(0.0,position.maxScrollExtent).toDouble());
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(names().length,greaterThanOrEqualTo(45));
      position.jumpTo(0);await tester.pump(const Duration(milliseconds:16));await tester.pump();
      expect(first.length,2);
      final tile=find.byKey(const ValueKey('home-saved-photo-f0.e13'));
      final placeholder=find.descendant(of:tile,matching:find.byIcon(Icons.hourglass_empty_rounded));
      expect(placeholder,findsOneWidget);
      first[0].complete(png);await tester.pump();await tester.pump();
      expect(placeholder,findsOneWidget,reason:'The old completion must not populate the new request.');
      first[1].complete(null);await tester.pumpAndSettle();
      final retry=find.byKey(const ValueKey('home-retry-thumbnail-f0.e13'));
      expect(retry,findsOneWidget);
      await tester.tap(retry);await tester.pump();
      expect(first.length,3);
      first[2].complete(png);await tester.pumpAndSettle();
      expect(retry,findsNothing);
      final image=find.descendant(of:tile,matching:find.byType(Image));
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
      await tester.pumpAndSettle();
      expect(placeholder,findsNothing);
    }finally{
      if(!others.isCompleted)others.complete(png);
      for(final reply in first){if(!reply.isCompleted)reply.complete(png);}
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(),isNull);
  });
  testWidgets('Saved-tab cache shares an in-flight request and retries a failed list on return',(tester)async{
    size(tester,const Size(390,844));mock(failListCall:1,savedCount:20);app.main();await tester.pumpAndSettle();
    final fav=find.byKey(const ValueKey('home-favourites'));
    final recent=find.byKey(const ValueKey('home-recent'));
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(find.text('Could not load photos'),findsOneWidget);
    await tester.tap(recent);await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-gallery')),findsOneWidget);
    expect(calls.where((c)=>c.method=='list').length,2);
    final response=Completer<List<String>>();
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    mock(savedResponse:response);app.main();await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pump();
    await tester.tap(recent);await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pump();
    expect(calls.where((c)=>c.method=='list').length,1);
    response.complete(['a.e13','b.e13']);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-gallery')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home revalidates cached saved collections after library mutations and leaving editor',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,removeSucceeds:true);app.main();await tester.pumpAndSettle();
    final fav=find.byKey(const ValueKey('home-favourites'));
    final sent=find.byKey(const ValueKey('home-sent'));
    final recent=find.byKey(const ValueKey('home-recent'));
    int lists(bool stars)=>calls.where((c)=>c.method=='list'&&c.arguments==stars).length;
    await tester.tap(fav);await tester.pumpAndSettle();
    await tester.tap(sent);await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(lists(true),1);expect(lists(false),1);
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('saved-library-options-f0.e13')));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-photo-f0.e13')),findsNothing);
    expect(lists(true),3);
    await tester.tap(sent);await tester.pumpAndSettle();
    expect(lists(false),2);
    await tester.tap(recent);await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    await tester.tap(fav);await tester.pumpAndSettle();
    expect(lists(true),4);expect(find.byKey(const ValueKey('home-saved-photo-f0.e13')),findsNothing);
    expect(tester.takeException(),isNull);
  });
  for(final throws in [false,true]){
    testWidgets('A late saved photo read failure is retryable without reloading the shelf (throws: $throws)',(tester)async{
      size(tester,const Size(390,844));mock(savedCount:30,failedSavedReads:1,throwSavedRead:throws);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
      final gallery=find.byKey(const ValueKey('home-saved-gallery'));
      final range=find.byKey(const ValueKey('home-saved-range'));
      final position=tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
      position.jumpTo(position.maxScrollExtent);await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'29–30 / 30');
      final photo=find.byKey(const ValueKey('home-saved-photo-s29.e13'));
      final listCount=calls.where((c)=>c.method=='list').length;
      final thumbCount=calls.where((c)=>c.method=='thumb').length;
      await tester.tap(photo);await tester.pumpAndSettle();
      expect(find.text('Could not open photo'),findsOneWidget);
      expect(find.byType(app.Review),findsNothing);
      await tester.tap(find.text('Retry'));await fixtures.settleSavedReview(tester);
      expect(find.byType(app.Review),findsOneWidget);
      expect(calls.where((c)=>c.method=='saved').length,2);
      await tester.pageBack();await tester.pumpAndSettle();
      expect(tester.widget<Text>(range).data,'29–30 / 30');
      expect(calls.where((c)=>c.method=='list').length,listCount);
      expect(calls.where((c)=>c.method=='thumb').length,thumbCount);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Cancel failed photo read and retry failures in View all',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,failedSavedReads:2);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-saved-photo-f0.e13')));await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='list').length,1);
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    await tester.tap(find.descendant(of:find.byType(app.LibraryGrid),matching:find.byType(Image)).first);
    await tester.pumpAndSettle();
    expect(find.text('Could not open photo'),findsOneWidget);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final throws in [false,true]){
    testWidgets('Failed thumbnail can retry just that image (throws: $throws)',(tester)async{
      size(tester,const Size(390,844));mock(savedCount:20,failedThumb:'f0.e13',throwThumb:throws);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
      final retry=find.byKey(const ValueKey('home-retry-thumbnail-f0.e13'));
      expect(retry,findsOneWidget);
      expect(tester.getSize(retry).width,greaterThanOrEqualTo(48));
      final thumbCount=calls.where((c)=>c.method=='thumb').length;
      await tester.tap(retry);await tester.pumpAndSettle();
      expect(retry,findsNothing);
      expect(calls.where((c)=>c.method=='thumb').length,thumbCount+1);
      expect(calls.where((c)=>c.method=='saved'),isEmpty);
      expect(calls.where((c)=>c.method=='list').length,1);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Missing thumbnail does not prevent opening the saved photo',(tester)async{
    size(tester,const Size(390,844));mock(failedThumb:'a.e13');
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-retry-thumbnail-a.e13')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-saved-photo-a.e13')));await fixtures.settleSavedReview(tester);
    expect(find.byType(app.Review),findsOneWidget);
    expect(calls.where((c)=>c.method=='saved').last.arguments,{'name':'a.e13','stars':true});
    await tester.pageBack();await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='list').length,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('A successful favourite save refreshes the library',(tester)async{
    size(tester,const Size(390,844));mock(starSucceeds:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-saved-photo-a.e13')));await fixtures.settleSavedReview(tester);
    await tester.tap(find.descendant(of:find.byType(app.Review),matching:find.byType(PopupMenuButton<String>)));
    await tester.pumpAndSettle();await tester.tap(find.text('Save to Favourites'));await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='star').length,1);
    expect(calls.where((c)=>c.method=='list').length,2);
    expect(tester.takeException(),isNull);
  });
  testWidgets('View all reuses only successful warm thumbnails for the active saved shelf',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20);app.main();await tester.pumpAndSettle();
    for(final stars in [true,false]){
      await tester.tap(find.byKey(ValueKey(stars?'home-favourites':'home-sent')));await tester.pumpAndSettle();
      final warm=calls.where((c)=>c.method=='thumb'&&c.arguments['stars']==stars)
        .map((c)=>c.arguments['name'] as String).toSet();
      expect(warm.length,greaterThanOrEqualTo(2));
      calls.clear();
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      final reads=calls.where((c)=>c.method=='thumb').toList();
      final duplicated=reads.where((c)=>warm.contains(c.arguments['name'])).length;
      debugPrint('FULL LIBRARY stars=$stars, warm=${warm.length}, new reads=${reads.length}, duplicate reads=$duplicated');
      expect(duplicated,0);
      expect(reads.length,greaterThan(0),reason:'Previously unseen photos are still loaded from the native store.');
      expect(calls.where((c)=>c.method=='list'&&c.arguments==stars).length,1);
      expect(find.text('20 photos'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pageBack();await tester.pumpAndSettle();
    }
  });
  testWidgets('View all does not inherit a failed thumbnail from Home',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,failedThumb:'f0.e13',throwThumb:true);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-retry-thumbnail-f0.e13')),findsOneWidget);
    calls.clear();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length,1);
    expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f1.e13'),isEmpty);
    expect(find.byKey(const ValueKey('library-retry-thumbnail-f0.e13')),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Full library is image-first, lazy, and bounded with 89 favourites',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:89);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.text('89 photos'),findsOneWidget);
    final grid=find.byKey(const ValueKey('saved-library-grid'));
    final delegate=tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount,2);
    final images=find.descendant(of:grid,matching:find.byType(Image));
    expect(tester.widget<Image>(images.first).fit,BoxFit.contain);
    expect(calls.where((c)=>c.method=='thumb').length,lessThan(25));
    final pos=tester.state<ScrollableState>(find.descendant(of:grid,matching:find.byType(Scrollable))).position;
    final step=delegate.mainAxisExtent!*6;
    for(double offset=step;offset<pos.maxScrollExtent;offset+=step){
      pos.jumpTo(offset);await tester.pumpAndSettle();
    }
    pos.jumpTo(pos.maxScrollExtent);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saved-library-photo-f88.e13')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('saved-library-photo-f88.e13')));
    await tester.pumpAndSettle();expect(find.byType(app.Review),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saved-library-photo-f88.e13')),findsOneWidget);
    final firstReads=calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length;
    pos.jumpTo(0);await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='f0.e13').length,firstReads+1);
    final lists=calls.where((c)=>c.method=='list').length;
    await tester.pageBack();await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='list').length,lists);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Sent library can reverse order and retry an initial list failure',(tester)async{
    size(tester,const Size(390,844));mock(savedCount:20,failListCall:2);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.text('Could not load photos'),findsOneWidget);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.text('20 photos'),findsOneWidget);
    final first=find.byKey(const ValueKey('saved-library-photo-s0.e13'));
    expect(first.hitTestable(),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('saved-library-sort')));await tester.pumpAndSettle();
    expect(find.text('Oldest first'),findsOneWidget);
    expect(find.byKey(const ValueKey('saved-library-photo-s19.e13')).hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final succeeds in [false,true]){
    testWidgets('Library delete confirms and reports the native outcome (success: $succeeds)',(tester)async{
      size(tester,const Size(390,844));mock(savedCount:20,removeSucceeds:succeeds);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      final menu=find.byKey(const ValueKey('saved-library-options-f0.e13'));
      Future<void> ask()async{
        await tester.tap(menu);await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
        expect(find.text('Delete this saved photo?'),findsOneWidget);
      }
      await ask();await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
      expect(calls.where((c)=>c.method=='remove'),isEmpty);
      await ask();await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
      expect(calls.where((c)=>c.method=='remove').length,1);
      expect(find.text(succeeds?'19 photos':'20 photos'),findsOneWidget);
      expect(menu,succeeds?findsNothing:findsOneWidget);
      if(!succeeds)expect(find.text('Could not delete photo. Please try again.'),findsOneWidget);
      await tester.pageBack();await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-saved-photo-f0.e13')),succeeds?findsNothing:findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Bokmål full library fits a narrow display with larger text',(tester)async{
    size(tester,const Size(320,700),scale:1.8);mock(nb:true,savedCount:20);
    app.main();await tester.pumpAndSettle();
    final favourite=find.byKey(const ValueKey('home-favourites'));
    if(favourite.evaluate().isEmpty)await tester.scrollUntilVisible(favourite,120,
      scrollable:find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(favourite);await tester.pumpAndSettle();
    await tester.tap(favourite);await tester.pumpAndSettle();
    final all=find.text('Vis alle');await tester.ensureVisible(all);await tester.pumpAndSettle();
    await tester.tap(all);await tester.pumpAndSettle();
    expect(find.text('20 bilder'),findsOneWidget);
    expect(find.byTooltip('Oppdater bilder'),findsOneWidget);
    expect(find.byTooltip('Bildevalg'),findsWidgets);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Bokmål Sent sort remains accessible at large text',(tester)async{
    size(tester,const Size(320,700),scale:1.8);mock(nb:true,savedCount:20);
    app.main();await tester.pumpAndSettle();
    final sent=find.byKey(const ValueKey('home-sent'));
    if(sent.evaluate().isEmpty)await tester.scrollUntilVisible(sent,120,
      scrollable:find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(sent);await tester.pumpAndSettle();
    await tester.tap(sent);await tester.pumpAndSettle();
    final all=find.text('Vis alle');await tester.ensureVisible(all);await tester.pumpAndSettle();
    await tester.tap(all);await tester.pumpAndSettle();
    final sort=find.byKey(const ValueKey('saved-library-sort'));
    expect(find.text('Nyeste først'),findsOneWidget);
    await tester.tap(sort);await tester.pumpAndSettle();
    expect(find.text('Eldste først'),findsOneWidget);expect(tester.takeException(),isNull);
  });
  testWidgets('Artwork-only menus identify the current project and its album',(tester)async{
    size(tester,const Size(320,780),scale:1.8);mock(count:20,olderTags:true);
    app.main();await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final menu=find.descendant(of:gallery,matching:find.byKey(const ValueKey('home-project-actions-a')));
    if(gallery.evaluate().isEmpty)await tester.scrollUntilVisible(gallery,100,scrollable:find.descendant(
      of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
    await tester.ensureVisible(menu);await tester.pumpAndSettle();
    expect(find.text('Sunflower study'),findsNothing);
    await tester.tap(menu);await tester.pumpAndSettle();
    final heading=find.byKey(const ValueKey('project-menu-heading'));
    expect(find.descendant(of:heading,matching:find.text('Sunflower study')),findsOneWidget);
    final headingItem=find.ancestor(of:heading,matching:find.byType(PopupMenuItem<String>));
    expect(tester.widget<PopupMenuItem<String>>(headingItem).enabled,isFalse);
    await tester.tap(heading);await tester.pumpAndSettle();
    expect(heading,findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    final manage=find.text('Manage');
    await tester.ensureVisible(manage);await tester.pumpAndSettle();
    await tester.tap(manage);await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Illustration 20');await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-p19'));
    final options=find.descendant(of:tile,matching:find.byType(PopupMenuButton<String>));
    expect(find.descendant(of:tile,matching:find.byType(Text)),findsNothing);
    await tester.tap(options);await tester.pumpAndSettle();
    expect(find.descendant(of:heading,matching:find.text('Illustration 20')),findsOneWidget);
    expect(find.descendant(of:heading,matching:find.text('Album: Archived artwork · Favourite project')),findsOneWidget);
    expect(find.text('Unfavourite'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Recent project menus edit title and album without opening Manage',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final menu=find.descendant(of:gallery,matching:find.byKey(const ValueKey('home-project-actions-a')));
    expect(find.descendant(of:menu,matching:find.byTooltip('Project options: Sunflower study')),findsOneWidget);
    await tester.tap(menu);await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'New sunflower');await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(find.byKey(const ValueKey('home-open-project-a'))).properties.label,'New sunflower');
    expect(find.text('New sunflower'),findsNothing);
    expect(find.descendant(of:menu,matching:find.byTooltip('Project options: New sunflower')),findsOneWidget);
    var tags=jsonDecode(calls.where((c)=>c.method=='projectTags').last.arguments as String);
    expect(tags['a']['name'],'New sunflower');expect(tags['b']['name'],'Pastel kimono');
    await tester.tap(menu);await tester.pumpAndSettle();
    await tester.tap(find.text('Set album'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Landscape studies');await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    tags=jsonDecode(calls.where((c)=>c.method=='projectTags').last.arguments as String);
    expect(tags['a']['album'],'Landscape studies');
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    expect(find.widgetWithText(FilterChip,'Landscape studies'),findsOneWidget);
    expect(calls.where((c)=>c.method=='removeProject'||c.method=='copyProject'),isEmpty);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Home favourites are visible and shared with Manage filters',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final artwork=find.byKey(const ValueKey('home-open-project-a'));
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final menu=find.descendant(of:gallery,matching:find.byKey(const ValueKey('home-project-actions-a')));
    expect(tester.widget<Semantics>(artwork).properties.label,'Sunflower study');
    await tester.tap(menu);await tester.pumpAndSettle();
    await tester.tap(find.text('Favourite'));await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(artwork).properties.label,'Sunflower study, Favourite project');
    expect(find.descendant(of:artwork,matching:find.byIcon(Icons.favorite)),findsOneWidget);
    final saved=jsonDecode(calls.where((c)=>c.method=='projectTags').last.arguments as String);
    expect(saved['a']['star'],isTrue);expect(saved['a']['name'],'Sunflower study');expect(saved['b']['name'],'Pastel kimono');
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-a'));
    expect(tile,findsOneWidget);expect(find.byKey(const ValueKey('manage-project-b')),findsNothing);
    expect(find.descendant(of:tile,matching:find.byIcon(Icons.favorite)),findsOneWidget);
    await tester.tap(find.descendant(of:tile,matching:find.byTooltip('Project options')));await tester.pumpAndSettle();
    await tester.tap(find.text('Unfavourite'));await tester.pumpAndSettle();
    expect(tile,findsNothing);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(artwork).properties.label,'Sunflower study');
    expect(tester.takeException(),isNull);
  });
  for(final throws in [false,true]){
    testWidgets('Failed favourite metadata is not shown or filtered (throws: $throws)',(tester)async{
      size(tester,const Size(390,844));mock(failTagWrite:throws,tagSucceeds:false);app.main();await tester.pumpAndSettle();
      final artwork=find.byKey(const ValueKey('home-open-project-a'));
      await tester.tap(find.byTooltip('Project options: Sunflower study'));await tester.pumpAndSettle();
      await tester.tap(find.text('Favourite'));await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(artwork).properties.label,'Sunflower study');
      expect(find.text('Could not save project. Please try again.'),findsOneWidget);
      await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
      final tile=find.byKey(const ValueKey('manage-project-a'));
      await tester.tap(find.descendant(of:tile,matching:find.byTooltip('Project options')));await tester.pumpAndSettle();
      await tester.tap(find.text('Favourite'));await tester.pumpAndSettle();
      expect(find.descendant(of:tile,matching:find.byIcon(Icons.favorite)),findsNothing);
      await tester.tap(find.byTooltip('Favourites'));await tester.pumpAndSettle();
      expect(find.text('No matching projects'),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Manage locks competing metadata actions until acknowledgement',(tester)async{
    final response=Completer<bool>();
    size(tester,const Size(390,844));mock(tagResponse:response);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-a'));
    final menu=find.descendant(of:tile,matching:find.byType(PopupMenuButton<String>));
    await tester.tap(menu);await tester.pumpAndSettle();
    await tester.tap(find.text('Favourite'));
    await tester.pump(const Duration(milliseconds:300));
    expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isFalse);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled,isFalse);
    expect(find.descendant(of:tile,matching:find.byIcon(Icons.favorite)),findsNothing);
    expect(calls.where((c)=>c.method=='projectTags').length,1);
    response.complete(true);await tester.pumpAndSettle();
    expect(tester.widget<PopupMenuButton<String>>(menu).enabled,isTrue);
    expect(find.descendant(of:tile,matching:find.byIcon(Icons.favorite)),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Failed project rename retains the existing name',(tester)async{
    size(tester,const Size(390,844));mock(failTagWrite:true);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Project options: Sunflower study'));await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Unsaved rename');await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(find.byKey(const ValueKey('home-open-project-a'))).properties.label,'Sunflower study');
    expect(find.text('Unsaved rename'),findsNothing);
    expect(find.text('Could not save project. Please try again.'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Saved shelves reserve artwork area while loading',(tester)async{
    final response=Completer<List<String>>();
    size(tester,const Size(390,844));mock(savedResponse:response);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pump();
    final loading=find.byKey(const ValueKey('home-saved-loading'));
    expect(loading,findsOneWidget);final reserved=tester.getSize(loading);
    response.complete(['a.e13','b.e13']);await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    expect(gallery,findsOneWidget);expect(tester.getSize(gallery).height,reserved.height);
    expect(tester.takeException(),isNull);
  });
}
