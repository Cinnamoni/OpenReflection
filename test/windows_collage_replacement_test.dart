// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Windows replaces only one collage source and renders the entire edited layout',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(980,680);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),nativeIds=<int>{};
    final picks=<bool>[],keeps=<List<int>>[],crops=<Map>[];
    int designs=0,renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'photos':
          final multiple=call.arguments as bool;
          picks.add(multiple);
          if(picks.length==2)return null; // cancelled replacement
          final ids=picks.length==1?[1,2,3]:[4];
          nativeIds.addAll(ids);
          return [for(final id in ids){'id':id,'w':1200,'h':1600,'png':png}];
        case 'collageKeep':
          final ids=List<int>.from(call.arguments as List);keeps.add(ids);
          nativeIds.retainAll(ids.toSet());return true;
        case 'collageCrop':
          final args=Map.of(call.arguments as Map);
          expect(nativeIds,contains(args['id']),reason:'The existing and replacement source IDs remain available');
          crops.add(args);return png;
        case 'design':
          final bytes=call.arguments as Uint8List;
          expect(bytes,isNotEmpty);designs++;return true;
        case 'source':return [77,1200,1600,1];
        case 'draft':return {'texture':22};
        case 'render':renders++;return {'texture':33,'thumb':png};
        case 'saveProject':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.runAsync(()async{app.main();});await tester.pump();
    Future<void> waitFor(bool Function() condition)async{
      for(int i=0;i<150&&!condition();i++){
        await tester.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:15));});
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(condition(),isTrue);
      await tester.pumpAndSettle();
    }
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f);await tester.pumpAndSettle();
      expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
    }
    await waitFor(()=>find.byKey(const ValueKey('home-create-collage')).hitTestable().evaluate().isNotEmpty);
    await tap(find.byKey(const ValueKey('home-create-collage')));
    await tester.tap(find.text('Choose 2–12 photos'));await tester.pump();
    await waitFor(()=>keeps.isNotEmpty&&find.text('Open in editor').evaluate().isNotEmpty);
    expect(keeps.last,[1,2,3]);
    await tap(find.text('Grid'));
    await tap(find.text('Photo'));
    final board=find.byKey(const Key('collage-board')),rect=tester.getRect(board);
    Offset position(int i){
      final center=app.collagePlan(3,0,42,20,0)[i].photo.center;
      return rect.topLeft+Offset(center.dx/1200*rect.width,center.dy/1600*rect.height);
    }
    await tester.tapAt(position(0));await tester.pumpAndSettle();
    expect(find.text('1 / 3'),findsOneWidget);
    final slider=find.byType(Slider);
    await tester.tapAt(tester.getCenter(slider));await tester.pumpAndSettle();
    final zoomBeforeWheel=tester.widget<Slider>(slider).value;
    expect(zoomBeforeWheel,greaterThan(1));
    Future<void> wheel(Offset delta)async{
      await tester.sendEventToBinding(PointerScrollEvent(position:position(0),
        kind:PointerDeviceKind.mouse,scrollDelta:delta));
      await tester.pumpAndSettle();
    }
    // A horizontal wheel or a mostly horizontal trackpad signal is not
    // a crop command. Before the guard, dy==0 selected zoom out.
    await wheel(const Offset(80,0));
    expect(tester.widget<Slider>(slider).value,zoomBeforeWheel);
    await wheel(const Offset(-80,8));
    expect(tester.widget<Slider>(slider).value,zoomBeforeWheel);
    await wheel(const Offset(0,-80));
    final zoom=tester.widget<Slider>(slider).value;
    expect(zoom,greaterThan(zoomBeforeWheel),reason:'Vertical wheel still zooms the hit photo');
    await tester.tapAt(position(1));await tester.pumpAndSettle();
    expect(find.text('2 / 3'),findsOneWidget);
    final replace=find.byTooltip('Replace photo');
    await tester.tap(replace);await tester.pump();
    await waitFor(()=>keeps.length>=2);
    expect(keeps.last,[1,2,3],reason:'Cancelling retains the whole original draft');
    await tester.tap(replace);await tester.pump();
    await waitFor(()=>keeps.last.contains(4));
    expect(picks,[true,false,false]);expect(keeps.last,[1,4,3,2],
      reason:'Retain the replaced source only for undo');
    await tap(find.byTooltip('Tools'));await tap(find.text('Undo'));
    expect(find.text('2 / 3'),findsOneWidget);
    await tap(find.byTooltip('Tools'));await tap(find.text('Redo'));
    await tester.tapAt(position(0));await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value,zoom,reason:'Another photo retains its crop');
    await tester.tap(find.text('Open in editor'));await tester.pump();
    await waitFor(()=>designs==1&&renders>0&&find.text('Done').evaluate().isNotEmpty);
    expect(crops.map((c)=>c['id']),[1,4,3]);
    expect(nativeIds,{1,4,3});
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
