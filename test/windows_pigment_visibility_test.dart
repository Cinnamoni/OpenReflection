// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_proof_analysis.dart';
import 'support/image_fixture.dart';

Uint8List sixInks()=>Uint8List.fromList(List<int>.generate(1200*1600,(i)=>i%6));

Future<Uint8List> proofPng()async{
  final recorder=ui.PictureRecorder();
  final canvas=Canvas(recorder);
  // The simulated proof deliberately uses one RGB colour for every ink.
  // Visibility must be determined by native indices, never RGB matching.
  canvas.drawColor(const Color(0xff808080),BlendMode.src);
  final picture=recorder.endRecording();
  final image=await picture.toImage(1200,1600);
  try{return (await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();}
  finally{image.dispose();picture.dispose();}
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('approved indices validation and mask preserve physical positions',(){
    final original=sixInks();
    final copy=desktopValidatedPigmentIndices(original)!;
    expect(copy,original);expect(identical(copy,original),false);
    for(int ink=0;ink<6;ink++){
      final rgba=desktopPigmentMask(copy,63&~(1<<ink));
      for(int i=0;i<18;i++){
        expect(rgba[i*4+3],i%6==ink?255:0);
      }
      expect(rgba[(copy.length-1)*4+3],ink==5?255:0);
    }
    expect(desktopPigmentMask(copy,63).every((v)=>v==0),true);
    expect(copy,original);
    expect(desktopValidatedPigmentIndices(Uint8List(1)),isNull);
    original[0]=6;
    expect(desktopValidatedPigmentIndices(original),isNull);
  });

  for(final available in [true,false]){
    testWidgets('Windows real comparison pigment visibility available=$available',(tester)async{
      final previousError=FlutterError.onError!;
      FlutterError.onError=(details){debugPrint(details.toString());previousError(details);};
      addTearDown(()=>FlutterError.onError=previousError);
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=const Size(1280,900);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final png=(await tester.runAsync(proofPng))!;
      final thumb=onePixelPng(),indices=sixInks();
      Map? lastRecipe;
      int renders=0,indexRequests=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
            'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
            'Texture':['Off'],'Filter':['Natural'],'languageCode':'en','projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
          case 'claimLaunchAnimation':return false;
          case 'projects':case 'list':return [];
          case 'pick':case 'saveProject':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'desktopOriginalCrop':return png;
          case 'desktopPigmentCounts':return List<int>.filled(6,320000);
          case 'desktopPigmentIndices':indexRequests++;return available?indices:Uint8List(1);
          case 'draft':return {'texture':300};
          case 'render':renders++;lastRecipe=Map.of(call.arguments as Map);
            return {'texture':1200,'thumb':thumb};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));
      await tester.pumpAndSettle();
      final count=renders,recipe=Map.of(lastRecipe!);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await tester.enterText(find.descendant(of:find.byType(app.DesktopCommandPalette),matching:find.byType(TextField)),'Compare original and rendered');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,'Compare original and rendered'));
      await tester.pumpAndSettle();
      expect(indexRequests,1);
      final original=find.byKey(const ValueKey('compare-original-image'));
      final rendered=find.byKey(const ValueKey('compare-rendered-image'));
      final mask=find.byKey(const ValueKey('compare-pigment-mask'));
      expect(original,findsOneWidget);expect(rendered,findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('compare-100')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('compare-analysis-toggle')));
      // The RGB analysis is independent; only wait for real background decode.
      await tester.pump();
      Future<void> settleMask()async{
        for(int n=0;n<120;n++){
          await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:20)));
          await tester.pump();
          if(mask.evaluate().isNotEmpty)return;
        }
        fail('Pigment mask did not appear');
      }
      if(!available){
        expect(find.text('Pigment visibility unavailable'),findsOneWidget);
        expect(mask,findsNothing);
        expect(find.byKey(const ValueKey('compare-pigment-0')),findsNothing);
      }else{
        final originalRect=tester.getRect(original),renderedRect=tester.getRect(rendered);
        for(int i=0;i<6;i++){
          final toggle=find.byKey(ValueKey('compare-pigment-$i'));
          expect(tester.widget<FilterChip>(toggle).selected,true);
          await tester.tap(toggle);await tester.pump();
          expect(tester.widget<FilterChip>(toggle).selected,false);
          await settleMask();
          final raw=tester.widget<RawImage>(mask).image!;
          final bytes=await tester.runAsync(()=>raw.toByteData(format:ui.ImageByteFormat.rawRgba));
          expect(bytes!.getUint8(i*4+3),255);
          expect(bytes.getUint8(((i+1)%6)*4+3),0);
          expect(tester.getRect(original),originalRect);expect(tester.getRect(rendered),renderedRect);
          await tester.tap(find.byKey(const ValueKey('compare-pigment-reset')));await tester.pump();
          expect(mask,findsNothing);expect(tester.widget<FilterChip>(toggle).selected,true);
        }
      }
      expect(renders,count);expect(lastRecipe,recipe);expect(indices,sixInks());
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
      FlutterError.onError=previousError;
    });
  }
}
