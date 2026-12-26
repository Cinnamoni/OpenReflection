// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  for(final scenario in ['unchanged','redo','changed','refine'])
  testWidgets('Auto alternatives share one Undo entry ($scenario)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map? initial;
    int renders=0;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
          'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'snapshot':return png;
        case 'optionPreview':return png;
        case 'inkProof':
          if(call.arguments['proofSlot']!=null){
            return {'texture':call.arguments['proofSlot']=='a'?91:92};
          }
          return png;
        case 'render':
          renders++;last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
        case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
          {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
        case 'scorePreviewBatch':return null;
        case 'scorePreview':
          final m=call.arguments as Map;
          if(m['autoMetrics']!=true)return 65.0;
          if(m['autoNative']==true)return <num>[0,0,0,0];
          return <num>[scenario=='changed'?(m['Profile']==1&&m['Brightness']==8?98:60):
            initial!=null&&initial!.entries.every((e)=>e.key=='deferThumbnail'||m[e.key]==e.value)?99:60,.5,100];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(String text)async{
      final f=find.text(text);
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap('Choose photo');
    if(scenario=='redo'){
      await tap('Adjust');
      await tester.tap(find.byTooltip('Brightness +1'));await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
      expect(find.byTooltip('Redo'),findsOneWidget);
    }
    initial=Map.of(last);
    final count=renders;
    final undo=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Undo');
    expect(tester.widget<IconButton>(undo).onPressed,isNull);
    await tap('Auto');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    if(scenario=='changed'){
      expect(last,isNot(initial));
      expect(tester.widget<IconButton>(undo).onPressed,isNotNull);
    }else{
      expect(last,initial,reason:'The original recipe won the scoring');
      expect(renders,count,reason:'An unchanged Auto winner does not render again');
      expect(tester.widget<IconButton>(undo).onPressed,isNull);
      if(scenario=='redo')expect(find.byTooltip('Redo'),findsOneWidget);
    }
    final winner=Map.of(last);
    expect(find.text('Auto suggestions'),findsOneWidget);
    if(scenario=='refine'){
      await tap('Refine ▾');await tap('Too dark');
      expect(find.text('Starting point'),findsOneWidget);
      expect(last,winner,reason:'Inspecting a refinement is non-destructive');
      await tester.tap(find.byTooltip('Previous suggestions'));await tester.pumpAndSettle();
      expect(find.text('Starting point'),findsNothing);
      await tap('Refine ▾');await tap('Too dark');
      await tap('Apply');
      expect(last['Brightness'],winner['Brightness']+6);
      await tester.tap(undo);await tester.pumpAndSettle();
      expect(last,initial);
      expect(tester.widget<IconButton>(undo).onPressed,isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }
    await tap('Compare any two');
    expect(find.text('Use B'),findsOneWidget);
    await tap('Use B');
    expect(last,isNot(winner),reason:'The alternative changes the applied recipe');
    expect(find.byTooltip('Redo'),findsNothing);
    expect(tester.widget<IconButton>(undo).onPressed,isNotNull,
      reason:'Choosing an alternative after a no-op Auto must create an Undo entry');
    await tester.tap(undo);await tester.pumpAndSettle();
    expect(last,initial);
    expect(tester.widget<IconButton>(undo).onPressed,isNull,reason:'Only one Undo step belongs to Auto');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
