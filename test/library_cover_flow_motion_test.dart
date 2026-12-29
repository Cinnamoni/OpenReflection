// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (fullscreen,reduced,power) in [
    (false,false,false),(true,false,false),(true,true,false),(false,false,true),
  ])testWidgets('Focus Carousel follows touch and arrow navigation (full=$fullscreen,reduced=$reduced,power=$power)',(tester)async{
    f.size(tester,fullscreen?const Size(320,780):const Size(390,844),scale:fullscreen?1.8:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.mock();
    int proofs=0,thumbnails=0;
    final writes=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':fullscreen?'Light':'Dark',
          if(power)'renderBudget':'Power saving'};
        case 'projects':return [for(int i=0;i<5;i++)['p$i',100-i,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<5;i++)'p$i':{'name':'Artwork $i'}},
          'photos':[for(int i=0;i<5;i++){'kind':'favorite','id':'f$i','project':'p$i','date':100-i,
            'hash':'h$i','size':100}],'trash':[]});
        case 'list':return <String>[];
        case 'thumb':thumbnails++;return f.png;
        case 'libraryProof':proofs++;return f.png;
        case 'librarySummaries':return '{}';
        default:writes.add(call.method);return null;
      }
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      await tester.tap(target);await tester.pumpAndSettle();
    }
    await tap(find.text('Manage'));
    await tap(find.byKey(const ValueKey('home-favourites')));
    await tap(find.byKey(const ValueKey('library-favourites-gallery-toggle')));
    if(fullscreen)await tap(find.byTooltip('Full screen'));
    final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
    final count=find.byKey(const ValueKey('favourites-gallery-position'));
    final controller=tester.widget<PageView>(pages).controller!;
    final next=find.byTooltip('Next photo'),previous=find.byTooltip('Previous photo');
    final motion=!reduced&&!power;
    double page()=>controller.page!;
    Matrix4 pose(int i)=>tester.widget<Transform>(find.byKey(
      ValueKey('favourites-gallery-transform-favorite/f$i'))).transform;
    double scale(int i)=>pose(i).entry(0,0);
    Finder record(int i)=>find.byKey(ValueKey('record-favorite/f$i'));
    String? position()=>tester.widget<Text>(count).data;
    void verifyPose(int i){
      final signed=(i-page()).clamp(-1.0,1.0).toDouble();
      final d=signed.abs(),depth=d*d*(3-2*d);
      expect(scale(i),closeTo(1-.08*depth,.003),
        reason:'One continuous scale based on live page, not input method or threshold');
      expect(pose(i).entry(1,1),closeTo(scale(i),.001),reason:'No stretching of the artwork');
      expect(pose(i).entry(0,2),0);expect(pose(i).entry(3,2),0);
    }
    final beforeWrites=List.of(writes),initialSize=tester.getSize(record(0));
    expect(position(),'1 of 5');expect(scale(0),1);expect(scale(1),motion ? .92 : 1);
    await tester.tap(next);await tester.pump();
    if(motion){
      final frames=<double>[page()];
      for(int i=0;i<23;i++){
        await tester.pump(const Duration(milliseconds:16));frames.add(page());
        if(page()<.95)verifyPose(0);
        verifyPose(1);
        if(page()<.95)expect(position(),'1 of 5',reason:'Focus count must not switch halfway');
      }
      print('FOCUS CAROUSEL arrow frames $frames');
      expect(frames[1],inExclusiveRange(0,.09),reason:'A button press accelerates into a glide, not an abrupt first-frame jump');
      expect(frames[5],inExclusiveRange(.25,.65));
      expect(frames.last,closeTo(1,.01));
      for(int i=1;i<frames.length;i++)expect(frames[i],greaterThanOrEqualTo(frames[i-1]));
      expect(frames[23]-frames[22],lessThan(frames[5]-frames[4]),reason:'Soft landing');
    }else{
      expect(page(),closeTo(1,.001));
    }
    await tester.pumpAndSettle();
    expect(position(),'2 of 5');expect(scale(1),closeTo(1,.001));
    expect(tester.getSize(record(1)),initialSize);
    Finder options(int i)=>find.descendant(of:record(i),matching:find.byTooltip('Project options'));
    if(fullscreen)expect(options(1).hitTestable(),findsOneWidget);
    final step=controller.position.viewportDimension*controller.viewportFraction;
    // A real held touch follows the finger, including reversal. The two
    // covers pass through the same relaxed mid-pose as an arrow transition.
    final gesture=await tester.startGesture(tester.getCenter(pages));
    await gesture.moveBy(const Offset(-24,0));await tester.pump(const Duration(milliseconds:16));
    await gesture.moveBy(Offset(-step*.48,0));await tester.pump(const Duration(milliseconds:16));
    final middle=page();
    expect(middle,inExclusiveRange(1.30,1.65));
    if(motion){
      verifyPose(1);verifyPose(2);
      expect(scale(1),greaterThan(.94),reason:'Artwork stays readable in the middle of the exchange');
      expect(scale(2),greaterThan(.93));
      Rect projected(int i){
        final box=tester.renderObject<RenderBox>(record(i));
        final corners=[Offset.zero,Offset(box.size.width,0),
          Offset(0,box.size.height),Offset(box.size.width,box.size.height)]
          .map(box.localToGlobal).toList();
        final xs=corners.map((p)=>p.dx),ys=corners.map((p)=>p.dy);
        return Rect.fromLTRB(xs.reduce(math.min),ys.reduce(math.min),
          xs.reduce(math.max),ys.reduce(math.max));
      }
      if(fullscreen){
        expect(options(1).hitTestable(),findsNothing);
        expect(options(2).hitTestable(),findsNothing);
      }
      expect(projected(2).left-projected(1).right,greaterThan(4),
        reason:'The two covers retain breathing room through their exchange');
    }
    await gesture.moveBy(Offset(step*.12,0));await tester.pump(const Duration(milliseconds:16));
    expect(page(),lessThan(middle));
    if(motion){verifyPose(1);verifyPose(2);}
    await gesture.moveBy(Offset(-step*.40,0));await tester.pump(const Duration(milliseconds:100));
    await gesture.up();await tester.pumpAndSettle();
    expect(position(),'3 of 5');expect(page(),closeTo(2,.001));expect(scale(2),closeTo(1,.001));
    if(fullscreen)expect(options(2).hitTestable(),findsOneWidget);
    // Accept two quick taps before the first page has crossed halfway.
    await tester.tap(next);await tester.pump();
    await tester.pump(const Duration(milliseconds:32));
    final live=page();
    if(motion)expect(live,inExclusiveRange(2,2.5));
    await tester.tap(next);await tester.pump();
    if(motion)expect(page(),closeTo(live,.002),reason:'A new arrow starts from the current visual offset');
    await tester.pumpAndSettle();
    expect(position(),'5 of 5');expect(page(),closeTo(4,.001));
    expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Next photo')).onPressed,isNull);
    // An opposite arrow reverses the active destination rather than
    // following an obsolete callback after the previous glide.
    await tester.tap(previous);await tester.pump();
    if(motion){
      await tester.pump(const Duration(milliseconds:48));
      final before=page();
      await tester.tap(next);await tester.pump();
      expect(page(),closeTo(before,.002));
      await tester.pumpAndSettle();
      expect(position(),'5 of 5');
      // A touch takes over an in-flight arrow animation and chooses a
      // different final page. No old arrow destination may move it later.
      await tester.tap(previous);await tester.pump();
      await tester.pump(const Duration(milliseconds:60));
      final take=await tester.startGesture(tester.getCenter(pages));
      await take.moveBy(const Offset(-24,0));await tester.pump(const Duration(milliseconds:16));
      await take.moveBy(Offset(-step*.85,0));await tester.pump(const Duration(milliseconds:100));
      await take.up();await tester.pumpAndSettle();
      final selected=page().round();
      expect(selected,4,reason:'Finger takes control and returns to the last cover');
      await tester.pump(const Duration(milliseconds:500));
      expect(page(),closeTo(selected.toDouble(),.001));
    }else await tester.pumpAndSettle();
    expect(proofs,0,reason:'Browsing never asks for a full proof');
    expect(thumbnails,lessThanOrEqualTo(5),reason:'Motion reuses cached thumbnails');
    expect(writes,beforeWrites,reason:'Browsing does not change saved photos or recipes');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
