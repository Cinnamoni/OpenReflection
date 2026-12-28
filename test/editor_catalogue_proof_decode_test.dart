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
  for(final (cold,reduced,power,reject,cancel) in [
    (false,false,false,false,false),
    (true,true,false,false,false),
    (false,false,true,true,false),
    (false,false,false,false,true),
  ])testWidgets('Enlarged catalogue proof awaits the requested frame (cold=$cold,reduced=$reduced,power=$power,reject=$reject,cancel=$cancel)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    binding.gatedDecodes=0;
    for(final f in binding.frames.values){f.image.dispose();}
    binding.frames.clear();
    final pair=await tester.runAsync(()async=>[
      await _paint(120,160,Colors.teal),
      await _paint(600,800,Colors.indigo),
      if(reject)await _paint(600,800,Colors.deepOrange),
    ]);
    final (thumb,thumbFrame)=pair![0];final (proof,proofFrame)=pair[1];
    expect(thumb.length,isNot(proof.length));
    binding.frames[thumb.length]=thumbFrame;
    binding.frames[proof.length]=proofFrame;
    Uint8List? retryBytes;
    if(reject){
      final (retry,frame)=pair[2];
      expect(retry.length,isNot(proof.length));retryBytes=retry;
      binding.frames[retry.length]=frame;
    }
    binding.gatedLength=proof.length;binding.gate=Completer<void>();
    addTearDown((){if(binding.gate?.isCompleted==false)binding.gate!.complete();});
    final pending=Completer<Uint8List?>();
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
        case 'snapshot':return thumb;
        case 'smartImage':return [];
        case 'optionPreview':
          final args=call.arguments as Map;
          if(args['previewWidth']==600){proofs++;return proofs==1?pending.future:retryBytes;}
          thumbs++;
          if(cold&&args['Profile']==2)return Uint8List(0);
          return thumb;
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
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:20)));
      await tester.pump();await tester.pump(const Duration(milliseconds:60));
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Profile'));await tap(find.byTooltip('Profile options'));
    await tap(find.byKey(const ValueKey('option-choice-Profile')));
    await tester.enterText(find.byType(TextField),'Skipper Refined');await tester.pumpAndSettle();
    await work();
    final tile=find.text('Skipper Balanced');
    await tester.ensureVisible(tile.last);await tester.pumpAndSettle();
    final beforeThumbs=thumbs,beforeRenders=renders;
    await tester.longPress(tile.last);await tester.pump();await tester.pump(const Duration(milliseconds:350));
    await work();
    final dialog=find.byType(Dialog);
    final apply=find.descendant(of:dialog,matching:find.widgetWithText(FilledButton,'Apply'));
    final busy=find.descendant(of:dialog,matching:find.byKey(const ValueKey('catalogue-proof-busy')));
    final raw=find.descendant(of:dialog,matching:find.byType(RawImage));
    int? pixels()=>raw.evaluate().map((e)=>(e.widget as RawImage).image?.width).whereType<int>().firstOrNull;
    bool enabled()=>tester.widget<FilledButton>(apply).onPressed!=null;
    double targetOpacity()=>tester.widget<AnimatedOpacity>(busy).opacity;
    expect(proofs,1);expect(enabled(),isFalse);expect(pixels(),cold?null:120);
    final frame=find.descendant(of:dialog,matching:find.byType(AspectRatio));
    final beforeRect=tester.getRect(frame),beforeApply=tester.getRect(apply);
    expect(tester.widget<AnimatedOpacity>(busy).duration,
      reduced||power?Duration.zero:const Duration(milliseconds:140));
    pending.complete(proof);await tester.pump();await work();await work();
    print('GATED proof reply: pixels=${pixels()}, decode calls=${binding.gatedDecodes}, apply=${enabled()}, busy=${targetOpacity()}');
    expect(binding.gatedDecodes,1);
    expect(pixels(),cold?null:120,reason:'No enlarged pixels have been decoded yet');
    expect(enabled(),isFalse,reason:'A confirmed native PNG is not yet a painted enlarged proof');
    expect(targetOpacity(),1);
    expect(tester.getRect(frame),beforeRect);expect(tester.getRect(apply),beforeApply);
    if(cancel){
      await tester.tap(find.descendant(of:dialog,matching:find.widgetWithText(TextButton,'Back')));
      await tester.pump();await tester.pump(const Duration(milliseconds:400));
      expect(dialog,findsNothing);
      binding.gate!.complete();await work();await tester.pumpAndSettle();
      expect(dialog,findsNothing);expect(renders,beforeRenders);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());return;
    }
    if(reject){
      binding.gate!.completeError(StateError('Synthetic codec failure'));
      await tester.pump();await work();await tester.pumpAndSettle();
      expect(enabled(),isFalse);expect(targetOpacity(),0);
      expect(find.text('Retry preview').hitTestable(),findsOneWidget);
      expect(tester.getRect(frame),beforeRect);expect(tester.getRect(apply),beforeApply);
      await tester.tap(find.text('Retry preview'));await tester.pump();await work();
      for(var i=0;i<8&&!enabled();i++){await work();}
    }else{
      binding.gate!.complete();await tester.pump();await work();
    }
    await tester.pumpAndSettle();
    expect(pixels(),600);expect(enabled(),isTrue);expect(targetOpacity(),0);
    expect(tester.getRect(frame),beforeRect);expect(tester.getRect(apply),beforeApply);
    expect(proofs,reject?2:1);expect(thumbs,beforeThumbs);expect(renders,beforeRenders);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
