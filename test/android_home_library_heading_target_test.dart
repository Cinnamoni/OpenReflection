// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (viewport,scale,code) in [
    (const Size(393,851),1.0,'en'),
    (const Size(320,780),2.0,'ar'),
  ])for(final (shelf,record) in [
    ('favourites','record-favorite/a.e13'),
    ('sent','record-sent/c.e13'),
  ])testWidgets('Saved Android Home Library heading is fully tappable ($shelf/$viewport/$code)',(tester)async{
    f.size(tester,viewport,scale:scale);
    f.mock(code:code,animationMode:'Off',libraryIndex:jsonEncode({
      'tags':{},'trash':[],
      'photos':[
        {'kind':'favorite','id':'a.e13','date':1700000000000,'hash':'fav-a','size':100},
        {'kind':'favorite','id':'b.e13','date':1699990000000,'hash':'fav-b','size':100},
        {'kind':'sent','id':'c.e13','date':1700000000000,'hash':'sent-c','size':100},
        {'kind':'sent','id':'d.e13','date':1699990000000,'hash':'sent-d','size':100},
      ],
    }));
    app.main();await tester.pumpAndSettle();
    final dashboard=find.byKey(const ValueKey('home-dashboard'));
    final tab=find.byKey(ValueKey('home-$shelf'));
    final heading=find.byKey(const ValueKey('home-library-heading-action'));
    final gallery=find.byKey(const ValueKey('home-saved-gallery'));
    final vertical=find.descendant(of:dashboard,matching:find.byType(Scrollable)).first;
    Future<void> reveal(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,130,scrollable:vertical);
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
    }
    final secondary=find.byKey(const ValueKey('home-create-collage'));
    await reveal(secondary);
    final shape=tester.widget<Material>(secondary).shape! as RoundedRectangleBorder;
    expect(shape.side.color,Colors.transparent);
    expect(tester.getSize(secondary).height,greaterThanOrEqualTo(72));
    await reveal(tab);
    await tester.tap(tab);await tester.pumpAndSettle();
    expect(tester.widget<Semantics>(tab).properties.selected,isTrue);
    await reveal(heading);
    final bounds=tester.getRect(heading);
    expect(bounds.height,greaterThanOrEqualTo(48));
    expect(bounds.width,greaterThanOrEqualTo(48));
    expect(Directionality.of(tester.element(heading)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
    // The independent heading does not alter complete artwork sizing.
    if(gallery.evaluate().isEmpty){await reveal(gallery);await reveal(heading);}
    final art=tester.getRect(gallery);
    final artworkWidth=tester.getRect(dashboard).width;
    expect(artworkWidth,closeTo(viewport.width-32,1));
    expect(art.width,closeTo(artworkWidth,1));
    expect(art.height,closeTo((artworkWidth-8)/2*4/3,1));
    if(scale==1)expect(art.bottom,lessThanOrEqualTo(viewport.height));
    expect(art.top,greaterThanOrEqualTo(tester.getRect(heading).bottom));
    f.calls.clear();
    final live=tester.getRect(heading);
    await tester.tapAt(Offset(live.center.dx,live.bottom-3));await tester.pumpAndSettle();
    expect(f.calls.where((c)=>c.method=='libraryIndex'),isNotEmpty);
    expect(find.byKey(ValueKey(record)),findsOneWidget);
    expect(dashboard,findsNothing);
    // Use Android's system back rather than the English tooltip finder.
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await reveal(tab);
    expect(tester.widget<Semantics>(tab).properties.selected,isTrue);
    expect(f.calls.where((c)=>const ['openProject','pick','draft','render','saveProject','projectTags','remove','removeProject','libraryTrash','libraryPurge'].contains(c.method)),isEmpty);
    expect(tester.takeException(),isNull);
  });
}
