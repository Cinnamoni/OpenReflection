// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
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
  for(final (large,reduced,power) in [(false,false,false),(true,true,false),(false,false,true)]){
    testWidgets('Audition keeps artwork and cards aligned when names wrap (large=$large,reduced=$reduced,power=$power)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      // Distinct 3:4 synthetic artwork for the current and selected
      // filmstrip cards; check the real painted loading frame.
      const firstArt='iVBORw0KGgoAAAANSUhEUgAAADAAAABACAIAAADTQmMRAAABGElEQVR4nO2WzQ0CIRCFhdiPsQAr8GgJWoKnrUXrsAALsRUPJgT5e8DgLCbvO+0G9s0XBnbXPK67zUzYtQVCKISgEGI6oa1apcPl7K6ft3tumtIK+TbxrY+GULJ8zmm6PUQhhIZQ8kzlDprSCgXlC8fe8PcDQCEEhRAUQlQJLa/jrz0cWOhjo+b0by3zF0ZnkUpCsYHcCSY0t0ziVLMds0LDG1QZ2LOpO1yDRwoJaSFYsskpOTmXkBAa26zWtP73UE2l8pzkaCgk70VTVDzHloe76Y6SfjqaNmxNgs0NdCcKXwpjPq4uUd50OypIGOKetTPY+AnT/Q+Z/WlZ2+GL6VaIQggKISiEoBCCQggKISiEoBCCQggKId74l16qRGcyfwAAAABJRU5ErkJggg==';
      const chosenArt='iVBORw0KGgoAAAANSUhEUgAAADAAAABACAIAAADTQmMRAAABHElEQVR4nO2WzQ0CIRCFXWJVG6/agBcTazE2YQs2YQGWYD0eTAjy94DBWTa+76SBffOFAXan+XLajIRZWsCHQggKIYYT2qpVepxn+/twf6amKa2QaxP+ddEQipZPOQ23hyiE0BCKnqnUQVNaIa985tjr3UMZCZe/3ENVUAhBIcQ6hfav3a89LFjoY6PmtLaWuQujs0g5odBA7gQTqlsmcSrZjkmh7g0qDGzZ1A2u3iOZhLgQLFnlFJ2cSogI9W1WbVr7PVRSKT8nOuoLyXtRFRXOMfnhZpqjpK+Oqg1bkmBSA82Jwkuhz8vVJsqbbnoFCUPss2YEGzdhuO+h6Xq8Le3wxXArRCEEhRAUQlAIQSEEhRAUQlAIQSEEhRBvSnpRS8z46JQAAAAASUVORK5CYII=';
      int proofs=0, renders=0, thumbRequests=0;
      final nextProof=Completer<Object?>();
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','Seascape'],
            'defaultColor':1,'Color':['Off','Skipper','Amber Light'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'proEdit':true,'presets':'{}','hardware':'skipper','appearance':large?'Light':'Dark','renderBudget':power?'Power saving':'Balanced'};
          case 'setting':case 'saveProject':return true;
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'inkProof':return png;
          case 'optionPreview':
            if(call.arguments['proofSlot']=='audition'){proofs++;return proofs==2?nextProof.future:{'texture':90};}
            if(call.arguments['previewWidth']==120){thumbRequests++;return base64Decode(call.arguments['Profile']==1?chosenArt:firstArt);}
            return png;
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
      expect(find.widgetWithText(AppBar,'Try options live'),findsOneWidget);
      final strip=find.byWidgetPredicate((w)=>w is ListView&&w.scrollDirection==Axis.horizontal);
      final photos=find.descendant(of:strip,matching:find.byType(Image));
      final first=photos.at(0),second=photos.at(1),third=photos.at(2);
      expect(first,findsOneWidget);expect(second,findsOneWidget);
      await tester.runAsync(()=>Future.wait([for(final photo in [first,second,third])
        precacheImage(tester.widget<Image>(photo).image,tester.element(photo))]));
      await tester.pumpAndSettle();
      final firstRect=tester.getRect(first),secondRect=tester.getRect(second),thirdRect=tester.getRect(third);
      debugPrint('Audition tile artwork heights: ${firstRect.height} and ${secondRect.height} and ${thirdRect.height}');
      final viewer=find.byType(InteractiveViewer);
      final before=tester.getRect(viewer);
      final requests=thumbRequests,beforeRenders=renders;
      final choice=find.descendant(of:strip,matching:find.text('Anime Classic'));
      final chosenTile=find.ancestor(of:choice,matching:find.byType(InkWell)).first;
      final chosenImage=find.descendant(of:chosenTile,matching:find.byType(Image));
      final chosenBytes=(tester.widget<Image>(chosenImage).image as MemoryImage).bytes;
      expect(chosenBytes,isNot(same((tester.widget<Image>(first).image as MemoryImage).bytes)));
      await tester.tap(choice);await tester.pump();await tester.pump(const Duration(milliseconds:100));
      final pending=find.byKey(const ValueKey('audition-pending-art'));
      expect(pending,findsOneWidget,reason:'Show the already available selected thumbnail while its large proof is pending');
      expect((tester.widget<Image>(pending).image as MemoryImage).bytes,same(chosenBytes));
      expect(tester.getRect(pending),before);
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(pending).image,tester.element(pending)));
      await tester.pump();
      final pixel=await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final im=await layer.toImage(Rect.fromLTWH(before.left+before.width*.2,before.top+before.height*.2,1,1));
        try{return (await im.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List().toList();}
        finally{im.dispose();}
      });
      expect(pixel,[58,125,88,255],reason:'The pending viewport paints the chosen artwork, not the previous recipe or blank background');
      expect(find.text('Preparing…'),findsOneWidget);
      final indicator=find.byKey(const ValueKey('audition-pending-indicator'));
      expect(indicator,findsOneWidget);
      expect(tester.widget(indicator),reduced||power?isA<Icon>():isA<CircularProgressIndicator>());
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Apply')).onPressed,isNull);
      expect(proofs,2);expect(thumbRequests,requests);expect(renders,beforeRenders);
      nextProof.complete({'texture':90});await tester.pumpAndSettle();
      expect(pending,findsNothing);
      final after=tester.getRect(viewer);
      debugPrint('Audition preview changed from $before to $after');
      expect(after,before,reason:'Changing only the option must not resize or move the large proof');
      expect(firstRect.height,closeTo(secondRect.height,.1),reason:'Filmstrip artwork uses one aligned height');
      expect(firstRect.height,closeTo(thirdRect.height,.1));
      expect(tester.getRect(first),firstRect);
      expect(tester.getRect(second),secondRect);
      expect(find.ancestor(of:choice,matching:find.byType(Semantics)).evaluate()
        .any((e)=>(e.widget as Semantics).properties.selected==true),isTrue);
      final material=tester.widget<Material>(find.ancestor(of:choice,matching:find.byWidgetPredicate((w)=>
        w is Material&&w.shape is RoundedRectangleBorder)).first);
      expect(material.animationDuration,reduced||power?Duration.zero:const Duration(milliseconds:140));
      expect(proofs,2);expect(renders,beforeRenders);expect(thumbRequests,requests);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
