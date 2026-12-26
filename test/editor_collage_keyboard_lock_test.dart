// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Keyboard cannot reorder or remove a collage during final preparation',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final crops=<Map>[];
    final firstCrop=Completer<Uint8List>();
    int designs=0,keeps=0,renders=0;
    int? sharedCount=3;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [];
        case 'sharedImportCount':return sharedCount;
        case 'importSharedCollage':return [for(int i=1;i<=3;i++){'id':i,'w':2200,'h':800,'png':png}];
        case 'finishSharedImport':sharedCount=null;return null;
        case 'collageKeep':keeps++;return true;
        case 'collageCrop':crops.add(Map.of(call.arguments as Map));return crops.length==1?firstCrop.future:png;
        case 'design':designs++;return true;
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
    }
    await waitFor(()=>keeps>0&&find.text('Open in editor').evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Photo'));await tester.pumpAndSettle();
    final next=find.byTooltip('Next position');
    final remove=find.byTooltip('Remove photo');
    final nextFocus=Focus.of(tester.element(find.descendant(of:next,matching:find.byIcon(Icons.arrow_forward))));
    final removeFocus=Focus.of(tester.element(find.descendant(of:remove,matching:find.byIcon(Icons.remove_circle_outline))));
    // Verify the keyboard route really can focus an available collage tool.
    nextFocus.requestFocus();await tester.pump();
    expect(nextFocus.hasFocus,isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
    expect(find.text('2 / 3'),findsOneWidget);
    // Return to the original order and select the same picture.
    await tester.tap(find.byTooltip('Previous position'));await tester.pumpAndSettle();
    expect(find.text('1 / 3'),findsOneWidget);
    await tester.tap(find.text('Open in editor'));await tester.pump();
    await waitFor(()=>crops.length==1);
    expect(find.text('Preparing photo 1 of 3'),findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);await tester.pump();
    expect(nextFocus.canRequestFocus,isFalse);expect(removeFocus.canRequestFocus,isFalse);
    for(final focus in [nextFocus,removeFocus]){
      focus.requestFocus();await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pump();
    }
    expect(find.text('1 / 3'),findsOneWidget,reason:'Preparing must freeze the photo order and count for keyboard input too');
    firstCrop.complete(png);
    await waitFor(()=>find.text('Done').evaluate().isNotEmpty&&designs==1&&renders>0&&sharedCount==null);
    await tester.pumpAndSettle();
    expect(crops.map((c)=>c['id']),[1,2,3]);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
