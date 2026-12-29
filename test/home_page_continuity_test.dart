// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (theme,pro) in [('Dark',false),('Light',false),('Dark',true),('Light',true)])testWidgets('Home and decoded editor proof are continuously painted ($theme,pro=$pro)',(tester)async{
    f.size(tester,const Size(390,844));
    final draft=Completer<Map?>(),render=Completer<Map?>();
    final red=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');
    f.mock(mode:theme,proEdit:pro,animationMode:'Full',workingSource:[-1,800,1000,1],draftReply:draft,renderReply:render);
    app.main();await tester.pumpAndSettle();
    final selected=find.byKey(const ValueKey('home-open-project-a'));
    final tileImage=find.descendant(of:selected,matching:find.byType(Image));
    await tester.runAsync(()=>precacheImage(tester.widget<Image>(tileImage).image,tester.element(tileImage)));
    await tester.pumpAndSettle();
    final homePoint=tester.getRect(selected).center;
    final normalAccent=Theme.of(tester.element(selected)).colorScheme.primary;
    final entrance=find.byKey(const ValueKey('home-page-opening-translation'));
    final proof=find.byKey(const ValueKey('editor-byte-proof'));
    Future<Uint8List> pixels(Rect rect)async=>(await tester.runAsync(()async{
      final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image=await layer.toImage(rect);
      try{return (await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();}
      finally{image.dispose();}
    }))!;
    Future<Uint8List> pixel(Offset point)=>pixels(point&const Size(1,1));
    const chrome=Rect.fromLTWH(0,0,390,380);
    Future<void> capture(String stage)async{
      final dir=Platform.environment['OPENREFLECTION_HANDOFF_CAPTURE'];
      if(dir==null)return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&const Size(390,844));
        try{await File('$dir/$theme-${pro?'pro-':''}$stage.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    final homePixel=await pixel(homePoint),homeChrome=await pixels(chrome);
    await capture('home');
    await tester.tap(selected);
    for(int i=0;i<8;i++)await tester.pump();
    await tester.pump(const Duration(milliseconds:250));
    expect(entrance,findsNothing);
    expect(Theme.of(tester.element(selected)).colorScheme.primary,normalAccent);
    expect(await pixels(chrome),homeChrome,reason:'Home controls remain visually steady while input is locked');
    expect(selected.hitTestable(),findsNothing);
    expect(await pixel(homePoint),homePixel,reason:'Preparing the editor does not erase the visible Home artwork');
    await capture('preparing');
    draft.complete({'bytes':red});await tester.pump();
    for(int i=0;i<12&&entrance.evaluate().isEmpty;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:40)));
      await tester.pump();
    }
    expect(entrance,findsOneWidget);expect(proof,findsOneWidget);
    expect(Theme.of(tester.element(selected)).colorScheme.primary,normalAccent);
    if(pro)expect(Theme.of(tester.element(proof)).colorScheme.primary,isNot(normalAccent));
    expect(await pixel(homePoint),homePixel,reason:'The old surface paints the first transition frame');
    await tester.pump(const Duration(milliseconds:40));
    expect(await pixel(homePoint),homePixel,reason:'Home artwork remains visible outside the incoming page');
    await tester.pump(const Duration(milliseconds:40));
    final centre=tester.getRect(proof).center;
    expect(centre.dx,lessThan(390));
    expect(await pixel(centre),[255,0,0,255],reason:'The actual decoded proof, not a blank plate, paints during navigation');
    await capture('mid-slide');
    render.complete({'bytes':red,'thumb':red});await tester.pumpAndSettle();
    expect(await pixel(tester.getRect(proof).center),[255,0,0,255]);
    expect(find.byKey(const ValueKey('studio-home-surface')),findsNothing);
    await capture('editor');
    expect(tester.takeException(),isNull);
  });
}
