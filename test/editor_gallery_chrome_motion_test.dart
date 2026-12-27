// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,contrast) in [(false,false,false),(true,false,true),(false,true,false)]){
    testWidgets('Full-screen artwork chrome is purposeful and follows motion settings (reduced=$reduced,power=$power,contrast=$contrast)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final white=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4//8/AAX+Av4N70a4AAAAAElFTkSuQmCC');
      int renders=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':power?'Light':'Dark',
            if(power)'renderBudget':'Power saving',if(contrast)'highContrast':true};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'draft':return {'bytes':white};
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'bytes':white,'thumb':white};
          case 'saveProject':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
      final before=Map.of(last),count=renders;
      await tester.tap(find.byTooltip('Full screen'));await tester.pumpAndSettle();
      final viewer=find.byType(InteractiveViewer);
      expect(viewer,findsOneWidget);
      final route=ModalRoute.of(tester.element(viewer))!;
      final close=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Close');
      final reset=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Reset zoom');
      final chrome=find.ancestor(of:close,matching:find.byType(AnimatedOpacity)).first;
      final fade=find.descendant(of:chrome,matching:find.byType(FadeTransition)).first;
      double opacity()=>tester.widget<FadeTransition>(fade).opacity.value;
      final duration=power||reduced?Duration.zero:const Duration(milliseconds:180);
      debugPrint('Full-screen route: ${route.transitionDuration}; chrome: ${tester.widget<AnimatedOpacity>(chrome).duration}');
      expect(route.transitionDuration,power||reduced?Duration.zero:const Duration(milliseconds:240));
      // Use an edge-to-edge white proof to inspect the translucent backing.
      tester.view.physicalSize=const Size(360,480);await tester.pumpAndSettle();
      final art=find.descendant(of:viewer,matching:find.byType(Image));
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(art).image,tester.element(art)));
      await tester.pumpAndSettle();
      final point=tester.getCenter(close)-const Offset(15,0);
      final box=tester.getRect(art);
      Future<Color> pixel()async=>(await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final img=await layer.toImage(point & const Size(1,1));
        try{
          final rgba=(await img.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
          return Color.fromARGB(rgba[3],rgba[0],rgba[1],rgba[2]);
        }finally{img.dispose();}
      }))!;
      final backing=await pixel();
      debugPrint('Visible chrome backing over white: $backing');
      expect(backing.red,contrast?lessThan(10):inInclusiveRange(60,82));
      expect(backing.green,backing.red);expect(backing.blue,backing.red);
      for(final f in [close,reset]){
        expect(tester.getSize(f).width,greaterThanOrEqualTo(48));
        expect(tester.getSize(f).height,greaterThanOrEqualTo(48));
      }
      final side=tester.widget<IconButton>(close).style!.side!.resolve({});
      expect(side!.width,contrast?2:1);
      await tester.tap(viewer);await tester.pump();await tester.pump();
      expect(find.byTooltip('Close').hitTestable(),findsNothing);
      expect(tester.widget<AnimatedOpacity>(chrome).duration,power||reduced?Duration.zero:const Duration(milliseconds:140));
      if(power||reduced)expect(opacity(),0);
      else{
        await tester.pump(const Duration(milliseconds:45));
        final mid=opacity();
        expect(mid,inExclusiveRange(0,1));
        // Reversing mid-fade continues from the visible opacity, without a
        // jump or an artwork layout change.
        await tester.tap(viewer);await tester.pump();await tester.pump();
        expect(opacity(),closeTo(mid,.02));
        await tester.pump(const Duration(milliseconds:45));
        expect(opacity(),greaterThan(mid));
        await tester.tap(viewer);await tester.pump();
      }
      await tester.pumpAndSettle();expect(opacity(),0);
      expect(await pixel(),Colors.white,reason:'Hidden controls must leave the inspected artwork untouched');
      await tester.tap(viewer);await tester.pump();await tester.pump();
      expect(tester.widget<AnimatedOpacity>(chrome).duration,duration);
      if(power||reduced)expect(opacity(),1);
      else{
        await tester.pump(const Duration(milliseconds:45));
        expect(opacity(),inExclusiveRange(0,1));
      }
      await tester.pumpAndSettle();expect(opacity(),1);
      expect(tester.getRect(art),box);
      await tester.tap(find.byTooltip('Close'));await tester.pumpAndSettle();
      expect(viewer,findsNothing);expect(renders,count);expect(last,before);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
