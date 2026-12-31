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
  testWidgets('Home language globe opens an explicit picker and saves the chosen language',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final globe=find.byKey(const ValueKey('home-language'));
    final writes=()=>calls.where((c)=>c.method=='setLanguage');
    expect(find.byTooltip('Language: English (UK)'),findsOneWidget);
    expect(find.text('Norsk'),findsNothing);
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(find.text('Choose language'),findsOneWidget);
    final en=find.widgetWithText(ListTile,'English (UK)');
    final nb=find.widgetWithText(ListTile,'Norsk (Bokmål)');
    expect(tester.widget<ListTile>(en).selected,isTrue);
    expect(find.descendant(of:en,matching:find.text('Current language')),findsOneWidget);
    await tester.tap(en);await tester.pumpAndSettle();
    expect(writes(),isEmpty);
    await tester.tap(globe);await tester.pumpAndSettle();
    await tester.tap(nb);await tester.pumpAndSettle();
    expect(writes().length,1);expect(writes().last.arguments,'nb');
    expect(find.text('Velg bilde'),findsOneWidget);
    expect(find.byTooltip('Språk: Norsk (Bokmål)'),findsOneWidget);
    // Reopening the app reads the setting from the native catalogue.
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    app.main();await tester.pumpAndSettle();
    expect(find.byTooltip('Språk: Norsk (Bokmål)'),findsOneWidget);
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(nb).selected,isTrue);
    expect(find.descendant(of:nb,matching:find.text('Nåværende språk')),findsOneWidget);
    await tester.tap(en);await tester.pumpAndSettle();
    expect(find.text('Choose photo'),findsOneWidget);
    expect(writes().length,2);
    expect(tester.takeException(),isNull);
  });
  testWidgets('US English persists across a restart and can switch back to UK',(tester)async{
    size(tester,const Size(390,844));mock();app.main();await tester.pumpAndSettle();
    final globe=find.byKey(const ValueKey('home-language'));
    await tester.tap(globe);await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,'English (US)'));await tester.pumpAndSettle();
    expect(calls.lastWhere((c)=>c.method=='setLanguage').arguments,'en-US');
    await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
    app.main();await tester.pumpAndSettle();
    expect(find.byTooltip('Language: English (US)'),findsOneWidget);
    expect(app.tr('Colours'),'Colors');
    await tester.tap(globe);await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,'English (UK)'));await tester.pumpAndSettle();
    expect(calls.lastWhere((c)=>c.method=='setLanguage').arguments,'en');
    expect(app.tr('Colours'),'Colours');
  });
  testWidgets('Failed language save retains the current language at narrow size and large text',(tester)async{
    size(tester,const Size(320,700),scale:1.8);mock(languageSaveSucceeds:false);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-language')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,'Norsk (Bokmål)'));await tester.pumpAndSettle();
    expect(find.byTooltip('Language: English (UK)'),findsOneWidget);
    expect(find.text('Could not save language. Try again.'),findsOneWidget);
    expect(find.text('Velg bilde'),findsNothing);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Empty saved collections show useful guidance',(tester)async{
    size(tester,const Size(390,844));mock(saved:false);app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    expect(find.text('No favourites yet'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
    expect(find.text('No sent photos yet'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final hasHistory in [false,true]){
    testWidgets('Other mode explains Sent without hiding direct transfer history (history: $hasHistory)',(tester)async{
      size(tester,const Size(390,844));mock(hardware:'other',saved:hasHistory,savedCount:20);
      app.main();await tester.pumpAndSettle();
      final fav=find.byKey(const ValueKey('home-favourites'));
      final sent=find.byKey(const ValueKey('home-sent'));
      final note=find.byKey(const ValueKey('home-direct-sent-only'));
      final detail=find.text('Shared images are not added to Sent. Save a prepared photo to Favourites for quick access.');
      await tester.tap(fav);await tester.pumpAndSettle();
      expect(note,findsNothing);
      await tester.tap(sent);await tester.pumpAndSettle();
      expect(note,findsOneWidget);
      expect(detail,hasHistory?findsNothing:findsOneWidget);
      expect(find.text('Photos sent to your frame appear here.'),findsNothing);
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('library-direct-sent-only')),hasHistory?findsOneWidget:findsNothing);
      if(hasHistory){
        expect(find.text('20 photos'),findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('saved-library-photo-s0.e13')));await tester.pumpAndSettle();
        expect(find.text('Share image'),findsOneWidget);
        expect(calls.where((c)=>c.method=='send'||c.method=='sharePhoto'),isEmpty);
      }else expect(detail,findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Other Sent guidance fits narrow Bokmål layout at large text',(tester)async{
    size(tester,const Size(320,700),scale:1.8);mock(hardware:'other',nb:true,savedCount:20);
    app.main();await tester.pumpAndSettle();
    final tab=find.byKey(const ValueKey('home-sent'));
    final scrollable=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first;
    if(tab.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(tab,120,scrollable:scrollable);
    await tester.ensureVisible(tab);await tester.pumpAndSettle();await tester.tap(tab);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-direct-sent-only')),findsOneWidget);
    final view=find.text('Vis alle');
    if(view.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(view,120,scrollable:scrollable);
    await tester.ensureVisible(view);await tester.pumpAndSettle();await tester.tap(view);await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('library-direct-sent-only')),findsOneWidget);
    expect(find.text('Kun direkte sendinger'),findsOneWidget);
    expect(find.byKey(const ValueKey('saved-library-grid')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final mode in ['Dark','Light','OLED']){
    testWidgets('Current layout remains usable on narrow screens with large text: '+mode,(tester)async{
      size(tester,const Size(320,640),scale:1.8);mock(mode:mode,recent:false);app.main();await tester.pumpAndSettle();
      final choose=find.text('Choose photo');
      if(choose.evaluate().isEmpty)await tester.scrollUntilVisible(choose,140);
      expect(choose,findsOneWidget);
      final collage=find.text('Create collage');
      if(collage.evaluate().isEmpty)await tester.scrollUntilVisible(collage,140);
      expect(collage,findsOneWidget);
      final favourites=find.byKey(const ValueKey('home-favourites'));
      if(favourites.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(favourites,120,
        scrollable:find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      await tester.tap(favourites);await tester.pumpAndSettle();
      final saved=find.byKey(const ValueKey('home-saved-gallery'));
      await tester.scrollUntilVisible(saved,100,scrollable:find.descendant(
        of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      expect(saved,findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  for(final code in ['fr','ar']){
    testWidgets('Selected Home tab stays visible after accessibility resize: $code',(tester)async{
      size(tester,const Size(390,844));mock(code:code,count:20,savedCount:20);
      app.main();await tester.pumpAndSettle();
      final sent=find.byKey(const ValueKey('home-sent'));
      await tester.tap(sent);await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
      tester.view.physicalSize=const Size(320,780);
      tester.platformDispatcher.textScaleFactorTestValue=2.1;
      await tester.pumpAndSettle();
      final dashboard=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first;
      final tabs=find.byKey(const ValueKey('home-library-tabs'));
      if(tabs.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(tabs,120,scrollable:dashboard);
      // Vertical scrolling must not incidentally reveal the selected horizontal tab.
      final frame=tester.getRect(tabs),selected=tester.getRect(sent);
      expect(selected.left,greaterThanOrEqualTo(frame.left-0.1));
      expect(selected.right,lessThanOrEqualTo(frame.right+0.1));
      expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
      final strip=find.byKey(const ValueKey('home-library-tab-scroll'));
      final position=tester.state<ScrollableState>(find.descendant(of:strip,matching:find.byType(Scrollable))).position;
      expect(position.pixels,greaterThan(0));
      // Deliberately browse back without selecting a tab. An unrelated rebuild
      // from opening/closing the language picker must not fight the swipe.
      position.jumpTo(0);await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-language')));await tester.pumpAndSettle();
      expect(find.byType(BottomSheet),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(position.pixels,closeTo(0,.1));
      expect(tester.widget<Semantics>(sent).properties.selected,isTrue);
      final recent=find.byKey(const ValueKey('home-recent'));
      await tester.tap(recent);await tester.pumpAndSettle();
      expect(tester.widget<Semantics>(recent).properties.selected,isTrue);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Arabic artwork paging mirrors arrows and preserves shelf position',(tester)async{
    size(tester,const Size(390,844));mock(code:'ar',count:20,savedCount:20);
    app.main();await tester.pumpAndSettle();
    final gallery=find.byKey(const ValueKey('home-project-gallery'));
    final next=find.byKey(const ValueKey('home-recent-next'));
    final previous=find.byKey(const ValueKey('home-recent-previous'));
    final range=find.byKey(const ValueKey('home-recent-range'));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(of:gallery,matching:find.byType(Scrollable))).position;
    expect(position().axisDirection,AxisDirection.left);
    expect(tester.getCenter(next).dx,lessThan(tester.getCenter(previous).dx));
    expect((tester.widget<IconButton>(next).icon as Icon).icon!.matchTextDirection,isTrue);
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    await tester.tap(next);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'3–4 / 20');
    final offset=position().pixels;
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-recent')));await tester.pumpAndSettle();
    expect(position().pixels,closeTo(offset,1));
    await tester.tap(previous);await tester.pumpAndSettle();
    expect(tester.widget<Text>(range).data,'1–2 / 20');
    expect(tester.takeException(),isNull);
  });

  for(final stars in [true,false]){
    for(final duringRefresh in [false,true]){
      testWidgets('Home receives current saved index without duplicate reads: $stars/$duringRefresh',(tester)async{
        var names=['old.e13','keep.e13','third.e13'];
        size(tester,const Size(390,844));
        mock(savedNames:(_)=>List.of(names));app.main();await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey(stars?'home-favourites':'home-sent')));await tester.pumpAndSettle();
        final old=find.byKey(const ValueKey('home-saved-photo-old.e13'));
        final fresh=find.byKey(const ValueKey('home-saved-photo-new.e13'));
        final keep=find.byKey(const ValueKey('home-saved-photo-keep.e13'));
        expect(old,findsOneWidget);
        expect(keep,findsOneWidget);
        if(!duringRefresh)names=['new.e13','keep.e13','third.e13'];
        await tester.tap(find.text('View all'));await tester.pumpAndSettle();
        if(duringRefresh){
          expect(find.byKey(const ValueKey('saved-library-photo-old.e13')),findsOneWidget);
          names=['new.e13','keep.e13','third.e13'];
          await tester.tap(find.byTooltip('Refresh photos'));await tester.pumpAndSettle();
        }
        expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
        expect(find.byKey(const ValueKey('saved-library-photo-old.e13')),findsNothing);
        final lists=calls.where((c)=>c.method=='list').length;
        await tester.pageBack();await tester.pumpAndSettle();
        expect(fresh,findsOneWidget);
        expect(old,findsNothing);
        expect(keep,findsOneWidget);
        expect(calls.where((c)=>c.method=='list').length,lists);
        expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='keep.e13').length,1);
        expect(tester.takeException(),isNull);
      });
    }
  }
  testWidgets('Full library refresh to empty clears old Home photos',(tester)async{
    var names=['old.e13','keep.e13'];
    size(tester,const Size(390,844));mock(savedNames:(_)=>List.of(names));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    names=[];
    await tester.tap(find.byTooltip('Refresh photos'));await tester.pumpAndSettle();
    expect(find.text('No favourites yet'),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.text('No favourites yet'),findsOneWidget);
    expect(find.byKey(const ValueKey('home-saved-photo-old.e13')),findsNothing);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Late Home list cannot overwrite a newer full library snapshot',(tester)async{
    final older=Completer<List<String>>();
    var reads=0;
    size(tester,const Size(390,844));
    mock(savedNames:(_)=>++reads==1?older.future:['new.e13','keep.e13']);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pump();
    expect(find.byKey(const ValueKey('home-saved-loading')),findsOneWidget);
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
    older.complete(['old.e13','keep.e13']);await tester.pumpAndSettle();
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-photo-new.e13')),findsOneWidget);
    expect(find.byKey(const ValueKey('home-saved-photo-old.e13')),findsNothing);
    expect(reads,2);
    expect(tester.takeException(),isNull);
  });

  for(final code in ['en','fr','ar']){
    testWidgets('Saved library failed refresh keeps photos and persistent retry: $code',(tester)async{
      var names=['old.e13','keep.e13'];
      size(tester,const Size(320,780),scale:1.8);
      mock(code:code,savedNames:(_)=>List.of(names),failListCall:3);
      app.main();await tester.pumpAndSettle();
      final fav=find.byKey(const ValueKey('home-favourites'));
      final scroll=find.descendant(of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first;
      if(fav.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(fav,120,scrollable:scroll);
      await tester.ensureVisible(fav);await tester.pumpAndSettle();
      await tester.tap(fav);await tester.pumpAndSettle();
      final all=find.text(app.tr('View all'));
      if(all.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(all,120,scrollable:scroll);
      await tester.ensureVisible(all);await tester.pumpAndSettle();await tester.tap(all);await tester.pumpAndSettle();
      final keep=find.byKey(const ValueKey('saved-library-photo-keep.e13'));
      expect(keep,findsOneWidget);
      await tester.tap(find.byTooltip(app.tr('Refresh photos')));await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds:10));await tester.pumpAndSettle();
      final error=find.byKey(const ValueKey('saved-library-refresh-error'));
      expect(error,findsOneWidget);
      expect(find.text(app.tr('Could not load photos')),findsOneWidget);
      expect(find.byKey(const ValueKey('saved-library-photo-old.e13')).hitTestable(),findsOneWidget);
      final grid=find.byKey(const ValueKey('saved-library-grid'));
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,2);
      expect(tester.getSize(grid).height,greaterThan(100));
      names=['new.e13','keep.e13'];
      await tester.tap(find.descendant(of:error,matching:find.text(app.tr('Retry'))));await tester.pumpAndSettle();
      expect(error,findsNothing);
      expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
      expect(calls.where((c)=>c.method=='thumb'&&c.arguments['name']=='keep.e13').length,1);
      await tester.tap(find.byType(BackButton));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home-saved-photo-new.e13')),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('A failed empty-library refresh is not reported as an empty collection',(tester)async{
    var names=<String>[];
    size(tester,const Size(390,844));mock(savedNames:(_)=>List.of(names),failListCall:3);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));await tester.pumpAndSettle();
    expect(find.text('No favourites yet'),findsOneWidget);
    await tester.tap(find.byTooltip('Refresh photos'));await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:10));await tester.pumpAndSettle();
    expect(find.text('Could not load photos'),findsOneWidget);
    expect(find.text('No favourites yet'),findsNothing);
    names=['new.e13'];
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-saved-photo-new.e13')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Current language stays first after choosing another installed pack',(tester)async{
    size(tester,const Size(393,851));mock(code:'vi');app.main();await tester.pumpAndSettle();
    final globe=find.byKey(const ValueKey('home-language'));
    final vietnamese=find.widgetWithText(ListTile,'Tiếng Việt');
    final japanese=find.widgetWithText(ListTile,'日本語');
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(vietnamese.hitTestable(),findsOneWidget);
    expect(tester.widget<ListTile>(vietnamese).selected,isTrue);
    await tester.tap(vietnamese);await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='setLanguage'),isEmpty);
    await tester.tap(globe);await tester.pumpAndSettle();
    final sheet=find.byType(BottomSheet);
    final scroll=find.descendant(of:sheet,matching:find.byType(Scrollable)).first;
    if(japanese.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(japanese,150,scrollable:scroll);
    await tester.ensureVisible(japanese);await tester.pumpAndSettle();
    await tester.tap(japanese);await tester.pumpAndSettle();
    expect(app.currentLanguage.code,'ja');
    expect(calls.where((c)=>c.method=='setLanguage').map((c)=>c.arguments),['ja']);
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(japanese.hitTestable(),findsOneWidget);
    expect(tester.widget<ListTile>(find.descendant(of:sheet,matching:find.byType(ListTile)).first).selected,isTrue);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Language selection after releasing editor memory can reopen the saved project',(tester)async{
    size(tester,const Size(393,851));mock(code:'vi');app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(app.tr('Home')));await tester.pumpAndSettle();
    final released=calls.indexWhere((c)=>c.method=='releaseSource');
    expect(released,greaterThan(calls.indexWhere((c)=>c.method=='saveProject')));
    expect(calls[released].arguments,1);
    final globe=find.byKey(const ValueKey('home-language'));
    await tester.tap(globe);await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile,'Tiếng Việt').hitTestable(),findsOneWidget);
    final japanese=find.widgetWithText(ListTile,'日本語');
    final scroll=find.descendant(of:find.byType(BottomSheet),matching:find.byType(Scrollable)).first;
    if(japanese.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(japanese,150,scrollable:scroll);
    await tester.ensureVisible(japanese);await tester.pumpAndSettle();
    await tester.tap(japanese);await tester.pumpAndSettle();
    expect(app.currentLanguage.code,'ja');
    await tester.tap(find.byKey(const ValueKey('home-continue-project')));await tester.pumpAndSettle();
    expect(find.text(app.tr('Done')),findsOneWidget);
    expect(calls.where((c)=>c.method=='openProject').length,2);
    expect(calls.where((c)=>c.method=='releaseSource').length,1);
    expect(tester.takeException(),isNull);
  });

}
