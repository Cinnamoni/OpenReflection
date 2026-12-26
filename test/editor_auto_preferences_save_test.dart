// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final fail in [false,true])testWidgets('Auto waits for its preference save and recovers from failure ($fail)',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng(),save=Completer<bool>(),score=Completer<List<num>>();
    int smartCalls=0,saves=0;
    Map? firstScore;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {
          'Profile':['Default','Anime','Manga','Standard','People','Nature',
            for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland',
            'Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,'languageCode':'en',
          'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
            'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive',
            'Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'learnAuto':false};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'saveProject':return true;
        case 'render':return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'snapshot':case 'optionPreview':return png;
        case 'setAutoPreferences':
          saves++;expect(call.arguments['learn'],true);
          return saves==1?save.future:true;
        case 'smartImage':
          smartCalls++;return [{'title':'Contours','profile':'Anime','color':'Skipper','Brightness':8}];
        case 'scorePreviewBatch':return null;
        case 'scorePreview':
          if(call.arguments['autoMetrics']!=true)return 65.0;
          firstScore??=Map.of(call.arguments as Map);
          return score.future;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    final auto=find.widgetWithText(TextButton,'Auto');
    final oldAuto=tester.widget<TextButton>(auto).onPressed!;
    Future<void> preferences()async{
      await tap(find.byTooltip('Tools'));
      await tap(find.text('Auto preferences'));
    }
    final learn=find.widgetWithText(SwitchListTile,'Learn from my choices');
    await preferences();
    expect(tester.widget<SwitchListTile>(learn).value,isFalse);
    await tap(learn);
    await tap(find.widgetWithText(FilledButton,'Save preferences'));
    expect(saves,1);
    final smartBefore=smartCalls;
    expect(find.byTooltip('Cancel Auto'),findsNothing);
    await tester.tap(auto,warnIfMissed:false);await tester.pump();
    expect(smartCalls,smartBefore,reason:'Auto must not start with the old learning or search preference while saving');
    oldAuto();await tester.pump();
    expect(smartCalls,smartBefore,reason:'A pre-save Auto callback must be guarded as well');
    await tap(find.byTooltip('Tools'));
    final tile=find.widgetWithText(ListTile,'Auto preferences');
    expect(tester.widget<ListTile>(tile).enabled,isFalse);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    save.complete(!fail);await tester.pumpAndSettle();
    if(fail){
      expect(find.text('Bad state: Could not save preferences'),findsOneWidget);
      await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      await preferences();
      expect(tester.widget<SwitchListTile>(learn).value,isFalse);
      await tap(learn);await tap(find.widgetWithText(FilledButton,'Save preferences'));
      expect(saves,2);
    }
    final beforeRun=smartCalls;
    await tester.tap(auto);await tester.pump();await tester.pump(const Duration(milliseconds:100));
    expect(smartCalls,beforeRun+1);
    expect(firstScore,isNotNull);
    expect(firstScore!['autoDetails'],true,reason:'First scoring request uses the acknowledged learning preference');
    await tester.tap(find.byTooltip('Cancel Auto'));
    score.complete([60,.5,100]);await tester.pumpAndSettle();
    expect(find.byTooltip('Cancel Auto'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
