// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
  for(final (reduced,power,finalFirst,reject) in [(false,false,false,false),(true,false,false,false),(false,true,false,false),(false,false,true,false),(false,false,false,true)]){
    testWidgets('Undo retains the texture until cached miniature decodes, without delaying final render (reduced=$reduced,power=$power,finalFirst=$finalFirst,reject=$reject)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      binding.gatedDecodes=0;
      for(final f in binding.frames.values){f.image.dispose();}
      binding.frames.clear();
      final pair=(await tester.runAsync(()async=>[
        await _paint(120,160,Colors.teal),await _paint(120,160,Colors.deepOrange),
      ]))!;
      final (cached,cachedFrame)=pair[0];final (current,currentFrame)=pair[1];
      expect(cached.length,isNot(current.length));
      binding.frames[cached.length]=cachedFrame;binding.frames[current.length]=currentFrame;
      binding.gatedLength=cached.length;binding.gate=Completer<void>();
      addTearDown((){if(binding.gate?.isCompleted==false)binding.gate!.complete();});
      final finalReply=Completer<Map>();
      addTearDown((){if(!finalReply.isCompleted)finalReply.complete({'texture':103});});
      int renders=0,drafts=0,defaultRequests=0,currentRequests=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'optionShelf':'{}','Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':reduced?'Light':'Dark',if(power)'renderBudget':'Power saving'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':
            renders++;last=Map.of(call.arguments as Map);
            if(renders==3)return finalReply.future;
            return {'texture':100+renders};
          case 'draft':drafts++;return {'texture':200+drafts};
          case 'snapshot':return current;
          case 'optionPreview':
            final args=call.arguments as Map;
            if(args['previewWidth']==120&&args.containsKey('projectId')){
              if(args['Brightness']==0){defaultRequests++;return cached;}
              currentRequests++;return current;
            }
            return current;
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
      Future<void> work()async{
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:30)));
        await tester.pump();await tester.pump(const Duration(milliseconds:200));
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Adjust'));await tap(find.byTooltip('Brightness +1'));
      expect(last['Brightness'],1);expect(renders,2);
      final texture=find.byType(Texture);
      final raw=find.byType(RawImage);
      List<int> widths()=>raw.evaluate().map((e)=>(e.widget as RawImage).image?.width).whereType<int>().toList();
      List<int> textures()=>tester.widgetList<Texture>(texture).map((e)=>e.textureId).toList();
      expect(textures(),[102]);
      final before=tester.getRect(texture),draftsBefore=drafts;
      await tester.longPress(find.text('Adjust').hitTestable().last);await tester.pumpAndSettle();
      await work();
      expect(find.byType(AlertDialog),findsOneWidget);
      expect(defaultRequests,1);expect(currentRequests,1);expect(binding.gatedDecodes,1);
      await tap(find.text('Close'));
      expect(textures(),[102]);
      await tester.tap(find.byTooltip('Undo'));await tester.pump();await work();await work();
      print('CACHED gated texture=${textures()} decoded=${widths()} renders=$renders drafts=$drafts');
      expect(renders,3);expect(last['Brightness'],0);expect(drafts,draftsBefore);
      expect(textures(),[102],reason:'Until the cached PNG has decoded, retain the preceding native artwork texture.');
      expect(widths(),isEmpty);
      expect(tester.getRect(texture),before);
      if(finalFirst){
        finalReply.complete({'texture':103});await tester.pumpAndSettle();
        expect(textures(),[103]);expect(widths(),isEmpty);
      }
      if(reject){
        binding.gate!.completeError(StateError('Synthetic cached miniature decode failure'));
      }else{binding.gate!.complete();}
      await tester.pump();await work();await work();
      if(!finalFirst){
        if(reject){
          expect(textures(),[102]);expect(widths(),isEmpty);
        }else{
          expect(textures(),isEmpty);expect(widths(),[120]);
          final image=find.byWidgetPredicate((w)=>w is RawImage&&w.image?.width==120).first;
          expect(tester.getRect(image),before);
        }
        finalReply.complete({'texture':103});await tester.pumpAndSettle();
      }
      expect(textures(),[103]);expect(widths(),isEmpty);
      expect(tester.getRect(texture),before);
      expect(renders,3);expect(drafts,draftsBefore);
      expect(defaultRequests,1);expect(currentRequests,1);
      expect(find.byTooltip('Redo').hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
