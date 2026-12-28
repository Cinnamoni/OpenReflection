// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  const album='Winter light – botanical studies and watercolour landscapes';
  for(final (size,scale,theme) in [
    (const Size(390,844),1.0,'Dark'),(const Size(320,480),2.0,'Light'),
    (const Size(640,320),2.0,'Dark'),
  ]){
    testWidgets('Library preview retains artwork and controls with long metadata ($size,$scale)',(tester)async{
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
      int proofs=0,edits=0,reviews=0,writes=0;
      f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Skipper Quality'],'Color':['Off','Skipper Quality'],'defaultColor':1,
            'Dither':['Profile default','Hybrid Diffusion'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':theme};
          case 'projects':return [['a',1700000000000,f.png,100,1]];
          case 'libraryIndex':return jsonEncode({'tags':{'a':{'name':'Sunflower study','album':album}},'photos':[],'trash':[]});
          case 'list':return [];
          case 'libraryEdit':edits++;return jsonEncode({...app.editorDefaults(1),'Profile':1,'Dither':1});
          case 'libraryProof':proofs++;return png;
          case 'libraryReview':reviews++;return png;
          case 'libraryPin':case 'libraryTrash':case 'saveProject':writes++;return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      await tap(find.byTooltip('Manage library'));
      await tap(find.byKey(const ValueKey('record-project/a')));
      await tap(find.widgetWithText(ListTile,'Preview'));
      tester.view.physicalSize=size;
      tester.platformDispatcher.textScaleFactorTestValue=scale;
      await tester.pumpAndSettle();
      final viewer=find.byType(InteractiveViewer);
      final art=find.descendant(of:viewer,matching:find.byType(Image));
      final details=find.textContaining(album);
      final send=find.ancestor(of:find.text('Send'),matching:find.byWidgetPredicate((w)=>w is FilledButton)).first;
      final edit=find.ancestor(of:find.text('Edit'),matching:find.byWidgetPredicate((w)=>w is OutlinedButton)).first;
      expect(details,findsOneWidget);expect(viewer,findsOneWidget);
      await tester.runAsync(()=>precacheImage(tester.widget<Image>(art).image,tester.element(art)));
      await tester.pumpAndSettle();
      final viewport=tester.getRect(viewer),artRect=tester.getRect(art),meta=tester.getRect(details);
      print('LIBRARY METADATA $size scale=$scale viewport=$viewport art=$artRect meta=$meta send=${tester.getRect(send)}');
      expect(viewport.height,greaterThanOrEqualTo(size.height*.35),
        reason:'Long recipe and album metadata should not squeeze out the artwork');
      expect(edit.hitTestable(),findsOneWidget);expect(send.hitTestable(),findsOneWidget);
      expect(tester.getSize(edit).shortestSide,greaterThanOrEqualTo(48));
      expect(tester.getSize(send).shortestSide,greaterThanOrEqualTo(48));
      final metadata=find.byKey(const ValueKey('library-preview-details'));
      final scrollable=find.descendant(of:metadata,matching:find.byType(Scrollable));
      final controller=tester.state<ScrollableState>(scrollable).position;
      final sendRect=tester.getRect(send),editRect=tester.getRect(edit);
      if(scale>1){
        expect(controller.maxScrollExtent,greaterThan(0));
        controller.jumpTo(controller.maxScrollExtent);await tester.pumpAndSettle();
        expect(tester.getRect(details).bottom,lessThanOrEqualTo(tester.getRect(metadata).bottom));
        expect(tester.getRect(viewer),viewport);expect(tester.getRect(art),artRect);
        expect(tester.getRect(send),sendRect);expect(tester.getRect(edit),editRect);
      }
      expect(proofs,1);expect(edits,1);expect(reviews,0);expect(writes,0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
