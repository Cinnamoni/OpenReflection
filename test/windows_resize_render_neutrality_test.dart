// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Windows sustained resize preserves the same approved bytes, recipe and native request count',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGMMKF/MwMDAwMDAxAAD2FgANjEBci055h0AAAAASUVORK5CYII=');
    int renders=0,drafts=0,snapshots=0;
    Map recipe={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':'en','projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'projects':case 'list':case 'smartImage':return [];
        case 'pick':case 'saveProject':case 'releaseSource':return true;
        case 'source':return [-1,800,1000,1];
        case 'snapshot':snapshots++;return png;
        case 'draft':drafts++;return null;
        case 'render':renders++;recipe=Map.of(call.arguments as Map);return {'bytes':png};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pump();
    await tester.pump(const Duration(milliseconds:350));
    await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:100)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('windows-section-Adjust')));await tester.pumpAndSettle();
    final proof=find.byKey(const ValueKey('editor-byte-proof'));
    final pane=find.byKey(const ValueKey('auto-preview-pane'));
    expect(proof,findsOneWidget);expect(pane,findsOneWidget);
    final before=Map.of(recipe),initial=(renders,drafts,snapshots);
    final approved=(tester.widget<Image>(proof).image as MemoryImage).bytes;
    expect(listEquals(approved,png),true);expect(initial.$1,greaterThan(0));
    int frames=0,wide=0,compact=0;
    final timer=Stopwatch()..start();
    for(final dpr in [1.0,1.25,2.0]){
      // Same logical resize path at each scale, crossing the real desktop
      // layout breakpoint both directions without issuing an edit.
      for(final step in [...List.generate(25,(i)=>i),...List.generate(25,(i)=>24-i)]){
        final width=760.0+step*35,height=680.0+step*5;
        tester.view.devicePixelRatio=dpr;
        tester.view.physicalSize=Size(width*dpr,height*dpr);
        await tester.pump(const Duration(milliseconds:16));frames++;
        expect(proof,findsOneWidget);expect(pane,findsOneWidget);
        final image=tester.widget<Image>(proof).image as MemoryImage;
        expect(identical(image.bytes,approved),true,reason:'The unchanged PNG buffer must be reused, not copied or regenerated.');
        final rect=tester.getRect(proof);
        expect(rect.width,greaterThan(0));expect(rect.height,greaterThan(0));
        expect(rect.left,greaterThanOrEqualTo(-.01));expect(rect.right,lessThanOrEqualTo(width+.01));
        if(find.byKey(const ValueKey('windows-editor-workspace')).evaluate().isNotEmpty){wide++;}
        else{compact++;}
        expect((renders,drafts,snapshots),initial);
        expect(recipe,before);
        expect(tester.takeException(),isNull);
      }
    }
    await tester.pumpAndSettle();timer.stop();
    expect(frames,150);expect(wide,greaterThan(0));expect(compact,greaterThan(0));
    expect((renders,drafts,snapshots),initial);
    // Diagnostic headless widget-test elapsed time, not real Windows FPS.
    // ignore: avoid_print
    print('Windows resize sweep: $frames frames ($wide wide / $compact compact), ${timer.elapsedMilliseconds}ms headless; additional renders/drafts/snapshots: 0/0/0');
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
}
