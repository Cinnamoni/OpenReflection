// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final library in [false,true])
  for(final (mode,reduced,power,large,background) in [
    ('Full',false,false,false,false),('Full',false,true,true,false),('Full',true,false,false,false),
    ('Off',false,false,false,false),('Minimal',false,false,false,false),('Adaptive',false,true,false,false),
    ('Full',false,false,false,true),
  ])testWidgets('Frame rating uses a single settled sheet ($library,$mode,$reduced,$power,$large,$background)',(tester)async{
    tester.view.physicalSize=large?const Size(360,700):const Size(390,844);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    final png=onePixelPng(),feedback=Completer<bool>();
    int sends=0,targets=0,writes=0;
    Map? received;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'hardware':'skipper','presets':'{}','learnAuto':true,'appearance':large?'Light':'Dark',
          'animationMode':mode,if(power)'renderBudget':'Power saving',if(power)'constrained':true,
          if(mode=='Adaptive'&&power)'motionConstrained':true};
        case 'projects':case 'list':return [];
        case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
          {'kind':'sent','id':'s1','date':1700000000001,'hash':'sent-one','size':100,'frame':'skipper'}
        ]});
        case 'thumb':return png;
        case 'send':sends++;return {'busy':false,'accepted':true,'percent':100,'text':'Sent','log':''};
        case 'ratingTarget':targets++;return 's1';
        case 'frameFeedback':writes++;received=Map.of(call.arguments as Map);return feedback.future;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    if(library){app.main();}
    else{
      app.appearance.value=large?'Light':'Dark';
      await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner:false,
        theme:app.studioTheme(large?Brightness.light:Brightness.dark),
        home:app.Review(png,'Review photo',extra:false,allowRating:true)));
    }
    await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();expect(f.hitTestable(),findsWidgets);await tester.tap(f.hitTestable().last);await tester.pumpAndSettle();
    }
    final primary=find.byKey(const ValueKey('transfer-primary'));
    if(library){
      await tap(find.byTooltip('Manage library'));await tap(find.byKey(const ValueKey('home-sent')));
    }else{await tap(primary);expect(sends,1);expect(find.text('Photo sent'),findsOneWidget);}
    final option=find.text('Too dark');
    final animate=!reduced&&(mode=='Full'||mode=='Adaptive'&&!power);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_RATING_CAPTURE'];
      if(dir==null||mode!='Full'||reduced)return;
      await tester.runAsync(()async{
        final image=await (tester.binding.renderViews.first.debugLayer! as OffsetLayer).toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/${library?'library':'review'}-${large?'light':'dark'}-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    Duration? enterDuration,exitDuration;
    Future<ModalRoute<dynamic>> openRating({bool captureFrames=false})async{
      if(library){
        await tap(find.byKey(const ValueKey('record-sent/s1')));
        final action=find.text('Rate frame result');
        await tester.ensureVisible(action);await tester.pumpAndSettle();
        final old=ModalRoute.of(tester.element(action))!;
        bool closed=false,overlap=false;old.completed.then((_)=>closed=true);
        await tester.tap(action);await tester.pump();
        for(int i=0;i<40;i++){
          if(!closed&&option.evaluate().isNotEmpty)overlap=true;
          if(captureFrames&&i==3)await capture('handoff');
          if(closed&&option.evaluate().isNotEmpty)break;
          await tester.pump(const Duration(milliseconds:10));
        }
        print('RATING action $mode reduced=$reduced overlap=$overlap');
        expect(overlap,isFalse,reason:'The rating must not arrive above a departing Library action sheet');
        expect(closed,isTrue);
      }else{await tap(find.byTooltip('Rate frame result'));}
      await tester.pumpAndSettle();
      final sheet=find.byType(BottomSheet);
      expect(sheet,findsOneWidget);
      final controller=tester.widget<BottomSheet>(sheet).animationController!;
      enterDuration=controller.duration;exitDuration=controller.reverseDuration;
      if(captureFrames)await capture('rating');
      return ModalRoute.of(tester.element(sheet))!;
    }
    // Cancellation has no rating side effect and leaves the same photo.
    await openRating();await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(writes,0);expect(targets,0);
    final route=await openRating(captureFrames:true);
    bool closed=false,overlap=false;route.completed.then((_)=>closed=true);
    await tester.ensureVisible(option);await tester.pumpAndSettle();
    await tester.tap(option);await tester.pump();
    if(background)tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    for(int i=0;i<40;i++){
      if(!closed&&(targets>0||writes>0))overlap=true;
      if(closed&&writes>0)break;
      await tester.pump(const Duration(milliseconds:10));
    }
    print('RATING persist library=$library mode=$mode reduced=$reduced overlap=$overlap');
    expect(overlap,isFalse,reason:'No native rating request until the actual sheet has exited');
    expect(enterDuration,animate?const Duration(milliseconds:180):Duration.zero);
    expect(exitDuration,animate?const Duration(milliseconds:140):Duration.zero);
    expect(closed,isTrue);expect(writes,1);expect(targets,library?0:1);
    expect(received,{'name':'s1','frame':'skipper','rating':'Too dark'});
    if(!library)expect(tester.widget<FilledButton>(primary).onPressed,isNull);
    feedback.complete(true);await tester.pumpAndSettle();
    expect(find.text('Saved'),background?findsNothing:findsOneWidget);expect(sends,library?0:1);
    if(background){tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await tester.pumpAndSettle();}
    if(!library)expect(tester.widget<IconButton>(find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip=='Rate frame result')).onPressed,isNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
