// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show SemanticsAction, SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  for(final code in ['en','ar'])testWidgets(
      'Android Mixer names each actual adjustment at normal and enlarged text ($code)',(tester)async{
    tester.view.physicalSize=const Size(393,851);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(()=>app.selectAppLanguage('en'));
    final png=onePixelPng();
    final calls=<String>[];
    final warnings=<bool>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'catalog':return {'languageCode':code,'optionShelf':'{}',
          'Profile':['Default','Anime','Manga','People','Cel Shade'],
          'defaultColor':1,'Color':['Off','Skipper','Amber Light'],
          'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'full':[4]};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,
          'languageCode':code,'animationMode':'Off'};
        case 'setting':case 'saveProject':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':
          if(call.arguments['previewChannel']=='mixer')warnings.add(call.arguments['gamutWarning']==true);
          return png;
        case 'snapshot':case 'inkProof':return png;
        case 'sampleHue':return 3;
        case 'render':return {'texture':1200,'width':1200,'resize':'cached','prepared':true,
          'processing':10,'display':1,'thumb':png};
        case 'draft':return {'texture':300,'width':300,'resize':'cached','prepared':true,
          'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    await tap(find.text(app.tr('Choose photo')));
    await tap(find.text(app.tr('Color')));
    await tap(find.byTooltip('${app.tr('Color')} options'));
    final panel=find.byKey(const ValueKey('option-panel-Color'));
    for(final label in ['Advanced colour','Mixer']){
      final target=find.text(app.tr(label));
      if(target.hitTestable().evaluate().isEmpty)await tester.scrollUntilVisible(target,180,
        scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
      await tap(target);
    }
    expect(find.widgetWithText(AppBar,app.tr('Mixer')),findsOneWidget);
    await tester.pump(const Duration(seconds:1));await tester.pumpAndSettle();
    expect(warnings,isNotEmpty);
    List<String> proofCalls()=>calls.where((method)=>
      ['optionPreview','draft','render','saveProject','refreshProof','setting'].contains(method)).toList();
    final stable=proofCalls();
    final semantics=tester.ensureSemantics();
    final toggle=find.byKey(const ValueKey('android-mixer-gamut'));
    Future<void> checkControls()async{
      for(final (axis,name) in ['Hue','Saturation','Luminance'].indexed){
        final control=find.byKey(ValueKey('android-mixer-axis-$axis'));
        await tester.ensureVisible(control);await tester.pumpAndSettle();
        final slider=find.descendant(of:control,matching:find.byType(Slider));
        expect(slider.hitTestable(),findsOneWidget);
        final widget=tester.widget<Slider>(slider);
        expect(widget.min,axis==0?-60:-100);
        expect(widget.max,axis==0?60:100);
        final data=tester.getSemantics(control).getSemanticsData();
        expect(data.label,app.tr(name));
        expect(data.value,"${widget.value.round()}${axis==0?'°':''}");
        expect(data.hasAction(SemanticsAction.increase),isTrue);
        expect(data.hasAction(SemanticsAction.decrease),isTrue);
        expect(data.increasedValue,isNot(data.value));
        expect(data.decreasedValue,isNot(data.value));
        expect(tester.getSize(slider).width,greaterThan(120));
      }
      await tester.ensureVisible(toggle);await tester.pumpAndSettle();
      final data=tester.getSemantics(toggle).getSemanticsData();
      expect(data.label,app.tr('Gamut'));
      expect(data.hasFlag(SemanticsFlag.hasToggledState),isTrue);
      expect(data.hasFlag(SemanticsFlag.isToggled),isFalse);
      expect(data.hasAction(SemanticsAction.tap),isTrue);
      expect(Directionality.of(tester.element(toggle)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
      expect(tester.takeException(),isNull);
    }
    try{
      await checkControls();
      tester.view.physicalSize=const Size(320,780);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      await checkControls();
      tester.view.physicalSize=const Size(393,851);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      await checkControls();
      expect(proofCalls(),stable);
      // The named Switch still drives just the established proof-only
      // Gamut warning, never a recipe save or full render.
      final before=warnings.length;
      await tester.tap(find.descendant(of:toggle,matching:find.byType(Switch)));
      await tester.pump(const Duration(milliseconds:120));await tester.pumpAndSettle();
      expect(warnings.length,before+1);
      expect(warnings.last,isTrue);
      expect(tester.getSemantics(toggle).getSemanticsData().hasFlag(SemanticsFlag.isToggled),isTrue);
      expect(proofCalls().where((m)=>m!='optionPreview'),stable.where((m)=>m!='optionPreview'));
      expect(tester.takeException(),isNull);
    }finally{semantics.dispose();}
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
