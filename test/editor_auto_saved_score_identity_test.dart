// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (rating,stale) in [('Looks right',false),('Too dark',true),('Disable learning',true),('Legacy ranking',true)]){
    testWidgets('Saved Auto scores follow effective frame feedback ($rating)',(tester)async{
      tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng();
      String? savedId,savedState;
      Map last={};
      String feedback=rating=='Disable learning'?'[{"rating":"Too dark"}]':'[]';
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',
            for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'autoIdentity':'palette-a','derivativeBaseIdentity':'base-a','projectTags':'{}','languageCode':'en'};
          case 'settings':return {'presets':'{}','hardware':'skipper','learnAuto':true,
            'autoBias':List.filled(6,0.0),'frameFeedback':feedback};
          case 'setAutoPreferences':return true;
          case 'projects':return savedId==null?[]:[[savedId,1700000000000,png,100]];
          case 'list':return <String>[];
          case 'libraryIndex':return jsonEncode({'tags':{},'trash':[],'photos':[
            {'kind':'sent','id':'s1','date':1700000000001,'hash':'sent-one','size':100,'frame':'skipper'}
          ]});
          case 'thumb':return png;
          case 'frameFeedback':feedback=jsonEncode([{'rating':call.arguments['rating']}]);return true;
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'optionPreview':case 'inkProof':return png;
          case 'draft':return {'texture':300};
          case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'saveProject':savedId=call.arguments['id'];savedState=call.arguments['state'];return true;
          case 'openProject':return savedState;
          case 'releaseSource':return true;
          case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
            {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            final m=call.arguments as Map;
            if(m['autoMetrics']!=true)return 65.0;
            if(m['autoNative']==true)return <num>[0,0,0,0,80];
            return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100,.8,.8,.8,.8,.8,.8];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
        await tester.pumpAndSettle();expect(f.hitTestable(),findsWidgets);
        await tester.tap(f.hitTestable().last);await tester.pumpAndSettle();
      }
      await tap(find.text('Choose photo'));
      await tap(find.text('Auto'));await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      expect(find.text('Auto suggestions'),findsOneWidget);
      await tap(find.text('Refine ▾'));await tap(find.text('Too dark'));
      expect(find.text('Starting point'),findsOneWidget);
      await tap(find.widgetWithText(FilledButton,'Apply'));
      if(rating=='Disable learning'){
        await tap(find.byTooltip('Tools'));
        await tap(find.text('Auto preferences'));
        await tap(find.widgetWithText(SwitchListTile,'Learn from my choices'));
        await tap(find.widgetWithText(FilledButton,'Save preferences'));
        expect(find.textContaining('· —'),findsOneWidget,reason:'The editor banner must not show a stale score');
        final compare=find.widgetWithText(TextButton,'Compare').hitTestable();
        if(compare.evaluate().isNotEmpty)await tap(compare);else await tap(find.byTooltip('Compare'));
        expect(find.text('Refresh scores'),findsOneWidget);
        await tap(find.text('Refresh scores'));
        expect(find.text('Refresh scores'),findsNothing);
        await tap(find.widgetWithText(FilledButton,'Apply'));
        expect(find.textContaining('· —'),findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        return;
      }
      await tap(find.byTooltip('Home'));
      final before=jsonDecode(savedState!)['auto'] as Map;
      expect((before['scores'] as List),isNotEmpty);
      expect((before['history'] as List),hasLength(1));
      final chosen=Map.of(last);
      if(rating=='Legacy ranking'){
        final old=jsonDecode(savedState!) as Map;
        final suggestions=old['auto'] as Map;
        final original=jsonDecode(suggestions['identity']) as List;
        final identity=jsonEncode([1,...original.sublist(1,5)]);
        suggestions['identity']=identity;
        for(final past in suggestions['history'])past['identity']=identity;
        savedState=jsonEncode(old);
      }else{
        await tap(find.byTooltip('Manage library'));
        await tap(find.byKey(const ValueKey('home-sent')));
        await tap(find.byKey(const ValueKey('record-sent/s1')));
        await tester.tap(find.text('Rate frame result').hitTestable().last);
        // The rating sheet now starts only when the Library action sheet
        // has actually retired. Settle both sequential route transitions.
        await tester.pumpAndSettle();
        expect(find.text(rating).hitTestable(),findsOneWidget);
        await tester.tap(find.text(rating).hitTestable());await tester.pumpAndSettle();
        expect(feedback,contains(rating));
        await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      }
      await tap(find.byKey(const ValueKey('home-continue-project')));
      expect(last,chosen,reason:'Reopening preserves the applied edit');
      final compare=find.widgetWithText(TextButton,'Compare').hitTestable();
      if(compare.evaluate().isNotEmpty)await tap(compare);else await tap(find.byTooltip('Compare'));
      expect(find.text('Auto suggestions'),findsOneWidget);
      expect(find.byTooltip('Previous suggestions'),findsOneWidget);
      final refresh=find.text('Refresh scores');
      expect(refresh,stale?findsOneWidget:findsNothing);
      await tap(find.byTooltip('Close'));
      await tap(find.byTooltip('Home'));
      final reopened=jsonDecode(savedState!)['auto'] as Map;
      expect(reopened['recipes'],before['recipes']);
      expect(reopened['selected'],before['selected']);
      expect((reopened['history'] as List).single['recipes'],(before['history'] as List).single['recipes']);
      expect(reopened['scores'],stale?isEmpty:before['scores']);
      expect((reopened['history'] as List).single['scores'],stale?isEmpty:(before['history'] as List).single['scores']);
      if(stale)expect((reopened['history'] as List).single['confidence'],'');
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
