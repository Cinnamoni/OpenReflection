// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (n,size,scale,theme) in [
    (2,const Size(390,844),1.0,'Dark'),(4,const Size(390,844),1.0,'Light'),
    (3,const Size(320,560),2.0,'Light'),(4,const Size(320,560),2.0,'Dark'),(2,const Size(640,320),2.0,'Light'),
    (4,const Size(640,320),2.0,'Dark'),
  ]){
    testWidgets('Library compares all $n complete artworks ($size,$scale)',(tester)async{
      f.size(tester,const Size(390,844));
      final png=(await tester.runAsync(()async{
        final recorder=ui.PictureRecorder();
        final canvas=Canvas(recorder);
        canvas.drawRect(const Rect.fromLTWH(0,0,300,400),Paint()..color=const Color(0xffc6a56b));
        canvas.drawRect(const Rect.fromLTWH(20,20,260,360),Paint()..color=const Color(0xff416f80));
        canvas.drawCircle(const Offset(150,168),100,Paint()..color=const Color(0xffd6aa75));
        final picture=recorder.endRecording(),image=await picture.toImage(300,400);
        final bytes=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
        image.dispose();picture.dispose();return bytes;
      }))!;
      final ids=List.generate(n,(i)=>String.fromCharCode(97+i));
      final proofs=<String>[],edits=<String>[],reviews=<String>[];
      int sends=0,writes=0;
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':theme};
          case 'projects':return [for(int i=0;i<n;i++)[ids[i],1700000000000-i*10000,f.png,100,1]];
          case 'libraryIndex':return jsonEncode({'tags':{for(final id in ids)id:{'name':'Study $id'}},'photos':[],'trash':[]});
          case 'list':return [];
          case 'libraryEdit':final id=call.arguments as String;edits.add(id);
            return jsonEncode({...app.editorDefaults(1),'Brightness':ids.indexOf(id)*5});
          case 'libraryProof':proofs.add(call.arguments['id'] as String);return png;
          case 'libraryReview':reviews.add(call.arguments['id'] as String);return png;
          case 'send':sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
          case 'libraryPin':case 'libraryTrash':case 'saveProject':writes++;return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Manage library'));await tester.pumpAndSettle();
      await tester.longPress(find.byKey(ValueKey('record-project/${ids.first}')));await tester.pumpAndSettle();
      for(final id in ids.skip(1)){
        await tester.tap(find.byKey(ValueKey('record-project/$id')));await tester.pumpAndSettle();
      }
      await tester.tap(find.widgetWithText(FilledButton,'Actions'));await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,'Compare'));await tester.pumpAndSettle();
      tester.view.physicalSize=size;tester.platformDispatcher.textScaleFactorTestValue=scale;
      await tester.pumpAndSettle();
      final grid=find.ancestor(of:find.byType(InteractiveViewer).first,matching:find.byType(GridView));
      expect(grid,findsOneWidget);
      final viewport=tester.getRect(grid);
      final viewers=find.descendant(of:grid,matching:find.byType(InteractiveViewer));
      final fitted=<Rect>[];
      final images=find.descendant(of:grid,matching:find.byType(Image));
      await tester.runAsync(()async{
        for(final element in images.evaluate()){
          await precacheImage((element.widget as Image).image,element);
        }
      });
      await tester.pumpAndSettle();
      for(final element in viewers.evaluate()){
        final rect=(element.renderObject as RenderBox).localToGlobal(Offset.zero)&(element.renderObject as RenderBox).size;
        final fit=applyBoxFit(BoxFit.contain,const Size(300,400),rect.size).destination;
        fitted.add(Rect.fromCenter(center:rect.center,width:fit.width,height:fit.height));
      }
      print('COMPARE ART $n $size viewport=$viewport fitted=$fitted');
      expect(fitted.length,n,reason:'Every selected version should be visible at once');
      for(final rect in fitted){
        expect(rect.height,greaterThan(40));
        expect(rect.top,greaterThanOrEqualTo(viewport.top-.01));
        expect(rect.bottom,lessThanOrEqualTo(viewport.bottom+.01),reason:'Fit the full photo within the comparison');
        expect(rect.left,greaterThanOrEqualTo(viewport.left-.01));
        expect(rect.right,lessThanOrEqualTo(viewport.right+.01));
      }
      if(scale>1){
        for(int i=0;i<n;i++){
          final label=find.widgetWithText(ChoiceChip,String.fromCharCode(65+i));
          expect(label.hitTestable(),findsOneWidget);
          for(final rect in fitted)expect(tester.getRect(label).overlaps(rect),isFalse,
            reason:'Enlarged selection controls must not cover the artwork');
        }
      }
      final last=String.fromCharCode(64+n);
      final chip=find.widgetWithText(ChoiceChip,last);
      expect(chip.hitTestable(),findsOneWidget,reason:'All selection labels remain accessible');
      await tester.tap(chip);await tester.pumpAndSettle();
      if(n==2&&size.width>500){
        await tester.tap(find.byTooltip('Split comparison'));await tester.pumpAndSettle();
        final divider=find.byType(Slider);
        expect(divider.hitTestable(),findsOneWidget);
        await tester.tapAt(tester.getRect(divider).centerRight-const Offset(30,0));await tester.pumpAndSettle();
        expect(tester.widget<Slider>(divider).value,greaterThan(.5));
        await tester.tap(find.widgetWithText(TextButton,'B'));await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer),findsNWidgets(2));
        expect(proofs,ids);
      }
      final send=find.widgetWithText(FilledButton,'Send $last');
      expect(send.hitTestable(),findsOneWidget);
      expect(proofs,ids);expect(edits,ids);expect(reviews,isEmpty);expect(sends,0);expect(writes,0);
      await tester.tap(send);await tester.pumpAndSettle();
      expect(find.byType(app.Review),findsOneWidget);expect(reviews,[ids.last]);expect(sends,0);expect(writes,0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
