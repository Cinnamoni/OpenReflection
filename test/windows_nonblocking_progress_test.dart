// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (mode,compact,reduced) in [('Off',false,false),('Full',false,false),('Full',false,true),('Off',true,false)]){
    testWidgets('Windows ordinary preview stays non-modal and indeterminate ($mode compact=$compact reduced=$reduced)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=compact?const Size(980,680):const Size(1280,800);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final semantics=tester.ensureSemantics();
      try{
      final png=onePixelPng(),first=Completer<Map>(),second=Completer<Map>();
      final score=Completer<List<num>>();
      final requests=<Map>[];
      bool held=false,scoring=false;
      addTearDown((){
        if(!first.isCompleted)first.complete({'texture':201});
        if(!second.isCompleted)second.complete({'texture':301});
        if(!score.isCompleted)score.complete([60,.5,100]);
      });
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',
            for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland',
            'Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,'languageCode':'en',
            'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive',
            'Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark','animationMode':mode,'proEdit':true};
          case 'projects':case 'list':return [];
          case 'pick':case 'saveProject':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'optionPreview':return png;
          case 'draft':return null;
          case 'render':
            final recipe=Map.of(call.arguments as Map);
            requests.add(recipe);
            if(held&&recipe['Brightness']==1)return first.future;
            if(held&&recipe['Brightness']==2)return second.future;
            return {'texture':101,'thumb':png};
          case 'smartImage':return [{'title':'Contours','profile':'Anime','color':'Skipper','Brightness':8}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            if(call.arguments['autoMetrics']!=true)return 65.0;
            scoring=true;return score.future;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(compact?find.text('Adjust'):find.byKey(const ValueKey('windows-section-Adjust')));
      final pane=find.byKey(const ValueKey('auto-preview-pane'));
      final texture=find.descendant(of:pane,matching:find.byType(Texture));
      final progress=find.byKey(const ValueKey('windows-render-progress'));
      final plus=find.byTooltip('Brightness +1');
      expect(texture,findsOneWidget);
      final bounds=tester.getRect(pane),proofBounds=tester.getRect(texture);
      int approved()=>tester.widget<Texture>(texture).textureId;
      expect(approved(),101);
      final before=requests.length;
      held=true;
      await tester.tap(plus);await tester.pump();await tester.pump(const Duration(milliseconds:200));
      expect(requests.length,before+1);
      expect(requests.last['Brightness'],1);
      expect(progress,findsOneWidget);
      final data=tester.getSemantics(progress).getSemanticsData();
      expect(data.label,'Rendering preview');
      expect(data.value,isEmpty,reason:'There is no measured percentage for an ordinary preview');
      expect(data.hasFlag(ui.SemanticsFlag.isLiveRegion),isTrue);
      expect(tester.getRect(pane),bounds);expect(tester.getRect(texture),proofBounds);
      expect(approved(),101);
      expect(plus.hitTestable(),findsOneWidget,reason:'Progress cannot block ordinary adjustment input');
      await tester.tap(plus);await tester.pump();await tester.pump(const Duration(milliseconds:200));
      expect(requests.length,before+2);expect(requests.last['Brightness'],2);
      expect(approved(),101);
      first.complete({'texture':201,'thumb':png});
      await tester.pump();await tester.pump(const Duration(milliseconds:200));
      expect(approved(),101,reason:'The superseded render must not replace the approved proof');
      expect(progress,findsOneWidget);
      second.complete({'texture':301,'thumb':png});
      await tester.pumpAndSettle();
      expect(approved(),301);expect(progress,findsNothing);
      expect(tester.getRect(pane),bounds);expect(tester.getRect(texture),proofBounds);
      if(!compact&&mode=='Off'){
        held=false;
        final auto=find.text('Auto').evaluate().isNotEmpty?find.text('Auto'):find.byTooltip('Auto');
        await tester.tap(auto.last);await tester.pump();await tester.pump(const Duration(milliseconds:100));
        expect(scoring,isTrue);
        expect(find.byKey(const ValueKey('auto-progress')),findsOneWidget);
        expect(find.byTooltip('Cancel Auto').hitTestable(),findsOneWidget);
        expect(tester.widget<ListTile>(find.byKey(const ValueKey('windows-section-Adjust'))).enabled,isFalse);
        await tester.tap(find.byTooltip('Cancel Auto'));
        score.complete([60,.5,100]);await tester.pumpAndSettle();
        expect(find.byTooltip('Cancel Auto'),findsNothing);
        expect(tester.widget<ListTile>(find.byKey(const ValueKey('windows-section-Adjust'))).enabled,isTrue);
        expect(requests.last['Brightness'],2);
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
      }finally{semantics.dispose();}
    });
  }
}
