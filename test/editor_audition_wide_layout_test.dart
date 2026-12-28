// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (size,scale,theme,power) in [
    (const Size(640,320),2.0,'Dark',false),
    (const Size(780,360),1.0,'Light',true),
  ]){
    testWidgets('Live audition keeps the proof and actions usable in a short wide window ($size, $scale)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng();
      // Distinct synthetic 3:4 art, not a blank texture placeholder.
      final art=base64Decode('iVBORw0KGgoAAAANSUhEUgAAADAAAABACAIAAADTQmMRAAABHElEQVR4nO2WzQ0CIRCFXWJVG6/agBcTazE2YQs2YQGWYD0eTAjy94DBWTa+76SBffOFAXan+XLajIRZWsCHQggKIYYT2qpVepxn+/twf6amKa2QaxP+ddEQipZPOQ23hyiE0BCKnqnUQVNaIa985tjr3UMZCZe/3ENVUAhBIcQ6hfav3a89LFjoY6PmtLaWuQujs0g5odBA7gQTqlsmcSrZjkmh7g0qDGzZ1A2u3iOZhLgQLFnlFJ2cSogI9W1WbVr7PVRSKT8nOuoLyXtRFRXOMfnhZpqjpK+Oqg1bkmBSA82Jwkuhz8vVJsqbbnoFCUPss2YEGzdhuO+h6Xq8Le3wxXArRCEEhRAUQlAIQSEEhRAUQlAIQSEEhRBvSnpRS8z46JQAAAAASUVORK5CYII=');
      final proofs=<int>[];int renders=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','Seascape'],
            'defaultColor':1,'Color':['Off','Skipper','Amber Light'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'proEdit':true,'presets':'{}','hardware':'skipper','appearance':theme,'renderBudget':power?'Power saving':'Balanced'};
          case 'setting':case 'saveProject':return true;
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'inkProof':return png;
          case 'optionPreview':
            if(call.arguments['proofSlot']=='audition'){proofs.add(call.arguments['Profile'] as int);return art;}
            return art;
          case 'render':renders++;return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'smartImage':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
        await tester.pumpAndSettle();expect(f.hitTestable(),findsWidgets);
        await tester.tap(f.hitTestable().last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      await tap(find.text('Looks'));
      await tap(find.byTooltip('Looks options'));
      await tap(find.byTooltip('Try options live'));
      final viewer=find.byType(InteractiveViewer);
      final strip=find.byWidgetPredicate((w)=>w is ListView&&w.scrollDirection==Axis.horizontal);
      final apply=find.widgetWithText(FilledButton,'Apply');
      final cancel=find.widgetWithText(OutlinedButton,'Cancel');
      final startRenders=renders;
      final fittedViewer=tester.element(viewer);
      tester.view.physicalSize=size;
      tester.platformDispatcher.textScaleFactorTestValue=scale;
      await tester.pumpAndSettle();
      final viewport=tester.getRect(viewer);
      expect(tester.element(viewer),same(fittedViewer),reason:'Moving the proof into the wide layout must retain its mounted image');
      print('AUDITION WIDE $size scale=$scale proof=$viewport strip=${tester.getRect(strip)} apply=${tester.getRect(apply)}');
      expect(viewport.height,greaterThanOrEqualTo(size.height*.55),
        reason:'A short wide window must leave room to inspect the photo');
      expect(apply.hitTestable(),findsOneWidget);expect(cancel.hitTestable(),findsOneWidget);
      expect(tester.getSize(apply).height,greaterThanOrEqualTo(48));
      expect(tester.getSize(cancel).height,greaterThanOrEqualTo(48));
      final image=find.descendant(of:viewer,matching:find.byType(Image));
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
      await tester.pump();
      final pixel=await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final rendered=await layer.toImage(Rect.fromLTWH(viewport.left+viewport.width*.2,viewport.top+viewport.height*.2,1,1));
        try{return (await rendered.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List().toList();}
        finally{rendered.dispose();}
      });
      expect(pixel,[58,125,88,255],reason:'The full-height proof actually paints the chosen artwork.');
      final scroll=find.byWidgetPredicate((w)=>w is SingleChildScrollView&&w.controller!=null);
      expect(scroll,findsOneWidget);
      final controls=tester.widget<SingleChildScrollView>(scroll).controller!;
      final actionRect=tester.getRect(apply);
      if(scale>1){
        expect(controls.position.maxScrollExtent,greaterThan(0));
        controls.jumpTo(controls.position.maxScrollExtent);await tester.pumpAndSettle();
        expect(tester.getRect(strip).bottom,lessThanOrEqualTo(tester.getRect(scroll).bottom+.01));
        expect(tester.getRect(viewer),viewport);
        expect(tester.getRect(apply),actionRect);
      }
      final tile=find.descendant(of:strip,matching:find.text('Anime Classic'));
      await tap(tile);
      expect(tester.getRect(viewer),viewport);
      expect(proofs,[0,1]);expect(renders,startRenders);
      final selectedViewer=tester.element(viewer);
      // Resize back to a normal phone layout without another proof request.
      tester.view.physicalSize=const Size(390,844);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      expect(proofs,[0,1]);expect(renders,startRenders);
      expect(tester.getRect(viewer).height,greaterThan(400));
      expect(tester.element(viewer),same(selectedViewer));
      expect(apply.hitTestable(),findsOneWidget);expect(cancel.hitTestable(),findsOneWidget);
      await tap(apply);
      expect(find.widgetWithText(AppBar,'Try options live'),findsNothing);
      expect(renders,startRenders+1);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
