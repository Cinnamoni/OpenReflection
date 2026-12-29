// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  final launch=find.byKey(const ValueKey('windows-library-slideshow'));
  final route=find.byKey(const ValueKey('windows-slideshow'));
  final proof=find.byKey(const ValueKey('windows-slideshow-image'));
  final position=find.byKey(const ValueKey('windows-slideshow-position'));
  final play=find.byKey(const ValueKey('windows-slideshow-play'));
  final close=find.byKey(const ValueKey('windows-slideshow-close'));
  final next=find.byKey(const ValueKey('windows-slideshow-next'));
  final previous=find.byKey(const ValueKey('windows-slideshow-previous'));
  final duration=find.byKey(const ValueKey('windows-slideshow-duration'));
  String? count(WidgetTester tester)=>tester.widget<Text>(position).data;
  IconButton control(WidgetTester tester,Finder finder)=>tester.widget<IconButton>(finder);
  Future<void> ready(WidgetTester tester)async{
    // The direct codec completes on the engine IO thread, not FakeAsync.
    for(var i=0;i<40&&proof.evaluate().isEmpty;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:20)));
      await tester.pump();
    }
    expect(proof,findsOneWidget);
  }
  Future<void> openSent(WidgetTester tester,{required bool wideDesktop})async{
    app.main();await tester.pumpAndSettle();
    await tester.tap(wideDesktop?find.byKey(const ValueKey('windows-home-library')):
      find.byTooltip(defaultTargetPlatform==TargetPlatform.windows?'Manage library (Ctrl+L)':'Manage library'));
    await tester.pumpAndSettle();
    final sent=find.byKey(const ValueKey('home-sent'));
    await tester.ensureVisible(sent);await tester.pumpAndSettle();
    await tester.tap(sent);await tester.pumpAndSettle();
  }
  void mock(int total,List<String> calls,List<String> requests,List<bool> modes,
      {Future<Uint8List?> Function(String id)? load,bool native=true}){
    final tags={for(var i=1;i<=total;i++)'p$i':{'name':'Photo $i'}};
    f.messenger.setMockMethodCallHandler(WindowsFileActions.picker,(call)async{
      if(call.method=='setFullscreen'){
        final desired=call.arguments as bool;
        modes.add(desired);return native?desired:false;
      }
      return null;
    });
    addTearDown(()=>f.messenger.setMockMethodCallHandler(WindowsFileActions.picker,null));
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
          'Filter':['Natural'],'languageCode':'en','projectTags':jsonEncode(tags)};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Full'};
        case 'projects':return [for(var i=1;i<=total;i++)['p$i',1700000000000+i,f.png,100,1]];
        case 'list':return [];
        case 'libraryIndex':return jsonEncode({'tags':tags,'trash':[],'photos':[
          for(var i=1;i<=total;i++){'kind':'sent','id':'s$i','project':'p$i',
            'date':1700000000010+i,'hash':'sent-$i','size':100},
        ]});
        case 'thumb':return f.png;
        case 'libraryProof':
          final id=(call.arguments as Map)['id'] as String;
          requests.add(id);return load==null?f.png:await load(id);
        case 'libraryBrowse':return true;
      }
      return null;
    });
  }

  testWidgets('Windows slideshow reads only the latest requested proof, dwells after decode and restores window',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,const Size(1280,800));
    final calls=<String>[],requests=<String>[],modes=<bool>[];
    final first=Completer<Uint8List?>();
    Completer<Uint8List?>? delayed;
    bool failNext=false;
    mock(3,calls,requests,modes,load:(id)async{
      if(requests.length==1)return first.future;
      if(id=='s2'&&delayed!=null)return delayed!.future;
      if(failNext){failNext=false;return Uint8List.fromList([1,2,3]);}
      return f.png;
    });
    await openSent(tester,wideDesktop:true);
    await tester.tap(launch);await tester.pump();await tester.pump();
    expect(route,findsOneWidget);
    expect(count(tester),'1 of 3');
    expect(requests,['s3']);
    expect(modes,[true]);
    // Loading time never consumes the display interval.
    await tester.pump(const Duration(seconds:12));
    expect(count(tester),'1 of 3');
    first.complete(f.png);await ready(tester);
    expect(control(tester,play).tooltip,'Pause slideshow');
    await tester.pump(const Duration(seconds:4));
    expect(count(tester),'1 of 3');
    await tester.pump(const Duration(seconds:1));await ready(tester);
    expect(count(tester),'2 of 3');
    expect(requests,['s3','s2']);
    // An accessibility change pauses active playback immediately, even
    // when the normal animation preference is Full. Explicit play still works.
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();expect(control(tester,play).tooltip,'Play slideshow');
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:false);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);await tester.pump();
    expect(control(tester,play).tooltip,'Pause slideshow');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);await tester.pump();
    expect(control(tester,play).tooltip,'Play slideshow');
    await tester.pump(const Duration(seconds:12));
    expect(count(tester),'2 of 3');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);await tester.pump();await ready(tester);
    expect(count(tester),'3 of 3');
    await tester.sendKeyEvent(LogicalKeyboardKey.home);await tester.pump();await ready(tester);
    expect(count(tester),'1 of 3');
    expect(tester.widget<Text>(find.byKey(const ValueKey('windows-slideshow-title'))).data,'Photo 3');
    // Scrub while a native request is pending: only the final destination is
    // requested once it finishes, never a queue of all intermediate photos.
    delayed=Completer<Uint8List?>();
    final start=requests.length;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);await tester.pump();
    expect(requests.skip(start),['s2']);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.home);await tester.pump();
    expect(requests.skip(start),['s2']);
    delayed!.complete(f.png);delayed=null;await ready(tester);
    expect(requests.skip(start),['s2','s3']);
    expect(count(tester),'1 of 3');
    // Invalid proof bytes are retryable; no stale image can auto-advance.
    failNext=true;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);await tester.pump();
    final retry=find.byKey(const ValueKey('windows-slideshow-retry'));
    for(var i=0;i<40&&retry.evaluate().isEmpty;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:20)));
      await tester.pump();
    }
    expect(retry,findsOneWidget);expect(proof,findsNothing);
    expect(control(tester,play).onPressed,isNull);
    await tester.pump(const Duration(seconds:12));expect(count(tester),'2 of 3');
    await tester.tap(retry);await tester.pump();await ready(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);await tester.pump();await ready(tester);
    expect(count(tester),'1 of 3');
    await tester.tap(duration);await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<int>,'3 s'));await tester.pumpAndSettle();
    await tester.tap(play);await tester.pump();
    await tester.pump(const Duration(seconds:2));expect(count(tester),'1 of 3');
    await tester.pump(const Duration(seconds:1));await ready(tester);
    expect(count(tester),'2 of 3');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    expect(route,findsNothing);
    expect(launch,findsOneWidget);
    expect(modes,[true,false]);
    expect(calls.where((c)=>['render','draft','saveProject','libraryEdit','libraryPin','libraryAlbum','libraryTrash','libraryBrowse'].contains(c)),isEmpty);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });

  for(final (desktop,wide,total,reduced,native) in [
    (true,true,3,true,false),
    (true,true,1,false,true),
    (true,true,0,false,true),
    (true,false,3,false,true),
    (false,false,3,false,true),
  ])testWidgets('Slideshow reduced-motion, native fallback and availability ($desktop,$wide,$total,$reduced)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    f.size(tester,wide?const Size(1280,800):const Size(390,844));
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final calls=<String>[],requests=<String>[],modes=<bool>[];
    mock(total,calls,requests,modes,native:native);
    await openSent(tester,wideDesktop:desktop&&wide);
    if(!desktop||!wide){expect(launch,findsNothing);}
    else if(total==0){expect(control(tester,launch).onPressed,isNull);}
    else{
      await tester.tap(launch);await tester.pump();await ready(tester);
      expect(route,findsOneWidget);
      expect(count(tester),'1 of $total');
      expect(control(tester,play).tooltip,'Play slideshow');
      if(total==1){
        expect(control(tester,play).onPressed,isNull);
        expect(control(tester,previous).onPressed,isNull);
        expect(control(tester,next).onPressed,isNull);
        expect(tester.widget<PopupMenuButton<int>>(duration).enabled,false);
      }
      await tester.pump(const Duration(seconds:20));
      expect(count(tester),'1 of $total');
      expect(requests.length,1);
      if(total>1){
        await tester.tap(play);await tester.pump();
        await tester.pump(const Duration(seconds:5));await ready(tester);
        expect(count(tester),'2 of $total');
      }
      await tester.tap(close);await tester.pumpAndSettle();
      expect(route,findsNothing);
      expect(modes,[true,false]);
    }
    if(!desktop||!wide||total==0){expect(requests,isEmpty);expect(modes,isEmpty);}
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
