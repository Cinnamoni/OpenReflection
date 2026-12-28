// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,grid) in [(false,false,false),(false,false,true),(true,false,false),(false,true,true)]){
    testWidgets('Catalogue proof reveals only after decoding (reduced=$reduced,power=$power,grid=$grid)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final pending=Completer<Uint8List?>();
      final png=onePixelPng();
      final red=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');
      int requests=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime'],
            'Color':['Off','Skipper'],'defaultColor':1,'Dither':['Profile default','Adaptive'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'proEdit':true,'hardware':'skipper','presets':'{}','appearance':grid?'Light':'Dark',
            if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':return {'texture':33};
          case 'draft':return {'texture':22};
          case 'snapshot':return png;
          case 'smartImage':return [];
          case 'optionPreview':
            requests++;
            return pending.future;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Looks'));
      await tap(find.byTooltip('Looks options'));
      await tap(find.byKey(const ValueKey('option-choice-Profile')));
      await tap(find.byTooltip('Thumbnail size'));
      await tap(find.text(grid?'Large thumbnails':'List view'));
      expect(requests,1);
      final card=find.ancestor(of:find.text('Anime Classic'),matching:find.byType(InkWell)).first;
      expect(card,findsOneWidget);
      final before=tester.getRect(card);
      final point=Offset(grid?before.center.dx:before.left+46,before.top+50);
      Future<Color> pixel()async=>(await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final capture=await layer.toImage(point & const Size(1,1));
        try{
          final raw=(await capture.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
          return Color.fromARGB(raw[3],raw[0],raw[1],raw[2]);
        }finally{capture.dispose();}
      }))!;
      final loading=await pixel();
      final images=find.descendant(of:card,matching:find.byType(Image));
      expect(images,findsNothing);
      pending.complete(red);
      await tester.pump();await tester.pump();
      expect(images,findsOneWidget);
      final image=tester.widget<Image>(images);
      final decoding=await pixel();
      debugPrint('Catalogue: waiting=$loading, native reply=$decoding');
      expect(decoding,loading,reason:'The placeholder must not disappear on the native PNG reply');
      expect(image.frameBuilder,isNotNull,reason:'Keep the loading surface until a decoded frame is ready');
      await tester.runAsync(()=>precacheImage(image.image,tester.element(images)));
      await tester.pump();
      final arrival=await pixel();
      final faded=find.descendant(of:images,matching:find.byType(Opacity));
      if(reduced||power){
        expect(faded,findsNothing);
        expect(arrival,const Color(0xffff0000));
      }else{
        expect(faded,findsOneWidget);
        expect(tester.widget<Opacity>(faded).opacity,closeTo(0,.01));
        expect(arrival,loading);
        await tester.pump(const Duration(milliseconds:50));
        expect(tester.widget<Opacity>(faded).opacity,inExclusiveRange(0,1));
        final mid=await pixel();
        expect(mid,isNot(loading));expect(mid,isNot(const Color(0xffff0000)));
        debugPrint('Catalogue proof: waiting=$loading decoding=$decoding first=$arrival middle=$mid');
        await tester.pump(const Duration(milliseconds:140));
        expect(tester.widget<Opacity>(faded).opacity,1);
      }
      expect(await pixel(),const Color(0xffff0000));
      expect(tester.getRect(card),before);
      expect(requests,2);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('option-choice-Profile')));
      expect(requests,2,reason:'Reopening reuses native thumbnails');
      expect(images,findsOneWidget);
      expect(faded,findsNothing,reason:'An already decoded cached frame appears immediately');
      expect(await pixel(),const Color(0xffff0000));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
