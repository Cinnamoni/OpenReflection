// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final wide in [false,true])for(final compact in [false,true]){
    testWidgets('Selective artwork and brush coordinates remain steady through preview states (wide=$wide,compact=$compact)',(tester)async{
      tester.view.physicalSize=const Size(480,840);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng(),first=Completer<Uint8List?>(),second=Completer<Uint8List?>();
      final requests=<Map>[];
      int renders=0;
      Map last={};
      final catalog={
        'languageCode':'en','optionShelf':'{}','Profile':['Default','Anime','Manga','Golden Hour','People','Cel Shade'],
        'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
        'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','Serpentine Jarvis','No Dithering'],
        'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[4],
      };
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return catalog;
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'appearance':compact?'Light':'Dark'};
          case 'setting':return true;
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000];
          case 'snapshot':return png;
          case 'optionPreview':
            final args=Map.of(call.arguments as Map);
            if(args['previewChannel']!='selective')return png;
            requests.add(args);
            if(requests.length==1)return first.future;
            if(requests.length==2)return second.future;
            return png;
          case 'inkProof':return png;
          case 'render':
            renders++;last=Map.of(call.arguments as Map);
            return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
          case 'draft':return {'texture':300,'width':300,'resize':'cached','prepared':true,'processing':10,'display':1};
          case 'smartImage':return [];
          case 'saveProject':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      await tap(find.text('Adjust'));await tap(find.byTooltip('Adjust options'));
      final item=find.text('Selective');
      if(item.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(item,150,scrollable:find.byType(Scrollable).last);
      await tap(item);
      expect(find.widgetWithText(AppBar,'Selective'),findsOneWidget);
      tester.view.physicalSize=wide?const Size(640,360):compact?const Size(320,640):const Size(360,740);
      tester.platformDispatcher.textScaleFactorTestValue=compact?2:1;
      await tester.pumpAndSettle();
      final image=find.byType(Image).last;
      final apply=find.widgetWithText(TextButton,'Apply');
      final initial=tester.getRect(image);
      final slider=find.byType(Slider).last;
      final sliderRect=tester.getRect(slider);
      print('SELECTIVE wide=$wide compact=$compact artwork=$initial controls=$sliderRect');
      expect(initial.height,greaterThan(wide?260:compact?240:60));
      if(wide)expect(initial.right,lessThan(sliderRect.left),reason:'Artwork remains beside the brush controls');
      final before=Map.of(last),beforeRender=renders;
      void stable(String state){
        print('SELECTIVE compact=$compact $state baseline=$initial actual=${tester.getRect(image)}');
        expect(tester.getRect(image),initial,reason:'$state must not move or rescale the artwork');
        expect(tester.getRect(slider),sliderRect,reason:'$state must not move the slider');
      }
      await tester.dragFrom(initial.center,const Offset(25,25));await tester.pump();
      await tester.pump(const Duration(milliseconds:150));
      expect(requests,hasLength(1));expect(find.byType(LinearProgressIndicator),findsOneWidget);
      expect(tester.widget<TextButton>(apply).onPressed,isNull);
      stable('first pending');
      // Start a second brush while the first proof is still pending.
      final start=initial.topLeft+Offset(initial.width*.3,initial.height*.4);
      final finger=await tester.startGesture(start,pointer:6);
      await finger.moveBy(const Offset(0,25));await tester.pump();
      stable('second brush');
      first.complete(null);await tester.pump();
      expect(find.text('Retry preview'),findsNothing,reason:'The obsolete failed proof must not interrupt the new stroke.');
      await finger.moveBy(const Offset(0,20));await tester.pump();
      await finger.up();await tester.pump(const Duration(milliseconds:150));await tester.pump();
      expect(requests,hasLength(2));stable('second pending');
      final mask=requests.last,oldCount=(requests.first['@count'] as num).toInt();
      expect(mask['@count'],greaterThan(oldCount));
      expect(mask['@break$oldCount'],1);
      expect(mask['@x$oldCount'],closeTo(360,2));
      expect(mask['@y$oldCount'],closeTo(640,2));
      final finalPoint=(mask['@count'] as num).toInt()-1;
      expect(mask['@x$finalPoint'],closeTo(360,2));
      expect(mask['@y$finalPoint'],closeTo((initial.height*.4+45)*1200/initial.width,2));
      second.complete(null);await tester.pumpAndSettle();
      expect(find.text('Retry preview'),findsOneWidget);
      expect(tester.widget<TextButton>(apply).onPressed,isNull);
      stable('failure');
      await tap(find.text('Retry preview'));
      expect(requests,hasLength(3));expect(requests.last,mask);
      stable('retry settled');
      expect(tester.widget<TextButton>(apply).onPressed,isNotNull);
      // The readout also has a stable footprint across signed values.
      await tester.ensureVisible(slider);await tester.pumpAndSettle();
      final adjustedSlider=tester.getRect(slider);
      for(final value in [-60.0,12.0]){
        tester.widget<Slider>(slider).onChanged!(value);
        await tester.pumpAndSettle();
        expect(tester.getRect(image),initial);
        expect(tester.getRect(slider),adjustedSlider);
        expect(requests.last['@brightness'],value.round());
        for(final entry in mask.entries){
          if(entry.key!='@brightness')expect(requests.last[entry.key],entry.value);
        }
      }
      expect(requests,hasLength(5));
      expect(last,before);expect(renders,beforeRender);
      await tap(apply);
      expect(find.widgetWithText(AppBar,'Selective'),findsNothing);
      expect(last['@count'],mask['@count']);expect(last['@x$finalPoint'],mask['@x$finalPoint']);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
