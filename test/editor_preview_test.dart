import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';
import 'motion_frames.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  testWidgets('Preview before transfer', (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    var sent=false,confirmSend=false;
    var sends=0;
    bool nativeProofs=false;
    final proofRequests=<Map>[];
    final closedProofs=<String>[];
    final scored=<Map>[];
    final pausedScore=Completer<double>();
    bool pauseAuto=false,failAutoRender=false;
    Completer<Map>? holdAutoRender;
    var savedLooks='{}',shelf='{}';
    Map last={};
    int finals=0;
    final thumbs=<Map>[];
    final drafts=<int>[];
    Map texture(int width)=>{'texture':width,'width':width,'resize':'cached','prepared':true,'processing':10,'display':1};
    final png=onePixelPng();
    Object proofResponse(Map args){
      if(!nativeProofs||!args.containsKey('proofSlot'))return png;
      proofRequests.add(args);
      return {'texture':{'audition':901,'a':902,'b':903}[args['proofSlot']]};
    }
    Map book(int n)=>{'page':n,'count':2,'preview':png,'type':'EPUB','size':46,'margin':56,'mono':true,'manga':false};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'optionShelf':shelf=call.arguments as String;return null;
          case 'catalog':return {'optionShelf':shelf,'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
            'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'book':return book(0);
          case 'page':return book(call.arguments['page']);
          case 'settings':return {'presets':savedLooks,'hardware':'skipper','confirmSend':confirmSend};
          case 'setting':if(call.arguments['key']=='confirmSend')confirmSend=call.arguments['value']==true;return true;
          case 'presets':savedLooks=call.arguments;return true;
          case 'projects':return [];
          case 'list':return [];
          case 'sheet':return png;
          case 'pick':return true;
          case 'source':return [77,800,1000];
          case 'optionPreview':thumbs.add(call.arguments);return proofResponse(call.arguments);
          case 'inkProof':return proofResponse(call.arguments);
          case 'closeProofTextures':closedProofs.add(call.arguments as String);return null;
          case 'draft':
            drafts.add(call.arguments['previewWidth']);
            return texture(drafts.last);
          case 'sampleHue':return 7;
          case 'snapshot':return png;
          case 'scorePreview':
            final m=call.arguments as Map;scored.add(m);
            if(m['autoMetrics']!=true)return 65.0;
            if(pauseAuto)return [await pausedScore.future,0,0];
            final risky=m['Profile']==0&&m['Dither']==0&&m['Brightness']==4;
            if(m['autoNative']==true)return [risky?1:0,0,0,0];
            final vivid=m['Saturation'] as num;
            List<num> score(double overall,double smooth)=>[overall,smooth,vivid,
              if(m['autoDetails']==true)...[.83,.72,.93,.84,.75,.9]];
            if(m['Profile']==1&&m['Dither']==3&&m['Smart strength']==0&&m['Brightness']==8&&vivid==110)return score(93.7,.3);
            // The middle-resolution shortlist picks a different winner. Only the final pass should decide.
            if(risky)return score(m['previewWidth']==300?98.4:95.0,.99);
            return score(65.0,.5);
          case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail']){'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'render':last=call.arguments;finals++;return holdAutoRender!=null?holdAutoRender!.future:failAutoRender?null:texture(1200);
          case 'send':sent=true;sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
        }
        return null;
      });
    app.main();
    await tester.pumpAndSettle();
    Future<void> tap(String text)async{
      if(find.text(text).hitTestable().evaluate().isEmpty){await tester.ensureVisible(find.text(text).last);await tester.pumpAndSettle();}
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }
    Future<void> options(String name)async{
      await tester.tap(find.byTooltip('$name options'));await tester.pumpAndSettle();
    }
    Future<void> panelTap(String text,String group)async{
      final list=find.byKey(ValueKey('option-panel-$group'));
      final item=find.text(text);
      if(item.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(item,180,scrollable:find.descendant(of:list,matching:find.byType(Scrollable)).first);
        await tester.pumpAndSettle();
      }
      await tester.tap(item.last);await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('home-choose-photo')),findsOneWidget);
    expect(find.byKey(const ValueKey('home-create-collage')),findsOneWidget);
    expect(find.text('No recent projects'),findsOneWidget);
    expect(find.text('Create collage').hitTestable(),findsOneWidget);
    await tap('Create collage');
    expect(find.widgetWithText(AppBar,'Collage'),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.text('Create collage'),findsOneWidget);
    expect(find.text('Fit'),findsNothing);
    await tap('Choose photo');
    expect(find.text('Fit'),findsOneWidget);
    expect(find.text('Fill'),findsOneWidget);
    expect(last['Profile'],0);
    final beforeFullScreen=Map.of(last);
    await tester.tap(find.byTooltip('Full screen'));await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer),findsOneWidget);
    await tester.tap(find.byTooltip('Reset zoom'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));await tester.pumpAndSettle();
    expect(last,beforeFullScreen);
    final handle=find.byKey(const ValueKey('drawerHandle'));
    final viewport=tester.getRect(find.byType(Texture).first);
    await tester.drag(handle,const Offset(0,-110));await tester.pumpAndSettle();
    expect(find.text('Reset section'),findsOneWidget);
    expect(tester.getRect(find.byType(Texture).first),viewport);
    await tester.drag(handle,const Offset(0,100));await tester.pumpAndSettle();
    expect(find.text('Reset section'),findsNothing);
    await tester.drag(handle,const Offset(0,110));await tester.pumpAndSettle();
    expect(find.byTooltip('Show controls'),findsOneWidget);
    final collapsedPreview=tester.getRect(find.byType(Texture).first);
    expect(collapsedPreview.width,greaterThan(viewport.width));
    expect(collapsedPreview.height,greaterThan(viewport.height));
    expect(collapsedPreview.width / collapsedPreview.height,closeTo(.75,.001));
    await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(Texture).first),viewport);
    final originalHold=await tester.startGesture(viewport.center);
    await tester.pump(const Duration(milliseconds:650));
    expect(find.text('Original'),findsOneWidget);
    await originalHold.up();await tester.pumpAndSettle();
    expect(find.text('Original'),findsNothing);
    await tap('Frame');await tap('Fill');
    Future<void> expandControls() async {
      if(find.text('Reset section').evaluate().isEmpty){
        await tester.drag(handle,const Offset(0,-110));
        await tester.pumpAndSettle();
      }
      expect(find.text('Reset section'),findsOneWidget);
    }
    Future<void> compactControls() async {
      if(find.text('Reset section').evaluate().isNotEmpty){
        await tester.drag(handle,const Offset(0,110));
        await tester.pumpAndSettle();
      }
    }
    await expandControls();
    expect(find.textContaining('Fill crops the edges'),findsOneWidget);
    await compactControls();
    // Full catalogue exercises now run in Pro Edit.
    await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
    await tap('Switch to Pro Edit');
    thumbs.clear();await tap('Looks');await options('Looks');
    expect(find.text('Ideas'),findsNothing);
    // Profile, colour and dithering options share a single sheet. Switching
    // between them alone does not mutate the current edit or render a proof.
    final beforePanel=Map.of(last),beforePanelFinals=finals;
    await tester.tap(find.byKey(const ValueKey('option-tab-Color')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('option-choice-Color')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('option-tab-Dither')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('option-choice-Dither')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('option-tab-Looks')));await tester.pumpAndSettle();
    expect(last,beforePanel);expect(finals,beforePanelFinals);
    final inlineBrightness=find.byKey(const ValueKey('option-slider-Brightness'));
    await tester.scrollUntilVisible(inlineBrightness,160,
      scrollable:find.descendant(of:find.byKey(const ValueKey('option-panel-Looks')),matching:find.byType(Scrollable)).first);
    // An unchanged slider interaction must not invalidate or rerender the proof.
    final untouchedInline=tester.widget<Slider>(inlineBrightness);
    final noOpInlineFinals=finals,noOpInlineDrafts=drafts.length;
    untouchedInline.onChangeStart?.call(untouchedInline.value);
    untouchedInline.onChanged?.call(untouchedInline.value);
    untouchedInline.onChangeEnd?.call(untouchedInline.value);
    await tester.pumpAndSettle();
    print('No-op inline slider: final renders=${finals-noOpInlineFinals}, drafts=${drafts.length-noOpInlineDrafts}');
    expect(finals,noOpInlineFinals);
    expect(drafts.length,noOpInlineDrafts);
    expect(last,beforePanel);
    await tester.drag(inlineBrightness,const Offset(35,0));await tester.pumpAndSettle();
    expect(last['Brightness'],isNot(beforePanel['Brightness']));
    expect({...last,'Brightness':beforePanel['Brightness']},beforePanel);
    await tester.ensureVisible(find.byTooltip('Brightness · Reset'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Brightness · Reset'));await tester.pumpAndSettle();
    expect(last,beforePanel);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('option-choice-Profile')),-180,
      scrollable:find.descendant(of:find.byKey(const ValueKey('option-panel-Looks')),matching:find.byType(Scrollable)).first);
    await tester.tap(find.byKey(const ValueKey('option-choice-Profile')));await tester.pumpAndSettle();
    final beforeBrowse=finals;
    expect(thumbs.isNotEmpty,true);
    expect(thumbs.length,lessThan(25));
    expect(thumbs.every((m)=>m['fill']==1&&m['previewWidth']==120),true);
    expect(find.byType(TextField),findsOneWidget);
    expect(thumbs.every((m)=>[0,1,2,4,5,10,24,25,26,27,28,29,30].contains(m['Profile'])),isTrue);
    await tester.enterText(find.byType(TextField),'Anime');await tester.pumpAndSettle();
    expect(find.text('Anime Classic'),findsOneWidget);
    await tester.longPress(find.text('Anime Classic'));await settleCatalogueProof(tester);
    expect(thumbs.last['previewWidth'],600);expect(thumbs.last['Profile'],1);
    await tap('Back');
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(finals,beforeBrowse);expect(last['Profile'],0);
    await tester.tap(find.byKey(const ValueKey('option-done')));await tester.pumpAndSettle();
    final old=Map.of(last);
    // Live audition is temporary and uses the same native option-preview recipe.
    await tap('Classic');
    await tester.tap(find.byTooltip('Try options live'));await tester.pumpAndSettle();
    await tap('Anime Classic');
    expect(last,old);expect(finals,beforeBrowse);
    await tester.tap(find.byTooltip('Full catalogue'));await tester.pumpAndSettle();
    await tap('Classic');
    await tap('Cancel');
    expect(last,old);expect(finals,beforeBrowse);
    nativeProofs=true;
    await options('Looks');await tester.tap(find.byTooltip('Try options live'));await tester.pumpAndSettle();await tap('Anime Classic');
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==901),findsOneWidget);
    final auditionSession=proofRequests.last['proofSession'];
    await tap('Apply');
    expect(closedProofs,contains(auditionSession));
    expect(last['Profile'],1);
    expect(finals,beforeBrowse+1);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,old);
    // Zoom is viewport-only outside the Frame section.
    final beforeInspect=finals;
    final point=tester.getCenter(find.byType(Texture).first);
    await tester.tapAt(point);await tester.pump(const Duration(milliseconds:60));await tester.tapAt(point);await tester.pumpAndSettle();
    expect(find.byTooltip('Reset inspection zoom'),findsOneWidget);
    await tester.dragFrom(point,const Offset(35,10));await tester.pumpAndSettle();
    expect(last,old);expect(finals,beforeInspect);
    await tester.tap(find.byTooltip('Reset inspection zoom'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hide controls'));await tester.pumpAndSettle();
    expect(find.byTooltip('Profile · Classic'),findsNothing);
    await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
    await expandControls();
    await tester.tap(find.byTooltip('Profile · Classic'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Favourite Anime Classic'));await tester.pumpAndSettle();
    expect(jsonDecode(shelf)['stars/Profile'],['Anime']);
    await tap('Favourites');
    expect(find.text('Manga Mono'),findsNothing);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(last,old);
    await tap('Classic');
    expect(find.byTooltip('Remove Anime Classic from favourites'),findsOneWidget);
    await tester.tap(find.byTooltip('Remove Anime Classic from favourites'));await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await compactControls();
    expect(jsonDecode(shelf)['stars/Profile'],isEmpty);
    await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
    await tap('Switch to Quick Edit');

    await options('Profile');await panelTap('Saved looks','Looks');
    expect(find.textContaining('Save your first'),findsOneWidget);
    await tap('Save current look');
    await tester.enterText(find.byType(TextField),'My look');
    await tap('Save');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final bank=jsonDecode(savedLooks);
    expect(bank['My look'].containsKey('fill'),false);
    bank['Legacy']={...bank['My look'],'Profile':1,'Brightness':13,'fill':0,'Border':50};
    savedLooks=jsonEncode(bank);
    await options('Profile');await panelTap('Saved looks','Looks');
    expect(thumbs.last['previewWidth'],120);
    await tester.longPress(find.text('Legacy'));await settleCatalogueProof(tester);
    expect(thumbs.last['previewWidth'],600);
    expect(thumbs.last['Brightness'],13);
    expect(thumbs.last['fill'],1);
    expect(thumbs.last['Border'],0);
    expect(last,old);
    await tap('Apply');
    expect(last['Brightness'],13);
    expect(last['fill'],1);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,old);
    await tester.tap(find.byTooltip('Redo'));await tester.pumpAndSettle();
    expect(last['Brightness'],13);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    await options('Profile');await panelTap('Saved looks','Looks');await tap('Legacy');
    expect(last['Profile'],1);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,old);
    debugPrint('Looks save, thumbnail, inspection, apply, crop, undo passed');
    final autoRoom=find.byKey(const ValueKey('operation-room'));
    expect(tester.widget<AnimatedOpacity>(autoRoom).opacity,0);
    await tester.drag(handle,const Offset(0,-130));
    await tester.pumpAndSettle();
    expect(find.text('Reset section'),findsOneWidget);
    pauseAuto=true;
    await tester.tap(find.text('Auto'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    expect(find.text('Comparing profiles'),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-progress')),findsOneWidget);
    // The live Auto effect now shares Transfer's perimeter painter.
    // Retain the actual panel, continuous animation, cancellation and
    // confirmation regression rather than asserting the retired mosaic.
    final light=find.byType(app.NeonFrame);
    expect(light,findsOneWidget);
    expect(find.byType(app.OperationMosaic),findsNothing);
    final panel=find.byKey(const ValueKey('editor-controls-panel'));
    final pane=find.byKey(const ValueKey('auto-preview-pane'));
    final lightPaint=find.byWidgetPredicate((w)=>w is CustomPaint&&w.painter is app.NeonFramePainter);
    final animation=tester.state(light);
    app.NeonFramePainter painter()=>tester.widget<CustomPaint>(lightPaint).painter! as app.NeonFramePainter;
    expect(tester.widget<app.NeonFrame>(light).style,app.NeonFrameStyle.analysis);
    expect(tester.widget<app.NeonFrame>(light).complete,isFalse);
    expect(painter().waitingForTap,isFalse);
    expect(painter().showsTrail,isTrue);
    expect(painter().glow,0);
    final roundedArt=find.byWidgetPredicate((w)=>w is ClipRRect&&
      w.borderRadius==BorderRadius.circular(app.NeonFramePainter.cornerRadius)&&w.clipBehavior==Clip.antiAlias);
    void expectPanelClear(){
      final frame=tester.getRect(find.byType(Texture).first);
      expect(find.ancestor(of:find.byType(Texture).first,matching:roundedArt),findsOneWidget);
      expect(find.ancestor(of:lightPaint,matching:roundedArt),findsNothing,reason:'Glow must not be clipped with the artwork');
      expect(frame.height,greaterThan(90));
      expect(frame.bottom,lessThanOrEqualTo(tester.getTopLeft(panel).dy));
      expect(find.ancestor(of:lightPaint,matching:pane),findsOneWidget);
      expect(tester.widget<ClipRect>(pane).clipBehavior,Clip.hardEdge);
      expect(tester.getRect(pane).bottom,lessThanOrEqualTo(tester.getTopLeft(panel).dy));
    }
    expectPanelClear();
    final phase=painter().phase;
    expect(handle,findsNothing,reason:'The focused Auto screen locks the drawer');
    expect(find.text('Reset section'),findsNothing);
    final lockedPanel=tester.getRect(panel);
    await tester.pump(const Duration(milliseconds:50));
    expect(tester.getRect(panel),lockedPanel);
    expectPanelClear();
    expect(tester.state(light),same(animation));
    expect(painter().phase,isNot(phase));
    expect(find.byKey(const ValueKey('auto-progress')),findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(autoRoom).opacity,1);
    expect(find.byKey(const ValueKey('auto-percent')),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    await tester.tap(find.byTooltip('Cancel Auto'));
    pauseAuto=false;
    pausedScore.complete(100);
    await tester.pumpAndSettle();
    expect(last,old);
    expect(find.text('Compare'),findsNothing);
    expect(find.byKey(const ValueKey('auto-progress')),findsNothing);
    expect(find.byType(app.OperationMosaic),findsNothing);
    expect(light,findsNothing);
    expect(tester.widget<AnimatedOpacity>(autoRoom).opacity,0);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    scored.clear();
    holdAutoRender=Completer<Map>();
    final beforeAutoFinal=finals;
    await tester.tap(find.text('Auto'));await tester.pump();
    // Let scoring finish while deliberately holding the final full render.
    // A completed analysis is not yet a confirmed image ready to celebrate.
    for(var i=0;i<100&&finals==beforeAutoFinal;i++){
      await tester.pump(const Duration(milliseconds:40));
    }
    expect(finals,beforeAutoFinal+1);
    expect(light,findsOneWidget);
    expect(tester.widget<app.NeonFrame>(light).complete,isFalse);
    expect(painter().glow,0);
    holdAutoRender!.complete(texture(1200));holdAutoRender=null;
    await tester.pump();
    await pumpMotion(tester,280);
    expect(light,findsOneWidget);
    expect(tester.widget<app.NeonFrame>(light).complete,isTrue);
    expect(painter().glow,greaterThan(0));
    expectPanelClear();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:15));
    expect(find.text('Compare'),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-complete')),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-progress')),findsNothing);
    expect(find.byType(app.OperationMosaic),findsNothing);
    expect(light,findsNothing);
    expect(last['Profile'],1);
    expect(last['fill'],1);
    expect(last['Color'],0);
    expect(last['Brightness'],8);
    expect(find.text('Auto suggestions'),findsOneWidget);
    final firstPass=scored.where((m)=>m['previewWidth']==150);
    final middlePass=scored.where((m)=>m['previewWidth']==300);
    final finalPass=scored.where((m)=>m['previewWidth']==600);
    expect(firstPass.length,greaterThanOrEqualTo(20));
    expect(middlePass.length,inInclusiveRange(5,24));
    expect(middlePass.length,lessThan(firstPass.length));
    for(final candidate in middlePass){
      final settings=Map.of(candidate)..remove('previewWidth');
      expect(firstPass.any((m)=>settings.keys.every((key)=>m[key]==settings[key])),isTrue);
    }
    expect(firstPass.any((m)=>m['Dither']==13),isTrue);
    expect(firstPass.any((m)=>m['Dither']==14),isTrue);
    final nativePass=scored.where((m)=>m['previewWidth']==1200);
    expect(nativePass.length,inInclusiveRange(5,8));
    expect(nativePass.every((m)=>m['autoNative']==true),isTrue);
    expect(nativePass.any((m)=>m['Profile']==0&&m['Dither']==0&&m['Brightness']==4),isTrue);
    for(final n in nativePass){
      final recipe=Map.of(n)..remove('previewWidth')..remove('autoNative');
      expect(finalPass.any((m)=>recipe.keys.every((key)=>m[key]==recipe[key])),isTrue);
    }
    // Each controlled variant has one nearby parent, not a different frame,
    // kernel or ten simultaneously changed controls.
    final sampledDrafts=firstPass.toList();
    final tweakKeys=['Brightness','Contrast','Saturation'];
    expect(sampledDrafts.asMap().entries.any((e)=>sampledDrafts.take(e.key).any((parent){
      final diff=e.value.keys.where((key)=>e.value[key]!=parent[key]).toList();
      return diff.length==1&&tweakKeys.contains(diff.single);
    })),isTrue);
    expect(scored.where((m)=>m['autoMetrics']==true).every((m)=>m['autoScene']=='illustration'),isTrue);
    expect(finalPass.length,inInclusiveRange(5,12));
    // The native proof bytes arrive before Flutter's real PNG decoder.
    // The five existing Zoom assertions apply to painted proof thumbnails.
    final rankedPhotos=find.descendant(of:find.byKey(const ValueKey('auto-result-strip')),
      matching:find.byType(Image));
    expect(rankedPhotos,findsNWidgets(5));
    for(final element in rankedPhotos.evaluate()){
      await tester.runAsync(()=>precacheImage((element.widget as Image).image,element));
    }
    await tester.pumpAndSettle();
    expect(find.byTooltip('Zoom preview'),findsNWidgets(5));
    for(final label in ['Error diffusion','Ordered','Smoothest','Most vivid']){
      expect(find.text(label),findsWidgets);
    }
    expect(finalPass.any((m)=>m['Saturation']>=130),isTrue);
    expect(firstPass.map((m)=>m['Profile']),containsAll([24,25,26,27,28,30]));
    expect(firstPass.any((m)=>m['Profile']==29),isFalse);
    expect(scored.every((m)=>[0,1,2,4,5,10,24,25,26,27,28,29,30].contains(m['Profile'])),isTrue);
    expect(firstPass.map((m)=>m['Dither']),containsAll([5,6,7,8,9]));
    expect(scored.any((m)=>m['Dither']==10||m['Dither']==11),isFalse);
    expect(last.containsKey('previewWidth'),isFalse);
    expect(scored.any((m)=>m['Dither']==4),isFalse);
    expect(scored.every((m)=>m['Color']==0&&m['fill']==1),true);
    expect(last['Dither'],3);
    expect(find.text('93.7/100'),findsOneWidget);
    expect(find.text('Best score'),findsOneWidget);
    expect(find.text('Applied'),findsOneWidget);
    final beforeComparison=Map.of(last);
    await tap('Compare any two');
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==902),findsOneWidget);
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==903),findsOneWidget);
    final comparisonSession=proofRequests.last['proofSession'];
    expect(proofRequests.where((m)=>m['proofSession']==comparisonSession).map((m)=>m['proofSlot']),containsAll(['a','b']));
    expect(find.text('Use A'),findsOneWidget);expect(find.text('Use B'),findsOneWidget);
    await tap('Score breakdown');expect(find.text('Colour accuracy'),findsNWidgets(2));
    expect(find.text('83/100'),findsNWidgets(2));
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tap('Ink pixels');expect(find.text('Use B'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(last,beforeComparison);
    expect(closedProofs,contains(comparisonSession));
    await tester.tap(find.byTooltip('Zoom preview').first);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tap('Smoothest');
    await tap('Compare');
    expect(find.text('Applied'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(last['Profile'],0);
    expect(last['Dither'],0);
    expect(last['Brightness'],4);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,old);
    expect(sent,false);
    failAutoRender=true;
    await tap('Auto');
    await tester.pump(const Duration(seconds:2));
    await tester.pumpAndSettle();
    expect(find.text('Retry preview'),findsOneWidget);
    expect(find.text('Compare'),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    failAutoRender=false;
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(last,old);
    await tester.pump(const Duration(seconds:5));
    await tester.pumpAndSettle();
    debugPrint('Auto, alternatives and undo passed');
    await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
    await tap('Switch to Pro Edit');
    await tap('Classic');await tap('Anime Classic');
    await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
    await tap('Switch to Quick Edit');
    for(final text in ['Colours','Uncalibrated','Skipper Legacy']){
      await tap(text);
    }
    await tester.tap(find.byTooltip('Compare colours'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('colour-a')),findsOneWidget);
    expect(find.byKey(const ValueKey('colour-b')),findsOneWidget);
    expect(find.text('Swap and edit A'),findsNothing);
    await tap('Use B');
    expect(last['Color'],2);
    await tap('Illustration Vivid');
    await tap('Skipper Legacy');
    await expandControls();
    await tester.tap(find.byTooltip('Image finish · Official-like'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'atkinson');
    await tester.pumpAndSettle();
    await tap('Atkinson');await tap('Done');
    expect(sent,false);
    await compactControls();
    expect(jsonDecode(shelf)['recent/Dither'],['Atkinson']);
    await tester.tap(find.byTooltip('Image settings'));await tester.pumpAndSettle();
    expect(find.text('Adaptive sharpening'),findsOneWidget);
    await tap('Adaptive sharpening');
    await tester.tap(find.byTooltip('Adaptive sharpening +1'));
    await tester.pumpAndSettle();
    expect(last['Adaptive sharpening'],6);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    await tap('Dithering');
    await tap('Done');
    expect(tester.getTopLeft(find.text('Settings')).dy,lessThan(tester.getTopLeft(find.text('Send to Skipper')).dy));
    expect(find.text('Continue to send'),findsNothing);
    expect(find.text('Start sending, then tap the frame.'),findsNothing);
    expect(sent,false);
    final readyRect=tester.getRect(find.byType(Texture).first);
    await tap('Send to Skipper');
    expect(sent,true);
    expect(sends,1);
    expect(tester.getRect(find.byKey(const ValueKey('transfer-artwork'))),readyRect);
    await tap('Done');
    await tap('Settings');
    Future<void> back()async{
      await tester.pageBack();await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(find.text('Frame & transfer'),180,scrollable:find.byType(Scrollable).first);
    await tap('Frame & transfer');await tap('Confirm before sending');expect(confirmSend,true);
    await back();await back();
    await tap('Review photo'); // Opt-in review must never send automatically.
    expect(sends,1);
    expect(find.text('Send to Skipper'),findsOneWidget);
    await tap('Send to Skipper');expect(sends,2);
    await tap('Done');
    await tap('Settings');
    await tester.scrollUntilVisible(find.text('Reading'),180,scrollable:find.byType(Scrollable).first);
    await tap('Reading');
    expect(find.text('Create a layout'),findsNothing);
    await tap('Open book');await tap('Review page');await back();
    expect(find.text('1 of 2'),findsOneWidget);
    await tap('Review page');await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));await tester.pump();
    // Returning from a successful transfer requests the next native page.
    // Wait for its actual PNG decoder instead of treating bytes as painted.
    for(int i=0;i<150&&find.text('2 of 2').evaluate().isEmpty;i++){
      await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:15)));
      await tester.pump(const Duration(milliseconds:16));
    }
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'),findsOneWidget);await back();await back();
    await tap('Photo library');await tap('Favourites');
    expect(find.text('No favourites yet'),findsOneWidget);await back();await back();
    await tester.scrollUntilVisible(find.text('Editor & rendering'),-180,scrollable:find.byType(Scrollable).first);
    await tap('Editor & rendering');
    await tester.ensureVisible(find.text('Six-way test sheet'));
    await tap('Six-way test sheet');await tap('Build sheet');
    expect(find.byKey(const ValueKey('transfer-primary')),findsOneWidget);
    await back();await back();await back();await back();
    await tap('Edit');
    await tester.tap(find.byTooltip('Loupe magnification'));await tester.pumpAndSettle();
    await tap('8×');
    final hold=await tester.startGesture(tester.getCenter(find.byType(Texture).first));
    await tester.pump(const Duration(milliseconds:650));await tester.pump();
    expect(find.text('8×'),findsOneWidget);
    await hold.moveBy(const Offset(8,10));await tester.pump();
    await hold.up();await tester.pumpAndSettle();
    expect(find.text('8×'),findsNothing);
    await tap('Pin A');await tap('Clear A');
    final liveStrength=find.byKey(const ValueKey('liveStrength'));
    expect(liveStrength,findsOneWidget);
    expect(SliderTheme.of(tester.element(liveStrength)).activeTrackColor,Colors.transparent);
    final startStrength=last['Strength'];
    final untouchedStrength=tester.widget<Slider>(liveStrength);
    final noOpStrengthFinals=finals,noOpStrengthDrafts=drafts.length;
    untouchedStrength.onChangeStart?.call(untouchedStrength.value);
    untouchedStrength.onChanged?.call(untouchedStrength.value);
    untouchedStrength.onChangeEnd?.call(untouchedStrength.value);
    await tester.pumpAndSettle();
    print('No-op strength slider: final renders=${finals-noOpStrengthFinals}, drafts=${drafts.length-noOpStrengthDrafts}');
    expect(finals,noOpStrengthFinals);
    expect(drafts.length,noOpStrengthDrafts);
    final draftCount=drafts.length;
    await tester.drag(liveStrength,const Offset(-35,0));
    await tester.pumpAndSettle();
    expect(drafts.length,greaterThan(draftCount));
    expect(last['Strength'],lessThan(startStrength));
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last['Strength'],startStrength);
    await tap('Atkinson');await tap('Regional Diffusion');
    expect(last['Dither'],2);
    await tap('Regional Diffusion');
    if(find.text('Adaptive Screen').hitTestable().evaluate().isEmpty){
      await tester.enterText(find.byType(TextField),'Adaptive Screen');await tester.pumpAndSettle();
    }
    await tap('Adaptive Screen');
    expect(last['Dither'],3);expect(last['PC-98'],0);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last['Dither'],2);
    await tap('Pin A');
    final pinned=Map.of(last);
    await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
    await tap('Switch to Pro Edit');
    await tap(app.tr('Color'));await options(app.tr('Color'));
    await panelTap('Advanced colour','Color');
    await panelTap('Mixer','Color');
    await tester.tap(find.byType(Image).last);await tester.pumpAndSettle();
    expect(find.text('Magenta'),findsOneWidget);
    await tester.drag(find.byType(Slider).first,const Offset(48,0));await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).last);await tester.pumpAndSettle();
    expect(thumbs.last['gamutWarning'],true);
    await tap('Apply');
    expect(last['mix21'],greaterThan(0));
    expect(last.containsKey('gamutWarning'),false);
    await tap('A/B');
    expect(find.text('A'),findsOneWidget);expect(find.text('B'),findsOneWidget);
    await tester.tapAt(const Offset(75,210));
    await tester.pump(const Duration(milliseconds:90));
    await tester.tapAt(const Offset(75,210));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset zoom'));await tester.pumpAndSettle();
    await tester.drag(find.byIcon(Icons.swap_horiz).first,const Offset(60,0));await tester.pumpAndSettle();
    final one=await tester.startGesture(const Offset(75,310),pointer:8);
    final two=await tester.startGesture(const Offset(210,310),pointer:9);
    await one.moveBy(const Offset(-36,0));await two.moveBy(const Offset(40,0));
    await tester.pump();await one.up();await two.up();await tester.pumpAndSettle();
    await tap('Swap and edit A');
    expect(last,pinned);
    await tap('A/B');await tap('Use A');
    expect(last['mix21'],greaterThan(0));
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,pinned);

    debugPrint('Mixer, warning, swap, A/B and undo passed');
    expect(drafts.contains(600),isTrue);
    await tester.ensureVisible(find.text('Frame'));await tap('Frame');
    await tester.tap(find.byTooltip('Composition grid'));await tester.pumpAndSettle();
    final before=finals;
    final drag=await tester.startGesture(tester.getCenter(find.byType(Texture).first));
    await drag.moveBy(const Offset(40,10));await tester.pump();
    await drag.moveBy(const Offset(15,10));await tester.pump(const Duration(milliseconds:200));
    expect(finals,before);
    expect(tester.widget<Texture>(find.byType(Texture).first).textureId,77);
    await drag.up();await tester.pumpAndSettle();
    expect(finals,before+1);
    expect(last['fill'],1);
    expect(last['x'],closeTo(40,0.01));
    expect(last['y'],closeTo(0,0.01));
    await tester.ensureVisible(find.text('Frame'));await tap('Frame');
    await tap('Fit');
    await tester.drag(find.byType(Texture).first,const Offset(70,50));
    await tester.pumpAndSettle();
    expect(last['x'],greaterThan(40));expect(last['y'],greaterThan(0));
    await tap('Fill');

    await tester.ensureVisible(find.text('Adjust'));
    await tap('Adjust');
    final slider=await tester.startGesture(tester.getCenter(find.byType(Slider)));
    await slider.moveBy(const Offset(35,0));await tester.pump();
    await slider.moveBy(const Offset(12,0));await tester.pump();
    await slider.up();await tester.pumpAndSettle();
    expect(drafts.contains(300),isTrue);
    expect(tester.widget<Texture>(find.byType(Texture).first).textureId,1200);
    await tester.longPress(find.text('Auto'));await tester.pumpAndSettle();
    expect(find.text('Preview timing'),findsOneWidget);
    debugPrint('Studio and preview smoke passed');
  });
}
