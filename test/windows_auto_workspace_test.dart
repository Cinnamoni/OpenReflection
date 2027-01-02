// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;


void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (language,choice) in [
    for(final language in ['en','nb','ar'])(language,''),
    ('en','Use A'),('en','Use B'),
  ])testWidgets(choice.isEmpty?'Windows Auto grid supports sorting, score detail and selected full-screen comparison ($language)':
    'Windows Compare $choice commits the selected proof and closes Auto',(tester)async{
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      const reduced=true;
      tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGMMKF/MwMDAwMDAxAAD2FgANjEBci055h0AAAAASUVORK5CYII=');
      final original=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAMAAAAECAIAAADETxJQAAAAF0lEQVR4nGN8HyDEwMDAwMDAxAAD2FgAM6sBWS/iMJoAAAAASUVORK5CYII=');
      int smartCalls=0,scoreCalls=0,renders=0,previews=0;
      Map last={};
      final proofs=<String,Map>{};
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
            'autoIdentity':'palette-a','derivativeBaseIdentity':'base-a','projectTags':'{}','languageCode':language};
          case 'settings':return {'presets':'{}','hardware':'skipper','learnAuto':false,'animationMode':'Off'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':return png;
          case 'optionPreview':previews++;return call.arguments['originalCrop']==true?original:png;
          case 'inkProof':
            if(call.arguments['proofSlot']!=null)proofs[call.arguments['proofSlot'] as String]=Map.of(call.arguments as Map);
            if(call.arguments['proofSlot']!=null)return {'texture':call.arguments['proofSlot']=='a'?91:92};
            return png;
          case 'draft':return {'texture':300};
          case 'render':renders++;last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'saveProject':return true;
          case 'smartImage':
            smartCalls++;return [for(final title in ['Contours','Softer tones','Crisper detail'])
              {'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'scorePreviewBatch':return null;
          case 'scorePreview':
            final m=call.arguments as Map;
            if(m['autoMetrics']!=true)return 65.0;
            scoreCalls++;
            if(m['autoNative']==true)return <num>[0,0,0,0,80];
            final best=m['Profile']==1&&m['Brightness']==8;
            const detail=.5;
            return <num>[best?98:60,.5,100,detail,detail,detail,detail,detail,detail];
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
      await tap(find.text(app.tr('Choose photo')));
      final auto=find.widgetWithText(TextButton,app.tr('Auto'));
      await tap(auto);await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
      expect(find.text(app.tr('Auto suggestions')),findsOneWidget);
      final grid=find.byKey(const ValueKey('windows-auto-grid'));
      expect(grid,findsOneWidget);
      final cards=find.descendant(of:grid,matching:find.byWidgetPredicate((w)=>w.key is ValueKey<String>&&
        (w.key as ValueKey<String>).value.startsWith('auto-result-card-')));
      expect(cards.evaluate().length,greaterThan(1));
      expect(tester.getSize(cards.first).width,greaterThanOrEqualTo(200));
      if(choice.isNotEmpty){
        final count=renders;
        await tap(find.byKey(const ValueKey('windows-auto-expand-1')));
        // B starts on the current edit. Swap so either button commits a change.
        if(choice=='Use B'){
          await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
          await tester.pumpAndSettle();
        }
        final selected=proofs[choice=='Use A'?'a':'b']!;
        await tap(find.widgetWithText(FilledButton,app.tr(choice)));
        await tester.pump(const Duration(milliseconds:100));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('windows-auto-side-by-side')),findsNothing);
        expect(find.text(app.tr('Auto suggestions')),findsNothing);
        expect(auto,findsOneWidget);
        expect(renders,greaterThan(count));
        expect(renders,count+1);
        for(final key in ['Profile','Brightness']){
          expect(last[key],selected[key],reason:'$choice must use the displayed proof');
        }
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;
        return;
      }
      // The single-candidate score dialog is distinct from the A/B
      // comparison below. Verify both directions and the short bounded
      // form while keeping the approved editor and ranking untouched.
      final singleBefore=Map.of(last),singleRenders=renders,singleScores=scoreCalls;
      await tap(find.descendant(of:cards.first,matching:find.byTooltip(app.tr('Score breakdown'))));
      final single=find.byKey(const ValueKey('windows-auto-single-score-dialog'));
      final singleClose=find.byKey(const ValueKey('windows-auto-single-scores-close'));
      expect(single,findsOneWidget);
      final overall=find.byKey(const ValueKey('windows-auto-single-score-value-quality'));
      expect(tester.widget<Text>(overall).data,isNotEmpty);
      final anchor=tester.getRect(find.byKey(const ValueKey('windows-auto-single-score-value-0')));
      for(int i=0;i<6;i++){
        final value=find.byKey(ValueKey('windows-auto-single-score-value-$i'));
        final label=find.byKey(ValueKey('windows-auto-single-score-label-$i'));
        final number=tester.getRect(value),name=tester.getRect(label);
        expect(tester.widget<Text>(value).data,'50/100');
        expect(language=='ar'?number.left:number.right,closeTo(language=='ar'?anchor.left:anchor.right,.1));
        expect(language=='ar'?name.left-number.right:number.left-name.right,greaterThanOrEqualTo(8));
      }
      tester.view.physicalSize=const Size(560,400);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      for(int i=0;i<6;i++){
        final row=find.byKey(ValueKey('windows-auto-single-score-row-$i'));
        final value=find.byKey(ValueKey('windows-auto-single-score-value-$i'));
        final label=find.byKey(ValueKey('windows-auto-single-score-label-$i'));
        await tester.ensureVisible(row);await tester.pumpAndSettle();
        expect(tester.widget<Text>(value).data,'50/100');
        final bounds=tester.getRect(row);
        expect(bounds.contains(tester.getRect(value).center)&&bounds.contains(tester.getRect(label).center),isTrue);
        expect(tester.takeException(),isNull);
      }
      await tap(singleClose);
      expect(single,findsNothing);
      expect(last,singleBefore);expect(renders,singleRenders);expect(scoreCalls,singleScores);
      tester.view.physicalSize=const Size(1440,900);tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      // Inspect the inline score and change rail, separate from the
      // single-score dialog and the A/B form. It reflows within its own width.
      final inlineBefore=Map.of(last),inlineRenders=renders,inlineScores=scoreCalls;
      final inspect=find.byKey(const ValueKey('windows-auto-details-toggle'));
      await tap(inspect);
      Finder detail(String part,String id)=>find.byKey(ValueKey('windows-auto-detail-$part-$id'));
      expect(detail('value','quality'),findsOneWidget);
      final scoreEdge=tester.getRect(detail('value','score-0'));
      for(int i=0;i<6;i++){
        final label=tester.getRect(detail('label','score-$i'));
        final number=tester.getRect(detail('value','score-$i'));
        expect(tester.widget<Text>(detail('value','score-$i')).data,'50/100');
        expect(language=='ar'?number.left:number.right,
          closeTo(language=='ar'?scoreEdge.left:scoreEdge.right,.5));
        expect(language=='ar'?label.left-number.right:number.left-label.right,greaterThanOrEqualTo(8));
      }
      final changeRows=find.byWidgetPredicate((w)=>w.key is ValueKey<String>&&
        (w.key as ValueKey<String>).value.startsWith('windows-auto-detail-row-change-'));
      if(changeRows.evaluate().isEmpty)expect(find.text(app.tr('Current edit')),findsWidgets);
      else{
        expect(find.text(app.tr('Adjustments')),findsWidgets);
        for(final row in changeRows.evaluate()){
          final id=(row.widget.key as ValueKey<String>).value.substring('windows-auto-detail-row-'.length);
          expect(tester.widget<Text>(detail('value',id)).data,contains(' → '));
        }
      }
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      for(int i=0;i<6;i++){
        final row=detail('row','score-$i'),label=detail('label','score-$i'),number=detail('value','score-$i');
        await tester.ensureVisible(row);await tester.pumpAndSettle();
        expect(tester.widget<Text>(number).data,'50/100');
        expect(tester.getRect(number).top,greaterThanOrEqualTo(tester.getRect(label).bottom+4));
        final bounds=tester.getRect(row);
        expect(bounds.contains(tester.getRect(label).center)&&bounds.contains(tester.getRect(number).center),isTrue);
        expect(tester.takeException(),isNull);
      }
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();await tap(inspect);
      expect(detail('value','quality'),findsNothing);
      expect(last,inlineBefore);expect(renders,inlineRenders);expect(scoreCalls,inlineScores);
      if(language=='ar'){
        await tap(find.byKey(const ValueKey('windows-auto-expand-1')));
        expect(find.byKey(const ValueKey('windows-auto-side-by-side')),findsOneWidget);
        await tap(find.byKey(const ValueKey('windows-auto-pair-scores')));
        final dialog=find.byKey(const ValueKey('windows-form-dialog'));
        final a=find.byKey(const ValueKey('windows-auto-score-breakdown-A'));
        final b=find.byKey(const ValueKey('windows-auto-score-breakdown-B'));
        expect(dialog,findsOneWidget);
        expect(tester.getRect(a).top,closeTo(tester.getRect(b).top,1));
        expect(tester.getRect(a).left-tester.getRect(b).right,closeTo(8,1));
        final before=Map.of(last),count=renders,scored=scoreCalls,previewCount=previews;
        for(final slot in ['A','B'])for(int i=0;i<6;i++){
          final value=find.byKey(ValueKey('windows-auto-score-$slot-$i'));
          expect(tester.widget<Text>(value).data,'50/100');
        }
        tester.view.physicalSize=const Size(560,400);tester.platformDispatcher.textScaleFactorTestValue=2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        expect(tester.getRect(b).top-tester.getRect(a).bottom,closeTo(8,1));
        expect(tester.takeException(),isNull);
        final close=find.descendant(of:dialog,matching:find.widgetWithText(TextButton,app.tr('Close')));
        await tap(close);
        expect(dialog,findsNothing);
        final selectorA=find.byKey(const ValueKey('windows-auto-pair-selector-A'));
        final selectorB=find.byKey(const ValueKey('windows-auto-pair-selector-B'));
        expect(tester.getRect(selectorB).top-tester.getRect(selectorA).bottom,closeTo(8,1));
        expect(tester.getRect(selectorA).width,closeTo(tester.getRect(selectorB).width,1));
        await tester.ensureVisible(selectorB);await tester.pumpAndSettle();
        expect(selectorB.hitTestable(),findsOneWidget);
        expect(last,before);expect(renders,count);expect(scoreCalls,scored);expect(previews,previewCount);
        expect(tester.takeException(),isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
        return;
      }
      final firstCard=tester.getRect(cards.first),secondCard=tester.getRect(cards.at(1));
      expect(secondCard.top,firstCard.top);
      expect(secondCard.size,firstCard.size);
      expect(secondCard.left-firstCard.right,greaterThanOrEqualTo(12));
      expect(tester.takeException(),isNull);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final sortControl=find.byKey(const ValueKey('windows-auto-sort'));
      final preResize=Map.of(last),preResizeRenders=renders,preResizeScores=scoreCalls;
      for(final size in [const Size(1280,600),const Size(1120,540),const Size(960,520)]){
        tester.view.physicalSize=size;
        tester.platformDispatcher.textScaleFactorTestValue=2;
        await tester.pumpAndSettle();
        expect(tester.takeException(),isNull,reason:'Auto results at $size, 200% text ($language)');
        expect(sortControl,findsOneWidget,reason:'Desktop sorting remains available at $size');
        expect(tester.getSize(sortControl).width,greaterThanOrEqualTo(48),
          reason:'The translated sort label must leave room for the dropdown.');
        expect(sortControl.hitTestable(),findsOneWidget);
      }
      await tap(sortControl);
      await tap(find.text(app.tr('Detail')).last);
      expect(tester.widget<DropdownButton<String>>(sortControl).value,'Detail');
      tester.view.physicalSize=const Size(1440,900);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      await tap(sortControl);
      await tap(find.text(app.tr('Quality')).last);
      expect(last,preResize);expect(renders,preResizeRenders);expect(scoreCalls,preResizeScores);
      final before=Map.of(last),count=renders,scored=scoreCalls;
      Future<void> press(LogicalKeyboardKey key)async{
        await tester.sendKeyEvent(key);await tester.pumpAndSettle();
      }
      final position=find.byKey(const ValueKey('windows-auto-position'));
      String counter()=>tester.widget<Text>(position).data!;
      final total=cards.evaluate().length;
      await press(LogicalKeyboardKey.home);
      expect(counter(),'1 / $total');
      await press(LogicalKeyboardKey.arrowRight);
      expect(counter(),'2 / $total');
      await press(LogicalKeyboardKey.keyP);
      expect(counter(),'1 / $total');
      await press(LogicalKeyboardKey.keyP);
      expect(counter(),'2 / $total');
      await press(LogicalKeyboardKey.end);
      expect(counter(),'$total / $total');
      await press(LogicalKeyboardKey.digit1);
      await tap(find.byKey(const ValueKey('windows-auto-next')));
      expect(counter(),'2 / $total');
      await tap(find.byKey(const ValueKey('windows-auto-previous')));
      expect(counter(),'1 / $total');
      await press(LogicalKeyboardKey.keyD);
      expect(find.textContaining(app.tr('Neutral accuracy')),findsWidgets);
      await press(LogicalKeyboardKey.keyD);
      await tester.tap(cards.first,buttons:kSecondaryMouseButton);await tester.pumpAndSettle();
      expect(find.byType(PopupMenuItem<String>),findsWidgets);
      await press(LogicalKeyboardKey.escape);
      expect(grid,findsOneWidget);
      expect(last,before);expect(renders,count);expect(scoreCalls,scored);
      final divider=find.byKey(const ValueKey('windows-auto-divider'));
      final widthLabel=language=='nb'?'Bredde på resultater':'Results width';
      expect(find.ancestor(of:divider,matching:find.byWidgetPredicate((w)=>w is Semantics&&w.properties.label==widthLabel)),findsOneWidget);
      final width=tester.getSize(grid).width;
      await tester.drag(divider,const Offset(80,0));await tester.pumpAndSettle();
      expect(tester.getSize(grid).width,lessThan(width));
      final details=find.byKey(const ValueKey('windows-auto-details-toggle'));
      expect(tester.widget<IconButton>(details).tooltip,language=='nb'?'Se delpoeng':'Inspect scores');
      expect(find.text(language=='nb'?'Kvalitet':'Quality'),findsOneWidget);
      expect(find.text(language=='nb'?'Sorter: ':'Sort: '),findsOneWidget);
      await tap(details);
      expect(find.textContaining(app.tr('Neutral accuracy')),findsWidgets);
      await tap(details);
      expect(renders,count);expect(scoreCalls,scored);
      final sort=find.byKey(const ValueKey('windows-auto-sort'));
      tester.widget<DropdownButton<String>>(sort).onChanged!('Detail');
      await tester.pumpAndSettle();
      expect(tester.widget<DropdownButton<String>>(sort).value,'Detail');
      for(final mode in ['Smoothness','Saturation','Quality']){
        tester.widget<DropdownButton<String>>(sort).onChanged!(mode);
        await tester.pumpAndSettle();
        expect(cards.evaluate().length,greaterThan(1));
      }
      await tap(find.byKey(const ValueKey('windows-auto-score-0')));
      expect(find.text(app.tr('Colour accuracy')),findsOneWidget);
      expect(find.text(app.tr('Neutral accuracy')),findsOneWidget);
      await tap(find.widgetWithText(TextButton,app.tr('Close')));
      await tap(find.byKey(const ValueKey('windows-auto-expand-1')));
      expect(find.byKey(const ValueKey('windows-auto-side-by-side')),findsOneWidget);
      expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==91),findsOneWidget);
      expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==92),findsOneWidget);
      expect(tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>).first).value,1);
      final proofBefore=Map.of(last),proofRenders=renders,proofScores=scoreCalls,proofPreviews=previews;
      final selectorA=find.byKey(const ValueKey('windows-auto-pair-selector-A'));
      final selectorB=find.byKey(const ValueKey('windows-auto-pair-selector-B'));
      final fieldA=find.descendant(of:selectorA,matching:find.byType(DropdownButton<int>));
      final fieldB=find.descendant(of:selectorB,matching:find.byType(DropdownButton<int>));
      final valueBefore=(tester.widget<DropdownButton<int>>(fieldA).value,tester.widget<DropdownButton<int>>(fieldB).value);
      expect(tester.getRect(selectorA).top,closeTo(tester.getRect(selectorB).top,1));
      expect(tester.getRect(selectorB).left-tester.getRect(selectorA).right,closeTo(8,1));
      expect(find.descendant(of:selectorA,matching:find.byType(Tooltip)),findsWidgets);
      final oldProofs=Map.of(proofs);
      tester.view.physicalSize=const Size(560,400);tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      expect(tester.getRect(selectorB).top-tester.getRect(selectorA).bottom,closeTo(8,1));
      expect(tester.getRect(selectorA).width,closeTo(tester.getRect(selectorB).width,1));
      await tester.ensureVisible(selectorB);await tester.pumpAndSettle();
      expect(selectorB.hitTestable(),findsOneWidget);
      // Menu names wrap rather than clipping to a single line at double scale.
      await tap(selectorB);
      expect(find.byType(DropdownMenuItem<int>),findsWidgets);
      for(final item in find.byType(DropdownMenuItem<int>).evaluate()){
        final name=find.descendant(of:find.byWidget(item.widget),matching:find.byType(Text));
        for(final text in name.evaluate())expect((text.widget as Text).maxLines,isNull);
      }
      await press(LogicalKeyboardKey.escape);
      expect(tester.takeException(),isNull);
      tester.view.physicalSize=const Size(1440,900);tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      expect((tester.widget<DropdownButton<int>>(fieldA).value,tester.widget<DropdownButton<int>>(fieldB).value),valueBefore);
      expect(proofs,oldProofs);expect(last,proofBefore);expect(renders,proofRenders);
      expect(scoreCalls,proofScores);expect(previews,proofPreviews);
      await press(LogicalKeyboardKey.keyD);
      final breakdown=find.byKey(const ValueKey('windows-form-dialog'));
      final candidateA=find.byKey(const ValueKey('windows-auto-score-breakdown-A'));
      final candidateB=find.byKey(const ValueKey('windows-auto-score-breakdown-B'));
      expect(breakdown,findsOneWidget);
      expect(tester.getRect(candidateA).top,closeTo(tester.getRect(candidateB).top,1));
      expect(tester.getRect(candidateB).left-tester.getRect(candidateA).right,closeTo(8,1));
      final valueA=find.byKey(const ValueKey('windows-auto-score-A-0'));
      expect(tester.widget<Text>(valueA).data,'50/100');
      tester.view.physicalSize=const Size(560,400);tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      expect(tester.getRect(candidateB).top-tester.getRect(candidateA).bottom,closeTo(8,1));
      expect(tester.widget<Text>(valueA).data,'50/100');
      expect(tester.takeException(),isNull);
      await tap(find.descendant(of:breakdown,matching:find.widgetWithText(TextButton,app.tr('Close'))));
      expect(breakdown,findsNothing);
      tester.view.physicalSize=const Size(1440,900);tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      expect(last,proofBefore);expect(renders,proofRenders);expect(scoreCalls,proofScores);expect(previews,proofPreviews);
      debugPrint('Auto pair restored focus: ${FocusManager.instance.primaryFocus?.debugLabel}');
      await press(LogicalKeyboardKey.keyS);
      expect(tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>).last).value,1);
      await press(LogicalKeyboardKey.keyS);
      await press(LogicalKeyboardKey.keyI);
      expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip,app.tr('Ink pixels'))).selected,isTrue);
      if(language=='en')await tester.pageBack();else await tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(grid,findsOneWidget);
      expect(last,before);expect(renders,count);expect(scoreCalls,scored);
      expect(find.byKey(const ValueKey('windows-auto-status-1')),findsOneWidget);
      final pin=find.byKey(const ValueKey('windows-auto-pin-1'));
      expect(tester.widget<IconButton>(pin).tooltip,language=='nb'?'Fest forslag':'Pin candidate');
      await tap(pin);
      expect(cards.first.evaluate().single.widget.key,const ValueKey('auto-result-card-1'));
      expect(tester.widget<IconButton>(pin).tooltip,language=='nb'?'Løsne forslag':'Unpin candidate');
      tester.widget<DropdownButton<String>>(sort).onChanged!('Smoothness');
      await tester.pumpAndSettle();
      expect(cards.first.evaluate().single.widget.key,const ValueKey('auto-result-card-1'));
      await tap(find.byKey(const ValueKey('windows-auto-expand-1')));
      await tap(find.byType(BackButton));
      expect(grid,findsOneWidget);
      expect(find.text(app.tr('Auto suggestions')),findsOneWidget);
      expect(renders,count);
      expect(tester.widget<IconButton>(pin).tooltip,language=='nb'?'Løsne forslag':'Unpin candidate');
      await tap(pin);
      expect(tester.widget<IconButton>(pin).tooltip,language=='nb'?'Fest forslag':'Pin candidate');
      final applied=Map.of(last),appliedRenders=renders;
      await tap(find.text(language=='nb'?'Lag varianter ▾':'Generate variations ▾'));
      await tap(find.text(app.tr('Refine')));
      expect(find.byTooltip(app.tr('Previous suggestions')),findsOneWidget);
      expect(scoreCalls,greaterThan(scored));
      expect(last,applied);expect(renders,appliedRenders);
      await tap(find.byTooltip(app.tr('Previous suggestions')));
      tester.view.physicalSize=const Size(620,840);await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('auto-result-strip')),findsOneWidget);
      expect(last,applied);expect(renders,appliedRenders);
      expect(tester.takeException(),isNull);
      if(language=='en'){
        tester.view.physicalSize=const Size(1440,960);
        await tester.pumpAndSettle();
        expect(grid,findsOneWidget);
      }
      await tap(find.widgetWithText(FilledButton,app.tr('Apply')));
      await tester.pump(const Duration(milliseconds:100));
      await tester.pumpAndSettle();
      expect(find.text(app.tr('Auto suggestions')),findsNothing);
      expect(auto,findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
  });
}
