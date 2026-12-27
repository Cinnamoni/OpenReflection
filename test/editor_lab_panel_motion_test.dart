// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async{await app.loadLanguagePacks();});
  for(final (light,reduced) in [(false,false),(true,true)]){
    testWidgets('Lab keeps the panel stable until decoded pixels (light=$light,reduced=$reduced)',(tester)async{
      tester.view.physicalSize=const Size(360,740);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final png=onePixelPng();
      final red=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');
      final gate=Completer<Uint8List?>();
      int requests=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People'],
            'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive',
              'Adaptive ordered','No Dithering'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'appearance':light?'Light':'Dark'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000];
          case 'optionPreview':case 'snapshot':return png;
          case 'inkProof':
            requests++;
            return call.arguments['labIndex']==0?gate.future:png;
          case 'render':case 'draft':return {'texture':1200,'thumb':png};
          case 'smartImage':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));await tap(find.byTooltip('Tools'));await tap(find.text('Lab'));
      final grid=find.byType(GridView);
      final bounds=tester.getRect(grid);
      final box=Rect.fromLTWH(bounds.left,bounds.top,bounds.width/2,bounds.height/2);
      Future<Uint8List> capture(Rect rect)async=>(await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(rect);
        try{return (await image.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();}
        finally{image.dispose();}
      }))!;
      expect(app.appearance.value,light?'Light':'Dark');
      expect(requests,4);
      final waiting=await capture(box);
      gate.complete(red);await tester.pump();await tester.pump();
      final decoding=await capture(box);
      int changed=0;
      for(int i=0;i<waiting.length;i++)if(waiting[i]!=decoding[i])changed++;
      debugPrint('Lab panel changed $changed bytes before decode');
      expect(changed,0,reason:'Native PNG arrival must not blank the panel before decode');
      final image=find.descendant(of:grid,matching:find.byType(Image)).first;
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
      await tester.pumpAndSettle();
      expect(await capture((box.center+const Offset(20,20)) & const Size(1,1)),[255,0,0,255]);
      expect(tester.getRect(grid),bounds);
      expect(requests,4);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
