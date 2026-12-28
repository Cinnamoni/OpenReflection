// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final mode in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)])testWidgets('Unified Library preview resets an inspected image without requesting pixels again (large=${mode.$1},power=${mode.$2},wide=${mode.$3})',(tester)async{
    final (large,power,wide)=mode;
    f.size(tester,large?const Size(320,640):const Size(390,844));
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:large);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final png=base64Decode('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6kkm98qaszguwzR3/rLeyFMxjtL2/HR08ZFne/xs66klw+4993E0w4qTyPAxxjhaiZ3m1gjN+1rs5EykrcBpbvo4at7ZmEhzgVv64CY07PvGv32aSFch9+HNCA17o5FjM5QBxnf49sdRw95u2F4Zyhjj9/n1TWjS+/R++zSXwUbeh99/WW/MOZlLiJH/Mv77y0uOeb1ZddpAcwk0bPPf/ftf/xnzSito+96pwAwG3IcibKzJzOSXSu8Oc/1fmTgpMJ/eExFhYwcHpsCcus5FhO3tHpgCM+s3Hd8T9vLUNxLyq6LH94duwl62d6XAQnoMS4TBFFhO85H5ONrXnU8v8iut4edSN2Fft0pTYHUNJyjC7q6npcA5tJqjCEdT4EyaTNP3hIP89vmz/GZ18PtDEUIDRzr0cRQaOPIxR4TQxu4ORQjN7OtQhNDSjg5FCI0926EIob2nOhQhdLG9QxFCLxs7FCF0tKVDEUJfDzsUIXR3v0MRwgh3OhQhDHKrQxHCOG92KEIY6rpDEcJorzoUIQR42aEIIcalQxFCmHOH/hszEMxNCMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMFECMH+C5fmFfRiV6cOAAAAAElFTkSuQmCC');
    int proofs=0,reviews=0,edits=0,pins=0;
    final writes=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large||wide?'Light':'Dark',if(power)'renderBudget':'Power saving'};
        case 'projects':return [['a',1700000000000,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{'a':{'name':'Sunflower study'}},'photos':[],'trash':[]});
        case 'list':return [];
        case 'libraryEdit':edits++;return jsonEncode(app.editorDefaults(1));
        case 'libraryProof':proofs++;return png;
        case 'libraryReview':reviews++;return png;
        case 'libraryPin':pins++;return true;
        default:writes.add(call.method);return null;
      }
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,160,scrollable:find.byType(Scrollable).last);
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.text('Manage'));
    await tap(find.byKey(const ValueKey('record-project/a')));
    await tap(find.text('Preview'));
    if(wide){tester.view.physicalSize=const Size(640,360);await tester.pumpAndSettle();}
    final viewer=find.byType(InteractiveViewer);
    final art=find.descendant(of:viewer,matching:find.byType(Image));
    final edit=find.ancestor(of:find.text('Edit'),matching:find.byWidgetPredicate((w)=>w is OutlinedButton)).first,
      send=find.ancestor(of:find.text('Send'),matching:find.byWidgetPredicate((w)=>w is FilledButton)).first;
    expect(proofs,1);expect(edits,1);expect(reviews,0);expect(pins,0);
    await tester.runAsync(()=>precacheImage(tester.widget<Image>(art).image,tester.element(art)));
    await tester.pumpAndSettle();
    final fitted=tester.getRect(art),viewport=tester.getRect(viewer);
    final imageState=tester.state(art);
    final editBounds=tester.getRect(edit),sendBounds=tester.getRect(send);
    Future<int> imagePixels()async=>(await tester.runAsync(()async{
      final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image=await layer.toImage(fitted);
      try{
        final data=(await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
        int hash=17;for(final byte in data)hash=(31*hash+byte)&0x7fffffff;
        return hash;
      }finally{image.dispose();}
    }))!;
    final fittedPixels=await imagePixels();
    Future<void> inspect()async{
      final c=viewport.center;
      final first=await tester.startGesture(c-const Offset(20,0),pointer:1);
      final second=await tester.startGesture(c+const Offset(20,0),pointer:2);
      await first.moveTo(c-const Offset(70,0));await second.moveTo(c+const Offset(70,0));
      await tester.pump();await first.up();await second.up();await tester.pumpAndSettle();
      expect(tester.getRect(art).width,greaterThan(fitted.width*1.4));
      final beforePan=tester.getRect(art);
      await tester.dragFrom(c,const Offset(35,25));await tester.pumpAndSettle();
      expect(tester.getRect(art).topLeft,isNot(beforePan.topLeft));
    }
    await inspect();
    print('LIBRARY fit large=$large fitted=$fitted inspected=${tester.getRect(art)}');
    final reset=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Reset zoom');
    expect(reset.hitTestable(),findsOneWidget,reason:'The preview needs a predictable return-to-fit action after pinch and pan');
    expect(tester.getSize(reset).shortestSide,greaterThanOrEqualTo(48));
    for(int i=0;i<2;i++){
      final beforeReset=tester.getRect(art).width;
      await tester.tap(reset);await tester.pump();
      expect(tester.state(art),same(imageState));
      if(!large&&!power){
        await tester.pump();await tester.pump(const Duration(milliseconds:50));
        final mid=tester.getRect(art).width;
        expect(tester.getRect(viewer),viewport);
        expect(tester.getRect(edit),editBounds);expect(tester.getRect(send),sendBounds);
        print('LIBRARY RESET from=$beforeReset at50ms=$mid fitted=${fitted.width}');
        expect(mid,inExclusiveRange(fitted.width,beforeReset),reason:'Normal motion eases inspection back to fit');
        final finger=await tester.startGesture(viewport.center);
        await finger.moveBy(const Offset(16,0));await tester.pump();
        final takeover=tester.getRect(art);
        await tester.pump(const Duration(milliseconds:250));
        expect(tester.getRect(art),takeover,reason:'A new touch cancels the reset motion');
        await finger.up();await tester.pumpAndSettle();
        await tester.tap(reset);await tester.pumpAndSettle();
      }
      expect(tester.getRect(art),fitted);
      expect(await imagePixels(),fittedPixels,reason:'Reset must paint the same proof without a blank frame');
      expect(tester.getRect(viewer),viewport);
      expect(tester.getRect(edit),editBounds);expect(tester.getRect(send),sendBounds);
      expect(tester.widget<OutlinedButton>(edit).onPressed,isNotNull);
      expect(tester.widget<FilledButton>(send).onPressed,isNotNull);
      expect(proofs,1);expect(edits,1);expect(reviews,0);expect(pins,0);
      await tester.pump(const Duration(milliseconds:250));
      expect(tester.getRect(art),fitted);
      expect(await imagePixels(),fittedPixels);
      if(i==0){
        await inspect();
        // Reset immediately after a fast pan, while viewer inertia can
        // still be active. The fit must not drift in subsequent frames.
        await tester.flingFrom(viewport.center,const Offset(-90,-70),1200);
        await tester.pump(const Duration(milliseconds:16));
      }
    }
    if(wide){tester.view.physicalSize=const Size(390,844);await tester.pumpAndSettle();}
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('record-project/a')),findsOneWidget);
    expect(proofs,1);expect(reviews,0);expect(pins,0);
    expect(writes.where((m)=>['removeProject','libraryTrash','libraryPurge','saveProject','projectTags'].contains(m)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
