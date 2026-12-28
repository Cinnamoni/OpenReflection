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
  for(final (size,scale,reduced,power) in [
    (const Size(390,844),1.0,false,false),
    (const Size(320,500),2.0,true,false),
    (const Size(690,390),2.0,false,true),
  ]){
    testWidgets('Catalogue enlarged proof preserves readable controls and geometry (size=$size, scale=$scale, reduced=$reduced,power=$power)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng(),pending=Completer<Uint8List?>();
      int proofs=0,thumbs=0,renders=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Skipper Balanced','Skipper Refined','Skipper Ideal'],
            'Color':['Off','Skipper','Skipper Refined','Ideal'],'defaultColor':1,'Dither':['Profile default','Skipper Balanced'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':reduced?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;return {'texture':33};
          case 'draft':return {'texture':22};
          case 'snapshot':return png;
          case 'smartImage':return [];
          case 'optionPreview':
            final args=call.arguments as Map;
            if(args['previewWidth']==600){
              proofs++;if(proofs==1)return pending.future;
            }else{thumbs++;}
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
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Profile'));await tap(find.byTooltip('Profile options'));
      await tap(find.byKey(const ValueKey('option-choice-Profile')));
      await tester.enterText(find.byType(TextField),'Skipper Refined');await tester.pumpAndSettle();
      final option=find.text('Skipper Balanced');
      await tester.ensureVisible(option.last);await tester.pumpAndSettle();
      final nativeThumbs=thumbs,nativeRenders=renders;
      await tester.longPress(option.last);await tester.pump();
      await tester.pump(const Duration(milliseconds:350));
      expect(proofs,1);
      tester.view.physicalSize=size;
      tester.platformDispatcher.textScaleFactorTestValue=scale;
      await tester.pump();await tester.pump(const Duration(milliseconds:180));
      final dialog=find.byType(Dialog);
      final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,'Apply'));
      final back=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,'Back'));
      final frame=find.descendant(of:dialog,matching:find.byType(AspectRatio));
      final req=testerRects(tester,frame,apply,back);
      print('INSPECT $size pending $req');
      expect(req[0].height,greaterThan(120));
      expect(req[0].width,greaterThan(90));
      expect(req[1].height,greaterThanOrEqualTo(48));
      expect(req[2].height,req[1].height);
      expect(req[1].bottom,req[2].bottom);
      for(final rect in req){expect(rect.top,greaterThanOrEqualTo(0));expect(rect.bottom,lessThanOrEqualTo(size.height));}
      final busy=find.descendant(of:dialog,matching:find.byKey(const ValueKey('catalogue-proof-busy')));
      final fade=find.descendant(of:busy,matching:find.byType(FadeTransition));
      double opacity()=>tester.widget<FadeTransition>(fade).opacity.value;
      expect(opacity(),1);
      expect(tester.widget<AnimatedOpacity>(busy).duration,
        reduced||power?Duration.zero:const Duration(milliseconds:140));
      if(scale>1.4){
        final reading=find.descendant(of:dialog,matching:find.byType(SingleChildScrollView));
        expect(reading,findsOneWidget);
        final scrollable=find.descendant(of:reading,matching:find.byType(Scrollable)).first;
        final position=tester.state<ScrollableState>(scrollable).position;
        if(position.maxScrollExtent>0){
          await tester.drag(reading,const Offset(0,-100));await tester.pump(const Duration(milliseconds:250));
          expect(position.pixels,greaterThan(0));
          expect(testerRects(tester,frame,apply,back),req);
        }
      }
      expect(tester.widget<FilledButton>(apply).onPressed,isNull);
      expect(tester.takeException(),isNull);
      pending.complete(Uint8List(0));await tester.pump();await tester.pump();
      if(reduced||power){expect(opacity(),0);}
      else{
        await tester.pump(const Duration(milliseconds:50));
        expect(opacity(),inExclusiveRange(0,1));
      }
      await tester.pumpAndSettle();expect(opacity(),0);
      final fail=testerRects(tester,frame,apply,back);
      print('INSPECT $size failed $fail');
      expect(tester.widget<FilledButton>(apply).onPressed,isNull);
      expect(find.text('Retry preview').hitTestable(),findsOneWidget);
      expect(back.hitTestable(),findsOneWidget);
      expect(req,fail);
      await tester.tap(find.text('Retry preview'));await settleCatalogueProof(tester);
      final ready=testerRects(tester,frame,apply,back);
      print('INSPECT $size ready $ready');
      expect(req,ready);
      expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
      expect(proofs,2);expect(thumbs,nativeThumbs);expect(renders,nativeRenders);
      expect(tester.takeException(),isNull);
      await tap(back);
      if(scale>1.4){
        final filter=find.byWidgetPredicate((w)=>w is PopupMenuButton<String>&&w.tooltip=='Filter');
        expect(filter.hitTestable(),findsOneWidget);
        await tester.tap(filter);await tester.pumpAndSettle();
        final favourites=find.byWidgetPredicate((w)=>w is CheckedPopupMenuItem<String>&&w.value=='Favourites');
        expect(favourites,findsOneWidget);
        await tester.ensureVisible(favourites);await tester.pumpAndSettle();
        expect(favourites.hitTestable(),findsOneWidget);
        await tester.tap(favourites);await tester.pumpAndSettle();
        expect(find.text('No matching options'),findsOneWidget);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}

List<Rect> testerRects(WidgetTester tester,Finder frame,Finder apply,Finder back)=>[
  tester.getRect(frame),tester.getRect(apply),tester.getRect(back),
];
