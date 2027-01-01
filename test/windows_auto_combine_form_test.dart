// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  Finder field(String key)=>find.byKey(ValueKey('windows-auto-combine-$key'));
  for(final (lang,ratio,density) in [('en',1.25,'Comfortable'),('ar',2.0,'Compact')])
    testWidgets('Windows Auto Combine retains selections in a readable desktop form ($lang)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      app.selectAppLanguage(lang);
      addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
      tester.view.devicePixelRatio=ratio;
      tester.view.physicalSize=const Size(1200,840)*ratio;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng();
      int renders=0,scores=0,drafts=0,writes=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default','Anime','Manga','Standard','People','Nature',
            for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','','Serpentine Jarvis','Serpentine Sierra',
              'Spectra Ostromoukhov','Kuwahara + Jarvis','Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':lang};
          case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Light','learnAuto':false,'animationMode':'Off'};
          case 'desktopVisual':return '{"style":"Shared","density":"$density"}';
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'optionPreview':return png;
          case 'render':renders++;last=Map.of(call.arguments as Map);
            return {'texture':1200,'width':1200,'resize':'cached','prepared':true,'processing':10,'display':1};
          case 'draft':drafts++;return {'texture':13};
          case 'saveProject':return true;
          case 'presets':writes++;return true;
          case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail'])
            {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            final m=call.arguments as Map;
            if(m['autoMetrics']!=true)return 65.0;
            scores++;
            if(m['autoNative']==true)return <num>[0,0,0,0];
            return <num>[m['Profile']==1&&m['Brightness']==8?98:60,.5,100];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target.last);await tester.pumpAndSettle();
        expect(target.last.hitTestable(),findsOneWidget);
        await tester.tap(target.last);await tester.pumpAndSettle();
      }
      app.main();await tester.pumpAndSettle();
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text(app.tr('Auto')));
      await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      expect(find.text(app.tr('Auto suggestions')),findsOneWidget);
      final before=Map.of(last),counts=(renders,scores,drafts,writes);
      await tap(find.byTooltip(app.tr('More options')));
      await tap(find.text(app.tr('Combine')));
      final form=find.byKey(const ValueKey('windows-form-dialog'));
      expect(form,findsOneWidget);
      final cancel=find.byKey(const ValueKey('windows-auto-combine-cancel'));
      final preview=find.byKey(const ValueKey('windows-auto-combine-preview'));
      int? selected(String key)=>tester.state<FormFieldState<int>>(field(key)).value;
      final original={for(final key in ['Profile','Color','Dither'])key:selected(key)};
      final first=tester.getRect(field('Profile'));
      for(final key in original.keys){
        expect(tester.getRect(field(key)).left,closeTo(first.left,.1));
        expect(tester.getRect(field(key)).width,closeTo(first.width,.1));
        final input=find.descendant(of:field(key),matching:find.byType(InputDecorator));
        expect(tester.widget<InputDecorator>(input).decoration.labelText,app.tr(key));
      }
      final color=field('Color');
      final dropdown=find.descendant(of:color,matching:find.byType(DropdownButton<int>));
      final items=tester.widget<DropdownButton<int>>(dropdown).items!;
      final index=items.indexWhere((item)=>item.value==original['Color']);
      expect(index,greaterThanOrEqualTo(0));expect(items.length,greaterThan(1));
      final other=items[index+1<items.length?index+1:index-1].value!;
      final formRoute=ModalRoute.of(tester.element(form))!;
      await tap(dropdown);
      // The selected-field IndexedStack also contains menu item widgets.
      // Interact with the actual popup route, not a hidden duplicate.
      final choice=find.byElementPredicate((element)=>
        element.widget.key==ValueKey('windows-auto-combine-Color-choice-$other')&&
        ModalRoute.of(element)!=formRoute);
      expect(choice,findsOneWidget);
      // The menu item wrapper is aligned to the leading edge and its empty
      // centre need not itself participate in the hit test. Click the
      // rendered option label within the popup's real InkWell instead.
      final optionLabel=find.descendant(of:choice,matching:find.byType(Text));
      expect(optionLabel,findsOneWidget);
      await tap(optionLabel);
      expect(selected('Color'),other);
      expect(selected('Profile'),original['Profile']);expect(selected('Dither'),original['Dither']);
      expect((renders,scores,drafts,writes),counts);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      tester.view.physicalSize=const Size(470,370)*ratio;await tester.pumpAndSettle();
      for(final key in original.keys){
        await tester.ensureVisible(field(key));await tester.pumpAndSettle();
        expect(field(key).hitTestable(),findsOneWidget);
        expect(selected(key),key=='Color'?other:original[key]);
        expect(tester.takeException(),isNull);
      }
      await tester.ensureVisible(preview);await tester.pumpAndSettle();
      expect(preview.hitTestable(),findsOneWidget);
      expect(tester.widget<FilledButton>(preview).onPressed,isNotNull);
      await tap(cancel);
      expect(form,findsNothing);expect(last,before);
      expect((renders,scores,drafts,writes),counts);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
