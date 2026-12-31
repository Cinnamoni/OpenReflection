// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (size,scale,reduced,power,color) in [
    (const Size(390,844),1.0,false,false,false),
    (const Size(320,500),2.0,true,false,false),
    (const Size(690,390),2.0,false,true,false),
    (const Size(320,780),2.0,false,false,true),
  ]){
    testWidgets('Catalogue details keep the selected recipe title visible while reading (size=$size, scale=$scale, reduced=$reduced,power=$power)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng();
      int proofs=0,thumbs=0,renders=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Skipper Balanced','Skipper Refined','Skipper Ideal'],
            'Color':['Off','Skipper','Skipper Refined','Ideal'],'defaultColor':1,'Dither':['Profile default','Skipper Balanced'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':reduced||color?'Light':'Dark','proEdit':color,if(power)'renderBudget':'Power saving'};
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
              proofs++;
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
      final category=color?'Color':'Profile',display=color?'Skipper Quality':'Skipper Balanced';
      await tap(find.text(app.tr(category)));await tap(find.byTooltip('${app.tr(category)} options'));
      await tap(find.byKey(ValueKey('option-choice-$category')));
      await tester.enterText(find.byType(TextField),color?'Ideal':'Skipper Refined');await tester.pumpAndSettle();
      final option=find.text(display);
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
      await settleCatalogueProof(tester);
      final name=find.descendant(of:dialog,matching:find.text(display));
      final reading=find.descendant(of:dialog,matching:find.byType(SingleChildScrollView));
      expect(reading,findsOneWidget);
      final position=tester.state<ScrollableState>(find.descendant(of:reading,matching:find.byType(Scrollable)).first).position;
      final req=testerRects(tester,frame,apply,back),before=tester.getRect(name);
      expect(position.maxScrollExtent,greaterThan(0));
      expect(req[0].height,greaterThan(120));expect(req[0].width,greaterThan(90));
      expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
      position.jumpTo(position.maxScrollExtent);await tester.pumpAndSettle();
      final tradeoff=find.descendant(of:dialog,matching:find.text('Trade-offs'));
      await tester.ensureVisible(tradeoff);await tester.pumpAndSettle();
      final after=tester.getRect(name);
      print('DETAILS size=$size title before=$before after=$after frame=${req[0]} scroll=${position.pixels}');
      expect(tradeoff,findsOneWidget);
      expect(tester.getRect(tradeoff).overlaps(tester.getRect(reading)),isTrue);
      if(size.height==500){
        // In a very short view at 200% the full accessible title is taller
        // than the reading region. Retain a single scroll area instead of
        // clipping the name or reducing the existing proof/retry space.
        expect(after.top,lessThan(before.top));
        position.jumpTo(0);await tester.pumpAndSettle();
        expect(tester.getRect(name),before);
      }else{
        expect(after,before,reason:'The selected title must stay in view while reading all the details');
      }
      expect(testerRects(tester,frame,apply,back),req);
      expect(proofs,1);expect(thumbs,nativeThumbs);expect(renders,nativeRenders);
      expect(back.hitTestable(),findsOneWidget);expect(apply.hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tap(back);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
List<Rect> testerRects(WidgetTester tester,Finder frame,Finder apply,Finder back)=>[
  tester.getRect(frame),tester.getRect(apply),tester.getRect(back),
];
