// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

class _DecodeBinding extends AutomatedTestWidgetsFlutterBinding {
  final frames=<int,ui.FrameInfo>{};
  int? gatedLength;
  Completer<void>? gate;
  int gatedDecodes=0;
  @override Future<ui.Codec> instantiateImageCodecWithSize(ui.ImmutableBuffer buffer,
      {ui.TargetImageSizeCallback? getTargetSize}){
    final length=buffer.length,frame=frames.remove(length);
    if(frame==null)return super.instantiateImageCodecWithSize(buffer,getTargetSize:getTargetSize);
    buffer.dispose();
    if(length==gatedLength){
      gatedDecodes++;
      return gate!.future.then<ui.Codec>((_)=>_FrameCodec(frame),onError:(Object error,StackTrace stack){
        frame.image.dispose();Error.throwWithStackTrace(error,stack);
      });
    }
    return SynchronousFuture<ui.Codec>(_FrameCodec(frame));
  }
}
class _FrameCodec implements ui.Codec{
  final ui.FrameInfo frame;
  _FrameCodec(this.frame);
  @override int get frameCount=>1;
  @override int get repetitionCount=>0;
  @override Future<ui.FrameInfo> getNextFrame()=>SynchronousFuture(frame);
  @override void dispose(){}
}

Future<(Uint8List,ui.FrameInfo)> _paint(int width,int height,Color color)async{
  final recorder=ui.PictureRecorder();
  final canvas=Canvas(recorder);
  canvas.drawColor(color,BlendMode.src);
  canvas.drawRect(Rect.fromLTWH(width*.15,height*.2,width*.4,height*.5),Paint()..color=Colors.white);
  final picture=recorder.endRecording(),image=await picture.toImage(width,height);
  final bytes=(await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List();
  image.dispose();picture.dispose();
  final codec=await ui.instantiateImageCodec(bytes);
  final frame=await codec.getNextFrame();codec.dispose();
  return (bytes,frame);
}

void main(){
  final binding=_DecodeBinding();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (reduced,power,rapid) in [(false,false,false),(true,false,false),(false,true,false),(false,false,true)]){
    testWidgets('Editor retains the last painted byte-backed proof until replacement decodes (reduced=$reduced,power=$power,rapid=$rapid)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      binding.gatedDecodes=0;
      for(final f in binding.frames.values){f.image.dispose();}
      binding.frames.clear();
      final pair=(await tester.runAsync(()async=>[
        await _paint(300,400,Colors.teal),await _paint(600,800,Colors.indigo),
        if(rapid)await _paint(720,960,Colors.deepOrange),
      ]))!;
      final (old,oldFrame)=pair[0];final (next,nextFrame)=pair[1];
      expect(old.length,isNot(next.length));
      binding.frames[old.length]=oldFrame;binding.frames[next.length]=nextFrame;
      final latest=rapid?pair[2].$1:next;
      if(rapid){expect(latest.length,isNot(next.length));binding.frames[latest.length]=pair[2].$2;}
      binding.gatedLength=next.length;binding.gate=Completer<void>();
      addTearDown((){if(binding.gate?.isCompleted==false)binding.gate!.complete();});
      int renders=0,drafts=0;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Skipper Balanced','Skipper Refined'],
            'Color':['Off','Skipper'],'defaultColor':1,'Dither':['Profile default'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':reduced?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':renders++;return {'bytes':renders==1?old:renders==2?next:latest};
          case 'draft':drafts++;return null;
          case 'snapshot':case 'optionPreview':return old;
          case 'smartImage':return [];
          case 'saveProject':case 'optionShelf':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      Future<void> work()async{
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:30)));
        await tester.pump();await tester.pump(const Duration(milliseconds:200));
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Profile'));
      await work();await work();
      final raw=find.byType(RawImage);
      List<int> widths()=>raw.evaluate().map((e)=>(e.widget as RawImage).image?.width).whereType<int>().toList();
      expect(widths(),contains(300));
      final oldRaw=find.byWidgetPredicate((w)=>w is RawImage&&w.image?.width==300).first;
      final before=tester.getRect(oldRaw);
      final point=before.topLeft+Offset(before.width*.80,before.height*.14);
      Future<Color> pixel()async=>(await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final img=await layer.toImage(point & const Size(1,1));
        try{
          final rgba=(await img.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
          return Color.fromARGB(rgba[3],rgba[0],rgba[1],rgba[2]);
        }finally{img.dispose();}
      }))!;
      expect((await pixel()).value,Colors.teal.value);
      final beforeRenders=renders,beforeDrafts=drafts;
      final dynamic editor=tester.state(find.byType(app.Studio));
      if(!reduced&&!power&&!rapid){
        // Exercise the actual catalogue selection route as well as the
        // same editor change callback under deterministic rapid input.
        await tap(find.byTooltip('Profile options'));
        await tap(find.byKey(const ValueKey('option-choice-Profile')));
        await tester.enterText(find.byType(TextField),'Skipper Refined');
        await tester.pumpAndSettle();await tap(find.text('Skipper Balanced'));
      }else{
        editor.change(<String,num>{'Profile':2});await tester.pump();
      }
      await work();await work();
      print('GATED editor frame widths=${widths()} color=${await pixel()} decode=${binding.gatedDecodes}');
      expect(binding.gatedDecodes,1);
      expect(widths(),[300],reason:'The current painted artwork should not disappear before the replacement can decode.');
      expect((await pixel()).value,Colors.teal.value);
      expect(tester.getRect(oldRaw),before);
      if(rapid){
        editor.change(<String,num>{'Profile':1});
        await tester.pump();await work();await work();
        expect(widths(),[720]);expect((await pixel()).value,Colors.deepOrange.value);
      }
      binding.gate!.complete();await tester.pump();await work();await tester.pumpAndSettle();
      final finalWidth=rapid?720:600;
      expect(widths(),[finalWidth]);
      final nextRaw=find.byWidgetPredicate((w)=>w is RawImage&&w.image?.width==finalWidth).first;
      expect(tester.getRect(nextRaw),before);
      expect((await pixel()).value,rapid?Colors.deepOrange.value:Colors.indigo.value);
      expect(renders,beforeRenders+(rapid?2:1));expect(drafts,beforeDrafts+(rapid?2:1));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
