// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
  for(final config in [
    (mode:'Full',reduced:false,rapid:false,fail:false,gpu:false,interrupt:false),
    (mode:'Full',reduced:false,rapid:false,fail:false,gpu:false,interrupt:true),
    (mode:'Full',reduced:false,rapid:false,fail:false,gpu:true,interrupt:true),
    (mode:'Adaptive',reduced:false,rapid:false,fail:false,gpu:false,interrupt:false),
    (mode:'Off',reduced:false,rapid:false,fail:false,gpu:false,interrupt:false),
    (mode:'Minimal',reduced:false,rapid:false,fail:false,gpu:false,interrupt:false),
    (mode:'Full',reduced:true,rapid:false,fail:false,gpu:false,interrupt:false),
    (mode:'Full',reduced:false,rapid:true,fail:false,gpu:false,interrupt:false),
    (mode:'Full',reduced:false,rapid:false,fail:true,gpu:false,interrupt:false),
  ]){
    testWidgets('Windows approved byte preview crossfade ${config.mode} reduced=${config.reduced} rapid=${config.rapid} fail=${config.fail} gpu=${config.gpu} interrupt=${config.interrupt}',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:config.reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      binding.gatedDecodes=0;
      for(final f in binding.frames.values){f.image.dispose();}
      binding.frames.clear();
      final frames=(await tester.runAsync(()async=>[
        await _paint(300,400,Colors.teal),await _paint(600,800,Colors.indigo),
        await _paint(720,960,Colors.deepOrange),
        await _paint(360,480,Colors.pink),await _paint(450,600,Colors.amber),
      ]))!;
      for(final (bytes,frame) in frames){
        expect(binding.frames.containsKey(bytes.length),false);
        binding.frames[bytes.length]=frame;
      }
      final old=frames[0].$1,next=frames[1].$1,latest=frames[2].$1,draft=frames[3].$1,fresh=frames[4].$1;
      binding.gatedLength=next.length;binding.gate=Completer<void>();
      addTearDown((){if(binding.gate?.isCompleted==false)binding.gate!.complete();});
      int renders=0,drafts=0,epoch=0;
      bool slider=false;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'optionShelf':'{}','Profile':['Default','Skipper Balanced','Skipper Refined'],
            'Color':['Off','Skipper'],'defaultColor':1,'Dither':['Profile default'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
          case 'settings':return {'hardware':'skipper','presets':'{}','appearance':'Dark','animationMode':config.mode};
          case 'projects':case 'list':case 'smartImage':return [];
          case 'pick':epoch++;return true;
          case 'source':return [-1,800,1000,epoch,if(config.gpu)old];
          case 'render':renders++;last=Map.of(call.arguments as Map);
            return {'bytes':epoch>1?fresh:renders==1?old:renders==2?next:latest};
          case 'draft':drafts++;return slider?{'bytes':draft}:null;
          case 'snapshot':case 'optionPreview':return old;
          case 'saveProject':case 'optionShelf':case 'releaseSource':return true;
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
      await tap(find.byKey(const ValueKey('windows-section-Adjust')));
      await work();await work();
      final proof=find.byKey(const ValueKey('editor-byte-proof'));
      final raw=find.descendant(of:proof,matching:find.byType(RawImage));
      List<int> widths()=>raw.evaluate().map((e)=>(e.widget as RawImage).image?.width).whereType<int>().toList();
      expect(widths(),[300]);
      final before=tester.getRect(proof);
      final point=before.topLeft+Offset(before.width*.80,before.height*.14);
      Future<Color> pixel([Offset? sample])async=>(await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final img=await layer.toImage((sample??point) & const Size(1,1));
        try{
          final rgba=(await img.toByteData(format:ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
          return Color.fromARGB(rgba[3],rgba[0],rgba[1],rgba[2]);
        }finally{img.dispose();}
      }))!;
      expect((await pixel()).value,Colors.teal.value);
      final beforeRenders=renders,beforeDrafts=drafts;
      await tester.tap(find.byTooltip('Brightness +1'));
      await tester.pump();await work();await work();
      expect(binding.gatedDecodes,1);
      expect(widths(),[300]);expect((await pixel()).value,Colors.teal.value);
      expect(tester.getRect(proof),before);
      if(config.rapid){
        // Undo while the first replacement is still decoding, then ensure
        // the late decode cannot paint over the newer accepted proof.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();await work();await work();
        expect(widths(),[720]);expect((await pixel()).value,Colors.deepOrange.value);
      }
      if(config.fail){
        binding.gate!.completeError(StateError('Synthetic approved preview decode failure'));
        await tester.pump();await work();await tester.pumpAndSettle();
        expect(widths(),[300]);expect((await pixel()).value,Colors.teal.value);
        expect(find.text('Retry preview'),findsOneWidget);
        await tester.tap(find.text('Retry preview'));await tester.pump();
        await work();await work();await tester.pumpAndSettle();
        expect(widths(),[720]);expect((await pixel()).value,Colors.deepOrange.value);
        expect(find.text('Retry preview'),findsNothing);
        expect(renders,beforeRenders+2);
      }else{
        binding.gate!.complete();await tester.pump();
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:30)));
        await tester.pump();
        final moving=!config.reduced&&!config.rapid&&['Full','Adaptive'].contains(config.mode);
        if(moving){
          // The old image is opaque beneath the new one; neither frame is
          // faded against the background. The new proof blends only after decode.
          expect(widths(),[300,600]);
          expect((await pixel()).value,Colors.teal.value);
          await tester.pump(const Duration(milliseconds:24));
          final mid=await pixel();
          expect(mid.alpha,255);
          expect((await pixel(before.topLeft+Offset(before.width*.30,before.height*.40))).value,Colors.white.value,
            reason:'The opaque common white patch must never dim during a blend.');
          expect(mid.value,isNot(Colors.teal.value));
          expect(mid.value,isNot(Colors.indigo.value));
          expect(mid.red,inInclusiveRange(Colors.teal.red,Colors.indigo.red));
          expect(mid.green,inInclusiveRange(Colors.indigo.green,Colors.teal.green));
          expect(mid.blue,inInclusiveRange(Colors.teal.blue,Colors.indigo.blue));
          if(config.mode=='Adaptive'){
            tester.platformDispatcher.accessibilityFeaturesTestValue=
              const FakeAccessibilityFeatures(disableAnimations:true);
            await tester.pump();
            expect(widths(),[600]);
            expect((await pixel()).value,Colors.indigo.value);
            tester.platformDispatcher.accessibilityFeaturesTestValue=
              const FakeAccessibilityFeatures(disableAnimations:false);
            await tester.pump();
          }
        }else{
          expect(widths(),[config.rapid?720:600]);
        }
        final dynamic editor=tester.state(find.byType(app.Studio));
        expect(listEquals(await editor.snapshot() as Uint8List,config.rapid?latest:next),true,
          reason:'Export and snapshot use approved bytes, never blended pixels.');
        if(!config.interrupt){
          await tester.pumpAndSettle();
          expect(widths(),[config.rapid?720:600]);
          expect((await pixel()).value,config.rapid?Colors.deepOrange.value:Colors.indigo.value);
          expect(tester.getRect(proof),before);
        }
        expect(renders,beforeRenders+(config.rapid?2:1));
        expect(drafts,beforeDrafts+(config.rapid?2:1));

        if(moving){
          // Continuous slider drafts and its final render must not animate
          // between intermediate choices. Only one painted layer is retained.
          slider=true;
          final control=find.byKey(const ValueKey('value-Brightness'));
          await tester.ensureVisible(control);
          final gesture=await tester.startGesture(tester.getCenter(control));
          await gesture.moveBy(const Offset(35,0));await tester.pump();
          // Interrupt an in-flight fade on direct manipulation; the
          // current draft/source must never be covered by the old proof.
          expect(widths().length,lessThanOrEqualTo(1));
          await work();
          if(config.gpu){expect(proof,findsNothing);}
          else{expect(widths(),[360]);expect((await pixel()).value,Colors.pink.value);}
          await gesture.up();await tester.pump();
          await tester.pump(const Duration(milliseconds:120));
          await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:30)));
          await tester.pump();
          expect(widths(),[720],reason:'Settling a continuous edit must not restart a crossfade.');
          await tester.pumpAndSettle();
          expect(widths(),[720]);expect((await pixel()).value,Colors.deepOrange.value);
          expect(last['Brightness'],isNot(1));
          expect(renders,beforeRenders+2);
          if(config.mode=='Full'&&!config.interrupt&&!config.gpu){
            slider=false;
            await tap(find.byKey(const ValueKey('windows-editor-home')).hitTestable());
            expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
            await tap(find.byKey(const ValueKey('home-choose-photo')));
            await work();await tester.pumpAndSettle();
            expect(widths(),[450],reason:'A different photo never inherits the previous proof.');
            expect((await pixel()).value,Colors.amber.value);
            expect(renders,beforeRenders+3);
          }
        }
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
