// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (desktop,response) in [(false,false),(false,null),(true,false),(true,null)])
  testWidgets('Collage remains editable until native accepts its combined image ($desktop,$response)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),designs=<Uint8List>[],crops=<Map>[];
    int keeps=0,sources=0,renders=0;
    bool accepted=false;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'photos':return [for(int i=1;i<=3;i++){'id':i,'w':1200,'h':1600,'png':png}];
        case 'collageKeep':keeps++;return true;
        case 'collageCrop':crops.add(Map.of(call.arguments as Map));return png;
        case 'design':designs.add(Uint8List.fromList(call.arguments as Uint8List));return accepted?true:response;
        case 'source':sources++;return [77,1200,1600,1];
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
      expect(condition(),isTrue);await tester.pumpAndSettle();
    }
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);await tester.tap(f.last);await tester.pumpAndSettle();
    }
    final home=find.byKey(const ValueKey('home-create-collage'));
    await waitFor(()=>home.hitTestable().evaluate().isNotEmpty);await tap(home);
    final choose=find.text('Choose 2–12 photos');
    if(choose.evaluate().isNotEmpty){await tester.tap(choose);}
    else{await tap(find.byType(PopupMenuButton<String>));await tester.tap(find.text('Replace all photos'));}
    await tester.pump();await waitFor(()=>keeps>0&&find.text('Open in editor').evaluate().isNotEmpty);
    await tap(find.text('Grid'));await tap(find.text('Photo'));
    final slider=find.byType(Slider);
    await tester.tapAt(tester.getCenter(slider));await tester.pumpAndSettle();
    final zoom=tester.widget<Slider>(slider).value,board=find.byKey(const Key('collage-board'));
    final before=tester.getRect(board);expect(zoom,greaterThan(1));
    await tester.tap(find.text('Open in editor'));await tester.pump();
    await waitFor(()=>designs.length==1);
    print('COLLAGE ACK desktop=$desktop response=$response sources=$sources renders=$renders');
    expect(sources,0,reason:'A rejected combined image must not open an unrelated source');
    expect(renders,0);expect(board,findsOneWidget);
    expect(tester.getRect(board),before);expect(tester.widget<Slider>(slider).value,zoom);
    expect(find.text('Could not open photo'),findsOneWidget);
    final retry=find.ancestor(of:find.text('Open in editor'),matching:find.byWidgetPredicate((w)=>w is FilledButton));
    expect(tester.widget<FilledButton>(retry).onPressed,isNotNull);
    accepted=true;await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    expect(find.text('Open in editor').hitTestable(),findsOneWidget);
    await tester.tap(find.text('Open in editor'));await tester.pump();
    await waitFor(()=>designs.length==2&&renders>0&&find.text('Done').evaluate().isNotEmpty);
    expect(sources,1);expect(designs[0],designs[1],reason:'Retry builds the same accepted crops and exact collage PNG');
    expect(crops.sublist(0,3),crops.sublist(3,6));expect(crops.map((c)=>c['id']),[1,2,3,1,2,3]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
