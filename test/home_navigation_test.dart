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
  testWidgets('Long project search starts at the first matching artwork',(tester)async{
    size(tester,const Size(390,844));mock(count:90);app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    await tester.tap(find.byKey(const ValueKey('manage-projects-scope')));await tester.pumpAndSettle();
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
      of:grid,matching:find.byType(Scrollable)).first).position;
    position().jumpTo(position().maxScrollExtent*.70);await tester.pumpAndSettle();
    expect(position().pixels,greaterThan(500));
    await tester.enterText(find.byType(TextField),'Illustration');await tester.pumpAndSettle();
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,88);
    expect(position().pixels,0,reason:'Search must expose the first match, not retain the old deep offset.');
    expect(find.byKey(const ValueKey('manage-project-p2')).hitTestable(),findsOneWidget);
  });

  for(final code in ['en','ar']){
    testWidgets('Large Manage grid has quick return and resets sorting/search ($code)',(tester)async{
      final narrow=code=='ar';
      size(tester,narrow?const Size(320,780):const Size(393,851),scale:narrow?1.8:1);
      mock(count:90,code:code);app.main();await tester.pumpAndSettle();
      final manage=find.text(app.tr('Manage'));
      if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
        of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(manage);await tester.pumpAndSettle();
      await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('manage-project-grid'));
      final scope=find.byKey(const ValueKey('manage-projects-scope'));
      final top=find.byTooltip(app.tr('Back to top'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
        of:grid,matching:find.byType(Scrollable)).first).position;
      Future<void> deep()async{
        position().jumpTo(position().maxScrollExtent*.8);await tester.pumpAndSettle();
        expect(position().pixels,greaterThan(position().viewportDimension));
        expect(top.hitTestable(),findsOneWidget);
      }
      expect(top,findsNothing);
      await tester.tap(scope);await tester.pumpAndSettle();
      await deep();await tester.tap(top);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      expect(find.byKey(const ValueKey('manage-project-a')).hitTestable(),findsOneWidget);
      await deep();
      await tester.enterText(find.byType(TextField),'Illustration');await tester.pumpAndSettle();
      expect(position().pixels,0);expect(find.byKey(const ValueKey('manage-project-p2')).hitTestable(),findsOneWidget);
      await deep();
      final sort=find.byType(DropdownButton<String>);
      await tester.ensureVisible(sort);await tester.tap(sort.hitTestable());await tester.pumpAndSettle();
      await tester.tap(find.text(app.tr('Name')).last);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      await deep();
      await tester.tap(find.byKey(const ValueKey('manage-clear-filters')).hitTestable());await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,90);
      expect(calls.where((c)=>['removeProject','openProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
    testWidgets('Large saved photo grid jumps to the top without opening a photo ($code)',(tester)async{
      final narrow=code=='ar';
      size(tester,narrow?const Size(320,780):const Size(393,851),scale:narrow?1.8:1);
      mock(code:code,savedCount:90);app.main();await tester.pumpAndSettle();
      final tab=find.byKey(ValueKey(narrow?'home-sent':'home-favourites'));
      await tester.ensureVisible(tab);await tester.pumpAndSettle();await tester.tap(tab);await tester.pumpAndSettle();
      final all=find.text(app.tr('View all'));
      await tester.ensureVisible(all);await tester.pumpAndSettle();await tester.tap(all.hitTestable());await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('saved-library-grid'));
      final top=find.byTooltip(app.tr('Back to top'));
      final first=find.byKey(ValueKey('saved-library-photo-${narrow?"s":"f"}0.e13'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
        of:grid,matching:find.byType(Scrollable)).first).position;
      expect(top,findsNothing);
      position().jumpTo(position().maxScrollExtent*.85);await tester.pumpAndSettle();
      expect(top.hitTestable(),findsOneWidget);
      final reads=calls.where((c)=>c.method=='thumb').length;
      await tester.tap(top);await tester.pumpAndSettle();
      expect(position().pixels,0);expect(top,findsNothing);expect(first.hitTestable(),findsOneWidget);
      expect(calls.where((c)=>c.method=='thumb').length-reads,lessThanOrEqualTo(16),
        reason:'Jump directly instead of loading intermediate rows.');
      expect(calls.where((c)=>['saved','remove'].contains(c.method)),isEmpty);
      expect(find.byTooltip(app.tr('Refresh photos')).hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }

  for(final code in ['en','ar']){
    testWidgets('Project search finds multilingual names and albums regardless of accent or term order ($code)',(tester)async{
      final narrow=code=='ar';
      size(tester,narrow?const Size(320,780):const Size(393,851),scale:narrow?1.8:1);
      mock(count:90,code:code,customTags:{
        'p89':{'name':'Café – Hội An','album':'Kyōto trip'},
        'p88':{'name':'Ålesund – sjø','album':'Høst'},
        'p87':{'name':'Đêm mùa hè','album':'Biển xanh'},
        'p86':{'name':'سَمَاء','album':'رحلة'},
        'p85':{'name':'桜の夜','album':'京都'},
        'p84':{'name':'दिन','album':'प्रकृति'},
        'p83':{'name':'दान','album':'प्रकृति'},
        'p82':{'name':'蓝色天空','album':'插画'},
        'p81':{'name':'Paper-cut 🌅','album':'Art'},
        'p80':{'name':'Café decomposed','album':'Notes'},
      });
      app.main();await tester.pumpAndSettle();
      final manage=find.text(app.tr('Manage'));
      if(manage.evaluate().isEmpty)await tester.scrollUntilVisible(manage,120,scrollable:find.descendant(
        of:find.byKey(const ValueKey('home-dashboard')),matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(manage);await tester.pumpAndSettle();
      await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
      final search=find.byType(TextField);
      final grid=find.byKey(const ValueKey('manage-project-grid'));
      Future<void> match(String query,String id)async{
        await tester.enterText(search,query);await tester.pumpAndSettle();
        expect(grid,findsOneWidget,reason:query);
        expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,1,reason:query);
        expect(find.byKey(ValueKey('manage-project-$id')).hitTestable(),findsOneWidget,reason:query);
      }
      await match('  kyoto   CAFE Hoi  ','p89');
      await match('host alesund sjo','p88');
      await match('bien dem mua','p87');
      await match('رحلة سماء','p86');
      await match('京都 桜','p85');
      await match('प्रकृति दिन','p84');
      await match('प्रकृति दान','p83');
      await match('插画 天空','p82');
      await match('🌅 paper cut','p81');
      await match('-','p81');
      await match('decomposed cafe','p80');
      await match('hội café kyōto','p89');
      await tester.tap(find.byTooltip(app.tr('Project options')));await tester.pumpAndSettle();
      expect(find.text('Café – Hội An'),findsOneWidget);
      expect(find.text(app.tr('Album')+': Kyōto trip'),findsOneWidget);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await tester.enterText(search,'kyoto cafe missing');await tester.pumpAndSettle();
      expect(find.text(app.tr('No matching projects')),findsOneWidget);
      expect(calls.where((c)=>['projectTags','openProject','removeProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  for(final code in ['en','ar','ja']){
    testWidgets('Long album names leave other filters reachable ($code)',(tester)async{
      final narrow=code!='en';
      final width=narrow?320.0:393.0;
      final name=code=='ar'?'رحلة طويلة إلى مدينة جميلة بين الجبال والبحر والحدائق والزهور':
        code=='ja'?'京都の旅行で撮影した美しい景色と庭園と花のイラスト作品':
        'Illustrations from the long summer journey through mountains and seaside gardens';
      const short='Art';
      size(tester,Size(width,narrow?780:851),scale:narrow?1.8:1);
      mock(count:90,code:code,customTags:{
        'a':{'name':'Sunflower study','album':name},
        'b':{'name':'Pastel kimono','album':short},
      });
      app.main();await tester.pumpAndSettle();
      final manage=find.text(app.tr('Manage'));
      await tester.ensureVisible(manage);await tester.pumpAndSettle();
      await tester.tap(manage.hitTestable());await tester.pumpAndSettle();
      final longChip=find.widgetWithText(FilterChip,name);
      final shortChip=find.widgetWithText(FilterChip,short);
      final grid=find.byKey(const ValueKey('manage-project-grid'));
      expect(longChip,findsOneWidget);
      expect(tester.getSize(longChip).width,lessThanOrEqualTo(width*.67),
        reason:'One album must not consume the entire horizontal strip.');
      await tester.ensureVisible(longChip);await tester.pumpAndSettle();
      expect(longChip.hitTestable(),findsOneWidget);
      expect(find.byTooltip(name),findsOneWidget);
      await tester.longPress(longChip);await tester.pumpAndSettle();
      expect(find.text(name),findsNWidgets(2),reason:'Long press reveals the complete album name.');
      expect(tester.widget<FilterChip>(longChip).selected,isFalse);
      await tester.pump(const Duration(seconds:2));await tester.pumpAndSettle();
      await tester.tap(longChip);await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(longChip).selected,isTrue);
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,1);
      expect(find.byKey(const ValueKey('manage-project-a')).hitTestable(),findsOneWidget);
      if(shortChip.evaluate().isEmpty)await tester.scrollUntilVisible(shortChip,100,
        scrollable:find.descendant(of:find.byType(ListView),matching:find.byType(Scrollable)).first);
      await tester.ensureVisible(shortChip);await tester.pumpAndSettle();
      await tester.tap(shortChip.hitTestable());await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(shortChip).selected,isTrue);
      expect(find.byKey(const ValueKey('manage-project-b')).hitTestable(),findsOneWidget);
      expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,1);
      expect(calls.where((c)=>['projectTags','openProject','removeProject'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  testWidgets('Manage opens a searched project before re-reading library index',(tester)async{
    size(tester,const Size(393,851));mock(count:90,lazyProjects:true);app.main();await tester.pumpAndSettle();
    int lists()=>calls.where((c)=>c.method=='projects').length;
    expect(lists(),1);
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Illustration 90');await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-p89'));
    final artwork=find.descendant(of:tile,matching:find.byType(Image));
    await tester.tap(artwork);await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
    expect(calls.where((c)=>c.method=='openProject').map((c)=>c.arguments),['p89']);
    expect(lists(),1,reason:'Do not scan 90 project records on the critical path into the editor.');
    await tester.tap(find.byTooltip('Home'));await tester.pumpAndSettle();
    expect(lists(),2,reason:'Refresh on return after the edit instead.');
    expect(find.text('90 projects'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Manage opening failure refreshes only after cancelled retry',(tester)async{
    size(tester,const Size(393,851));mock(count:20,projectReadFailure:'throw',failProjectListCall:2);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final tile=find.byKey(const ValueKey('manage-project-a'));
    await tester.tap(find.descendant(of:tile,matching:find.byType(Image)));await tester.pumpAndSettle();
    expect(find.text('Could not open project'),findsOneWidget);
    expect(calls.where((c)=>c.method=='projects').length,1,
      reason:'Opening the selected project is the first native operation.');
    await tester.tap(find.text('Cancel'));await tester.pumpAndSettle();
    expect(calls.where((c)=>c.method=='projects').length,2);
    expect(find.text('Could not load projects'),findsOneWidget);
    await tester.tap(find.text('Retry'));await tester.pumpAndSettle();
    expect(find.text('20 projects'),findsOneWidget);
    expect(tester.widget<Semantics>(find.byKey(const ValueKey('home-open-project-a'))).properties.enabled,isTrue);
    expect(calls.where((c)=>['removeProject','saveProject'].contains(c.method)),isEmpty);
    expect(tester.takeException(),isNull);
  });

  for(final code in ['en','ar','ja']){
    testWidgets('Saved library status remains readable in compact windows ($code)',(tester)async{
      var names=<String>[];
      size(tester,const Size(393,851),scale:1);
      mock(code:code,hardware:'other',savedNames:(_)=>List.of(names),failListCall:3);
      app.main();await tester.pumpAndSettle();
      final sent=find.byKey(const ValueKey('home-sent'));
      await tester.ensureVisible(sent);await tester.tap(sent);await tester.pumpAndSettle();
      final all=find.text(app.tr('View all'));
      await tester.ensureVisible(all);await tester.tap(all.hitTestable());await tester.pumpAndSettle();
      expect(find.text(app.tr('No sent photos yet')),findsOneWidget);
      // A phone in split-screen or a compact landscape window.
      tester.view.physicalSize=code=='ja'?const Size(851,275):const Size(393,265);
      tester.platformDispatcher.textScaleFactorTestValue=2.2;
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull,reason:'The empty-library explanation must not overflow.');
      final detail=find.text(app.tr('Shared images are not added to Sent. Save a prepared photo to Favourites for quick access.'));
      expect(detail,findsOneWidget);
      await tester.ensureVisible(detail);await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(app.tr('Refresh photos')));await tester.pumpAndSettle();
      expect(find.text(app.tr('Could not load photos')),findsOneWidget);
      expect(tester.takeException(),isNull,reason:'The retry action must be accessible at large text sizes.');
      final retry=find.text(app.tr('Retry'));
      await tester.ensureVisible(retry);await tester.pumpAndSettle();
      expect(retry.hitTestable(),findsOneWidget);
      names=['new.e13'];
      await tester.tap(retry);
      tester.view.physicalSize=const Size(393,851);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('saved-library-photo-new.e13')),findsOneWidget);
      expect(calls.where((c)=>c.method=='saved'||c.method=='remove'),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  for(final manage in [true,false]){
    testWidgets('Full library keeps the browsed row during rotation (Manage: $manage)',(tester)async{
      size(tester,const Size(393,851));mock(count:90,savedCount:90);app.main();await tester.pumpAndSettle();
      if(manage){
        await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('manage-projects-scope')));await tester.pumpAndSettle();
      }else{
        await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
        await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      }
      final grid=find.byKey(ValueKey(manage?'manage-project-grid':'saved-library-grid'));
      final anchor=find.byKey(ValueKey(manage?'manage-project-p40':'saved-library-photo-f40.e13'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
        of:grid,matching:find.byType(Scrollable)).first).position;
      SliverGridDelegateWithFixedCrossAxisCount geometry()=>
        tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      final initial=geometry();
      final initialStride=initial.mainAxisExtent!+initial.mainAxisSpacing;
      position().jumpTo((40~/initial.crossAxisCount+.08)*initialStride);
      await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget);
      tester.view.physicalSize=const Size(851,393);
      await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget,reason:'Rotation must not jump to an unrelated artwork.');
      final rotated=geometry();
      expect(position().pixels,closeTo((40~/rotated.crossAxisCount+.08)*(rotated.mainAxisExtent!+rotated.mainAxisSpacing),1));
      tester.view.physicalSize=const Size(393,851);
      await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget);
      expect(position().pixels,closeTo((40~/initial.crossAxisCount+.08)*initialStride,1));
      tester.platformDispatcher.textScaleFactorTestValue=1.8;
      await tester.pumpAndSettle();
      final enlarged=geometry();
      expect(anchor.hitTestable(),findsOneWidget,reason:'Changing text size should also retain the browsed item.');
      expect(position().pixels,closeTo((40~/enlarged.crossAxisCount+.08)*(enlarged.mainAxisExtent!+enlarged.mainAxisSpacing),1));
      await tester.tap(find.byTooltip('Back to top'));await tester.pumpAndSettle();
      expect(position().pixels,0);
      expect(calls.where((c)=>['openProject','saved','removeProject','remove'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  for(final stars in [true,false]){
    testWidgets('Saved collection refresh keeps the browsed photo when entries change ($stars)',(tester)async{
      var names=[for(int i=0;i<90;i++)'photo$i.e13'];
      size(tester,const Size(393,851));mock(savedNames:(_)=>List.of(names),removeSucceeds:true);
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey(stars?'home-favourites':'home-sent')));await tester.pumpAndSettle();
      await tester.tap(find.text('View all'));await tester.pumpAndSettle();
      final grid=find.byKey(const ValueKey('saved-library-grid'));
      ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(of:grid,matching:find.byType(Scrollable)).first).position;
      final geom=tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      final stride=geom.mainAxisExtent!+geom.mainAxisSpacing;
      final anchor=find.byKey(const ValueKey('saved-library-photo-photo40.e13'));
      final refresh=find.byTooltip('Refresh photos');
      position().jumpTo((40~/geom.crossAxisCount+.10)*stride);await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget);
      names=[for(int i=0;i<10;i++)'fresh$i.e13',...names];
      await tester.tap(refresh);await tester.pumpAndSettle();
      expect(anchor.hitTestable(),findsOneWidget,reason:'New entries should not push the browsed photo out of view.');
      expect(position().pixels,closeTo((50~/geom.crossAxisCount+.10)*stride,1));
      names=names.where((n)=>!n.startsWith('fresh')&&n!='photo40.e13').toList();
      await tester.tap(refresh);await tester.pumpAndSettle();
      expect(anchor,findsNothing);
      final next=find.byKey(const ValueKey('saved-library-photo-photo41.e13'));
      expect(next.hitTestable(),findsOneWidget,reason:'Use the nearest surviving artwork if the anchor was removed.');
      expect(position().pixels,closeTo((40~/geom.crossAxisCount+.10)*stride,1));
      await tester.tap(find.byTooltip('Back to top'));await tester.pumpAndSettle();
      names=['latest.e13',...names];
      await tester.tap(refresh);await tester.pumpAndSettle();
      expect(position().pixels,0,reason:'At the top, show newly inserted photos.');
      expect(find.byKey(const ValueKey('saved-library-photo-latest.e13')).hitTestable(),findsOneWidget);
      expect(calls.where((c)=>['saved','remove'].contains(c.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }

  testWidgets('Manage keeps the browsed row after deleting earlier projects',(tester)async{
    size(tester,const Size(393,851));mock(count:90,removeProjectSucceeds:true);
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('manage-projects-scope')));await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    Finder tile(String id)=>find.byKey(ValueKey('manage-project-$id'));
    Finder image(String id)=>find.descendant(of:tile(id),matching:find.byType(Image));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
      of:grid,matching:find.byType(Scrollable)).first).position;
    final geom=tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    final stride=geom.mainAxisExtent!+geom.mainAxisSpacing;
    expect(geom.crossAxisCount,4);
    await tester.longPress(image('a'));await tester.pumpAndSettle();
    for(final id in ['b','p2','p3']){
      await tester.tap(image(id));await tester.pumpAndSettle();
    }
    expect(find.text('4 selected'),findsOneWidget);
    position().jumpTo((40~/geom.crossAxisCount+.1)*stride);await tester.pumpAndSettle();
    expect(tile('p40').hitTestable(),findsOneWidget);
    await tester.tap(find.byTooltip('Delete selected'));await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));await tester.pumpAndSettle();
    expect(position().pixels,closeTo((36~/geom.crossAxisCount+.1)*stride,1));
    expect(tile('p40').hitTestable(),findsOneWidget);
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,86);
    expect(calls.where((c)=>c.method=='removeProject').map((c)=>c.arguments),['a','b','p2','p3']);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Manage keeps the active album and nearest artwork after moving a project',(tester)async{
    size(tester,const Size(393,851));mock(count:90,customTags:{
      'a':{'name':'Sunflower study','album':'Landscape'},'b':{'name':'Pastel kimono','album':'Landscape'},
      for(var i=2;i<70;i++)'p$i':{'name':'Illustration ${i+1}','album':'Landscape'},
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));await tester.pumpAndSettle();
    final album=find.widgetWithText(FilterChip,'Landscape');
    await tester.tap(album);await tester.pumpAndSettle();
    final grid=find.byKey(const ValueKey('manage-project-grid'));
    Finder tile(String id)=>find.byKey(ValueKey('manage-project-$id'));
    ScrollPosition position()=>tester.state<ScrollableState>(find.descendant(
      of:grid,matching:find.byType(Scrollable)).first).position;
    final geom=tester.widget<GridView>(grid).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    final stride=geom.mainAxisExtent!+geom.mainAxisSpacing;
    position().jumpTo((40~/geom.crossAxisCount+.1)*stride);await tester.pumpAndSettle();
    await tester.tap(find.descendant(of:tile('p40'),matching:find.byTooltip('Project options')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set album'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Other');await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(album).selected,isTrue);
    expect(tester.widget<GridView>(grid).childrenDelegate.estimatedChildCount,69);
    expect(tile('p40'),findsNothing);
    expect(tile('p41').hitTestable(),findsOneWidget);
    expect(position().pixels,closeTo((40~/geom.crossAxisCount+.1)*stride,1));
    expect(tester.takeException(),isNull);
  });
}
