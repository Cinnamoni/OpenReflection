// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (mode,reduced,fullscreen,rtl,large) in [
    ('Full',false,false,false,false),('Full',false,true,false,false),
    ('Full',false,false,true,true),('Minimal',false,false,false,false),
    ('Adaptive',false,false,false,false),('Off',false,false,false,false),
    ('Full',true,false,false,false),
  ])testWidgets('Windows Focus Carousel follows primary mouse drag and arrows ($mode,$reduced,$fullscreen,$rtl,$large)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    final language=rtl?'ar':'en';
    f.size(tester,large?const Size(760,660):const Size(980,680),scale:large?2:1);
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.mock(code:language);
    final livePolicy=mode=='Full'&&!reduced&&!fullscreen&&!rtl&&!large;
    bool systemAnimations=true;
    if(livePolicy){
      f.messenger.setMockMethodCallHandler(WindowsFileActions.picker,
        (call)async=>call.method=='systemAnimationsEnabled'?systemAnimations:null);
      addTearDown(()=>f.messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    }
    Future<void> changeSystemMotion(bool enabled)async{
      systemAnimations=enabled;
      await f.messenger.handlePlatformMessage(WindowsFileActions.picker.name,
        const StandardMethodCodec().encodeMethodCall(const MethodCall('systemAnimationsChanged')),(_){});
      await tester.pump();
      await tester.pump();
    }
    // Distinct offline artwork allows a fixed-input frame capture to show
    // both the departing and arriving cover, not just the page number.
    final art=(await tester.runAsync(()async{
      final bytes=<Uint8List>[];
      for(int i=0;i<5;i++){
        final recorder=ui.PictureRecorder(),canvas=Canvas(recorder);
        canvas.drawRect(const Rect.fromLTWH(0,0,90,120),Paint()..color=[const Color(0xff567ca8),const Color(0xff9a6d8c),const Color(0xff9cbdc1),const Color(0xffc7a985),const Color(0xff64785f)][i]);
        canvas.drawCircle(Offset(65-i*5,27+i*4),15,Paint()..color=const Color(0xfff4d69f));
        canvas.drawPath(Path()..moveTo(0,120)..lineTo(31,44)..lineTo(64,93)..lineTo(90,67)..lineTo(90,120)..close(),Paint()..color=const Color(0xff385c64));
        final picture=recorder.endRecording(),image=await picture.toImage(90,120);
        bytes.add((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());
        image.dispose();picture.dispose();
      }
      return bytes;
    }))!;
    int proofs=0,thumbnails=0;
    final writes=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':language};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark',
          'animationMode':mode,if(mode=='Adaptive')'motionConstrained':true};
        case 'projects':return [for(int i=0;i<5;i++)['p$i',100-i,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{for(int i=0;i<5;i++)'p$i':{'name':'Artwork $i'}},
          'photos':[for(int i=0;i<5;i++){'kind':'favorite','id':'f$i','project':'p$i','date':100-i,
            'hash':'h$i','size':100}],'trash':[]});
        case 'list':return <String>[];
        case 'thumb':thumbnails++;return art[int.parse((call.arguments['name'] as String).substring(1))];
        case 'libraryProof':proofs++;return f.png;
        case 'librarySummaries':return '{}';
        default:writes.add(call.method);return null;
      }
    });
    app.main();await tester.pumpAndSettle();
    Future<void> click(Finder target)async{
      await tester.ensureVisible(target);await tester.pumpAndSettle();
      expect(target.hitTestable(),findsOneWidget);
      await tester.tap(target,kind:ui.PointerDeviceKind.mouse);await tester.pumpAndSettle();
    }
    await click(find.text(app.tr('Manage')));
    await click(find.byKey(const ValueKey('home-favourites')));
    final grid=find.byType(GridView);
    expect(ScrollConfiguration.of(tester.element(grid)).dragDevices.contains(ui.PointerDeviceKind.mouse),isFalse,
      reason:'Do not alter app-wide or Library grid scroll behavior');
    await click(find.byKey(const ValueKey('library-favourites-gallery-toggle')));
    if(fullscreen)await click(find.byTooltip(app.tr('Full screen')));
    final pages=find.byKey(const ValueKey('favourites-gallery-pages'));
    final count=find.byKey(const ValueKey('favourites-gallery-position'));
    final controller=tester.widget<PageView>(pages).controller!;
    final step=controller.position.viewportDimension*controller.viewportFraction;
    final sign=rtl?1.0:-1.0;
    double page()=>controller.page!;
    void focus(int i)=>expect(tester.widget<Text>(count).data,app.trFormat('{current} of {total}',{'current':i+1,'total':5}));
    final next=find.byTooltip(app.tr('Next photo')),previous=find.byTooltip(app.tr('Previous photo'));
    final beforeWrites=List.of(writes);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_MOUSE_CAPTURE'];
      if(dir==null||mode!='Full'||fullscreen||reduced)return;
      await tester.runAsync(()async{
        final imgs=find.descendant(of:pages,matching:find.byType(Image)).evaluate().toList();
        await Future.wait([for(final e in imgs)precacheImage((e.widget as Image).image,e)]);
      });
      await tester.pump();
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${large?'light':'dark'}-$phase.png').writeAsBytes(
          (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    focus(0);await capture('start');
    // A genuine held primary mouse gesture acts like touch on this image
    // surface, not a click on a photo or an invisible scroll-to-page jump.
    final mouse=await tester.startGesture(tester.getCenter(pages),kind:ui.PointerDeviceKind.mouse);
    await mouse.moveBy(Offset(sign*26,0));await tester.pump(const Duration(milliseconds:16));
    await mouse.moveBy(Offset(sign*step*.45,0));await tester.pump(const Duration(milliseconds:16));
    final middle=page();
    print('MOUSE CAROUSEL $mode rtl=$rtl full=$fullscreen middle=$middle');
    expect(middle,inExclusiveRange(.26,.65),reason:'The artwork must follow the held mouse drag');
    focus(0);expect(proofs,0);expect(find.byType(BottomSheet),findsNothing);
    if(mode!='Off'&&!reduced){
      for(int i=0;i<=1;i++){
        final d=(middle-i).abs(),depth=d*d*(3-2*d);
        final pose=tester.widget<Transform>(find.byKey(ValueKey('favourites-gallery-transform-favorite/f$i'))).transform;
        expect(pose.entry(0,0),closeTo(1-.08*depth,.003));
      }
    }
    await capture('held');
    await mouse.moveBy(Offset(-sign*step*.10,0));await tester.pump(const Duration(milliseconds:16));
    expect(page(),lessThan(middle));
    await mouse.moveBy(Offset(sign*step*.38,0));await tester.pump(const Duration(milliseconds:100));
    await mouse.up();await tester.pumpAndSettle();focus(1);expect(page(),closeTo(1,.002));
    expect(proofs,0);expect(find.byType(BottomSheet),findsNothing);await capture('settled');
    // Secondary mouse movement is not navigation or an accidental click.
    final secondary=await tester.startGesture(tester.getCenter(pages),kind:ui.PointerDeviceKind.mouse,buttons:kSecondaryMouseButton);
    await secondary.moveBy(Offset(sign*step*.8,0));await tester.pump(const Duration(milliseconds:100));
    await secondary.up();await tester.pumpAndSettle();focus(1);
    expect(page(),closeTo(1,.002));expect(proofs,0);
    final arrowStart=page();
    await tester.tap(next,kind:ui.PointerDeviceKind.mouse);await tester.pump();
    if(mode!='Off'&&!reduced){
      await tester.pump(const Duration(milliseconds:50));
      expect(page(),inExclusiveRange(arrowStart,arrowStart+1));
    }
    await tester.pumpAndSettle();focus(2);
    await click(previous);focus(1);expect(page(),closeTo(1,.002));
    if(mode!='Off'&&!reduced){
      // Mouse input can interrupt an already-moving arrow without a
      // stale destination snapping the artwork forward again.
      await tester.tap(next,kind:ui.PointerDeviceKind.mouse);await tester.pump();
      await tester.pump(const Duration(milliseconds:50));
      final takeover=await tester.startGesture(tester.getCenter(pages),kind:ui.PointerDeviceKind.mouse);
      await takeover.moveBy(Offset(-sign*26,0));await tester.pump(const Duration(milliseconds:16));
      await takeover.moveBy(Offset(-sign*step*.35,0));await tester.pump(const Duration(milliseconds:100));
      await takeover.up();await tester.pumpAndSettle();focus(1);
      await tester.pump(const Duration(milliseconds:500));expect(page(),closeTo(1,.002));
    }
    if(livePolicy){
      // The native Windows policy can change while the carousel is moving.
      // The existing arrow destination settles immediately, without changing
      // the PageController, reloading a proof or mutating the Library.
      await tester.tap(next,kind:ui.PointerDeviceKind.mouse);await tester.pump();
      await tester.pump(const Duration(milliseconds:80));
      expect(page(),inExclusiveRange(1,2));focus(1);
      await changeSystemMotion(false);
      expect(page(),closeTo(2,.002));focus(2);
      expect(tester.widget<PageView>(pages).controller,same(controller));
      await tester.pump(const Duration(milliseconds:500));
      expect(page(),closeTo(2,.002));
      // Recover live; the next arrow glides from the settled selection.
      await changeSystemMotion(true);
      await tester.tap(previous,kind:ui.PointerDeviceKind.mouse);await tester.pump();
      await tester.pump(const Duration(milliseconds:80));
      expect(page(),inExclusiveRange(1,2));focus(2);
      await tester.pumpAndSettle();focus(1);expect(page(),closeTo(1,.002));
      expect(tester.widget<PageView>(pages).controller,same(controller));
    }
    expect(proofs,0);expect(thumbnails,lessThanOrEqualTo(5));expect(writes,beforeWrites);
    // Do not call ensureVisible inside PageView: it can move its offset.
    // A stationary primary click should still perform the centred action.
    final record=find.byKey(const ValueKey('record-favorite/f1')).hitTestable();
    expect(record,findsOneWidget);
    await tester.tap(record,kind:ui.PointerDeviceKind.mouse);await tester.pumpAndSettle();
    if(fullscreen){
      expect(find.byTooltip(app.tr('Reset zoom')),findsOneWidget);
      expect(proofs,1,reason:'Fullscreen artwork opens a single larger proof');
    }else{
      expect(find.text(app.tr('Preview')),findsOneWidget);
      expect(proofs,0,reason:'The ordinary click opens the context actions');
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
