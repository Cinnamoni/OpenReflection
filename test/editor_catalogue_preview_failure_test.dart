// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final failThumbnail in [true,false])testWidgets(
    failThumbnail?'Catalogue empty thumbnail can recover on reopen':
      'Catalogue inspection cannot apply an unavailable proof and retries',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),pending=Completer<Uint8List?>();
    int thumbs=0,proofs=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People','Nature'],
          'Color':['Off','Skipper','Cel Colour'],'defaultColor':1,'Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'proEdit':true,'hardware':'skipper','presets':'{}'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33};
        case 'draft':return {'texture':22};
        case 'snapshot':return png;
        case 'smartImage':return [];
        case 'optionPreview':
          final args=call.arguments as Map;
          if(args['Profile']==1&&args['previewWidth']==120){
            thumbs++;
            if(failThumbnail&&thumbs==1)return Uint8List(0);
          }
          if(args['Profile']==1&&args['previewWidth']==600){
            proofs++;
            if(!failThumbnail&&proofs==1)return pending.future;
          }
          return png;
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
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));
    final choice=find.byKey(const ValueKey('option-choice-Profile'));
    await tap(choice);
    final match=find.text('Anime Classic');
    await tester.ensureVisible(match);await tester.pumpAndSettle();
    expect(thumbs,1);
    final empty=find.byWidgetPredicate((w)=>w is Image&&w.image is MemoryImage&&
        (w.image as MemoryImage).bytes.isEmpty);
    if(failThumbnail){
      expect(empty,findsNothing,reason:'An empty PNG cannot become an Image or a shared cached thumbnail');
      expect(find.byIcon(Icons.broken_image_outlined),findsWidgets);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      await tap(choice);
      await tester.ensureVisible(match);await tester.pumpAndSettle();
      expect(thumbs,2,reason:'Reopening must request the failed thumbnail again');
      expect(empty,findsNothing);
      expect(find.byIcon(Icons.broken_image_outlined),findsNothing);
    }else{
      await tester.longPress(match);await tester.pump();
      await tester.pump(const Duration(milliseconds:350));
      expect(proofs,1);
      final apply=find.widgetWithText(FilledButton,'Apply');
      expect(tester.widget<FilledButton>(apply).onPressed,isNull,reason:'Wait for the enlarged proof');
      pending.complete(Uint8List(0));await tester.pumpAndSettle();
      expect(empty,findsNothing);
      expect(find.text('Retry preview'),findsOneWidget);
      expect(tester.widget<FilledButton>(apply).onPressed,isNull);
      expect(last['Profile'],0);
      await tester.tap(find.text('Retry preview'));await settleCatalogueProof(tester);
      expect(proofs,2);
      expect(find.text('Retry preview'),findsNothing);
      expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
      await tap(apply);
      expect(last['Profile'],1);
    }
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
