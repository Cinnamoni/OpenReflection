// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (manager,reduced) in [(false,false),(true,false),(true,true)]){
    testWidgets('Saved artwork waits for a decoded frame (manager=$manager,reduced=$reduced)',(tester)async{
      f.size(tester,const Size(390,844));
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final gate=Completer<Uint8List?>();
      final red=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC');
      f.mock(mode:manager?'Light':'Dark',recent:false,savedCount:2,thumbReply:(_)=>gate.future);
      app.main();await tester.pumpAndSettle();
      int managerRequests=0;
      if(manager){
        f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
          switch(call.method){
            case 'projects':return [];
            case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
              for(final i in [1,2]){'kind':'sent','id':'s$i','date':i,'hash':'same','size':100}
            ]});
            case 'thumb':managerRequests++;return gate.future;
            default:return null;
          }
        });
        await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home-sent')));await tester.pumpAndSettle();
      }else{
        await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
      }
      final tile=find.byKey(ValueKey(manager?'record-sent/s1':'home-saved-photo-a.e13'));
      expect(tile,findsOneWidget);
      final box=tester.getRect(tile);
      Future<Uint8List> capture()async=>(await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final snapshot=await layer.toImage(box);
        try{return (await snapshot.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();}
        finally{snapshot.dispose();}
      }))!;
      final waiting=find.descendant(of:tile,matching:find.byIcon(Icons.hourglass_empty_rounded));
      final image=find.descendant(of:tile,matching:find.byType(Image));
      expect(waiting,findsOneWidget);
      expect(image,findsNothing);
      final loading=await capture();
      final requests=manager?managerRequests:f.calls.where((c)=>c.method=='thumb').length;
      expect(requests,manager?1:2);
      gate.complete(red);await tester.pump();await tester.pump();
      expect(image,findsOneWidget);
      final decoding=await capture();
      int changed=0;
      for(int i=0;i<loading.length;i++)if(loading[i]!=decoding[i])changed++;
      debugPrint('Saved tile changed $changed channel bytes before decoding');
      expect(decoding,equals(loading),reason:'The loading tile must not flash blank before the first decoded frame');
      expect(waiting,findsOneWidget,reason:'The hourglass must remain while the PNG has not decoded');
      expect(tester.getRect(tile),box);
      // Flutter's decoder completes in real asynchronous time. Hold the
      // route while waiting on the existing provider, not another native read.
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(image).image,tester.element(image)));
      await tester.pumpAndSettle();
      expect(waiting,findsNothing);
      expect(await capture(),isNot(equals(loading)),reason:'Decoded artwork must replace the waiting tile immediately');
      final centre=await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final sample=await layer.toImage(box.center & const Size(1,1));
        try{return (await sample.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();}
        finally{sample.dispose();}
      });
      expect(centre,[255,0,0,255],reason:'The decoded proof, not an empty plate, is visible');
      expect(tester.getRect(tile),box);
      expect(manager?managerRequests:f.calls.where((c)=>c.method=='thumb').length,requests);
      if(!manager){
        await tester.tap(find.byKey(const ValueKey('home-recent')));await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('home-favourites')));await tester.pumpAndSettle();
        expect(waiting,findsNothing,reason:'A warm decoded thumbnail should paint immediately');
        expect(f.calls.where((c)=>c.method=='thumb').length,requests);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
