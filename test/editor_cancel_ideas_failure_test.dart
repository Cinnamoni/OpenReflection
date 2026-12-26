// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final action in ['Auto','Simulation','Background']){
    testWidgets('Failed native background suggestion cancellation does not interrupt $action',(tester)async{
      tester.view.physicalSize=const Size(360,740);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(()=>tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
      final png=onePixelPng();
      bool reject=false;
      int cancellations=0,analyses=0,saves=0;
      Map last={},refresh={};
      bool scored=false;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime','Manga','People','Nature','Cel Shade'],
            'Color':['Off','Skipper','Cel Colour'],'defaultColor':1,
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','Serpentine Jarvis'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'full':[4]};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'autoSpeed':'Fast'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'optionPreview':case 'snapshot':case 'inkProof':return png;
          case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'saveProject':saves++;return true;
          case 'setting':return true;
          case 'cancelIdeas':
            if(reject){cancellations++;throw PlatformException(code:'detached',message:'Suggestion task unavailable');}
            return null;
          case 'smartImage':
            analyses++;
            return [for(final title in ['Contours','Softer tones','Crisper detail'])
              {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            final m=call.arguments as Map;
            if(m['autoMetrics']!=true)return 65.0;
            scored=true;
            if(m['autoNative']==true)return <num>[0,0,0,0];
            return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
          case 'refreshProof':
            refresh=Map.of(call.arguments as Map);
            return {'texture':1200,'thumb':png};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f.last);await tester.pumpAndSettle();
        await tester.tap(f.last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      final beforeAnalysis=analyses,beforeSave=saves;
      reject=true;
      if(action=='Auto'){
        await tap(find.text('Auto'));
        expect(analyses,greaterThan(beforeAnalysis));
        expect(scored,isTrue);
        expect(last['Profile'],1);
      }else if(action=='Simulation'){
        await tap(find.byTooltip('Tools'));
        final option=find.text('Simulation');
        if(option.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(option,150,scrollable:find.byType(Scrollable).last);
        await tap(option);await tap(find.widgetWithText(ChoiceChip,'Warm'));
        await tap(find.text('Preview on frame'));
        expect(refresh['paper'],1);
        expect(refresh['light'],1);
        expect(find.byTooltip('Tools'),findsOneWidget);
      }else{
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        // The editor is usable and can still save a subsequent edit.
        await tap(find.text('Fill'));
        expect(last['fill'],1);
        expect(saves,greaterThan(beforeSave));
      }
      expect(cancellations,greaterThan(0));
      expect(tester.takeException(),isNull);
      reject=false;
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
