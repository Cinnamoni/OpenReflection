// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

Map<String,dynamic> catalogue(){
  final colors=List<String>.filled(43,'')..[0]='Off'..[40]='Skipper'
    ..[41]='Ideal'..[42]='Skipper Refined';
  final profiles=List<String>.filled(50,'')..[0]='Default'..[3]='Anime'
    ..[44]='Skipper Ideal'..[45]='Skipper Refined'..[46]='Anime Optimized'
    ..[47]='Photos'..[48]='Grayscale'..[49]='1-bit Colour';
  return {'Profile':profiles,'Color':colors,'defaultColor':40,
    'Dither':['Profile default','Skipper Balanced','Grayscale Diffusion','1-bit Colour','Pocket 1-bit'],
    'Mono':['Profile default','Grayscale Diffusion','1-bit Colour','Pocket 1-bit'],
    'Texture':['Off'],'Filter':['Natural']};
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Retro 1-bit selects Pocket for new edits and preserves explicit saved dithers',(){
    app.selectAppLanguage('en');
    final c=catalogue();
    const profile='1-bit Colour';
    expect(app.catalogDisplayName('Profile',profile),'Retro 1-bit');
    expect(app.optionMatches('Profile',profile,'Retro 1-bit'),isTrue);
    expect(app.optionMatches('Profile',profile,profile),isTrue);
    final fresh=app.openingPhotoDefaults(c,profile);
    expect(fresh['Profile'],49);
    expect(fresh['Dither'],4);
    expect(app.catalogDisplayName('Dither',c['Dither'][4]),'Retro 1-Bit');
    final saved={...fresh,'Dither':3,'1-bit ink':4,'1-bit threshold':2,'Invert 1-bit':1};
    expect(app.openingPhotoDefaults(c,profile,look:saved),saved);
    final edit=app.profileEdit(49,c,saved);
    expect(edit['Dither'],4);
    expect(edit['1-bit ink'],4);
    expect(edit['Color'],0);
    expect(edit['PC-98'],0);
    (c['Dither'] as List).removeAt(3);
    expect(app.openingPhotoDefaults(c,profile)['Dither'],3);
  });
  test('Monochrome profiles append independent neutral recipes and persist ink selection',(){
    final c=catalogue();
    (c['Dither'] as List).remove('Pocket 1-bit'); // Exercise the legacy fallback.
    app.selectAppLanguage('en');
    expect(app.openingProfileChoices(c),containsAll(['Photos','Anime Optimized','Grayscale','1-bit Colour']));
    final base={...app.editorDefaults(40),'zoom':2,'@x0':17,'1-bit ink':4,'PC-98':1,'Strength':15};
    final gray=app.profileEdit(48,c,base),color=app.profileEdit(49,c,base);
    expect(gray['Profile'],48);expect(color['Profile'],49);
    expect(gray['Dither'],2);expect(color['Dither'],3);
    for(final edit in [gray,color]){
      expect(edit['Color'],0);expect(edit['Saturation'],0);expect(edit['Contrast'],100);
      expect(edit['Strength'],100);expect(edit['PC-98'],0);expect(edit['Sharpening'],0);
      expect(edit['zoom'],2);expect(edit['@x0'],17);
    }
    expect(color['1-bit ink'],4);
    final fresh=app.openingPhotoDefaults(c,'1-bit Colour');expect(fresh['1-bit ink'],0);
    expect(fresh['1-bit threshold'],0);expect(fresh['Invert 1-bit'],0);
    expect(app.preferredOpeningProfile({}),'Skipper Refined');
    expect(app.resetPhotoDefaults(c),app.openingPhotoDefaults(c,'Skipper Refined'));
    expect(app.openingPhotoDefaults(c,'Photos')['Profile'],47);
    expect(app.openingPhotoDefaults(c,'Anime Optimized')['Profile'],46);
    final blue={...fresh,'1-bit ink':4,'1-bit threshold':2,'Invert 1-bit':1};
    expect(app.openingPhotoDefaults(c,'1-bit Colour',look:blue),blue);
    expect(app.portableLook(blue,c)['1-bit ink'],4);
    expect(app.portableLook(blue,c)['1-bit threshold'],2);
    expect(app.portableLook(blue,c)['Invert 1-bit'],1);
    final locked=app.autoLockedDraft({...blue,'1-bit threshold':0,'Invert 1-bit':0},blue,{'Dither'});
    expect(locked['1-bit threshold'],2);expect(locked['Invert 1-bit'],1);
    expect(()=>app.portableLook({...blue,'1-bit threshold':3},c),throwsFormatException);
    expect(()=>app.portableLook({...blue,'Invert 1-bit':2},c),throwsFormatException);
    expect(app.autoLockedDraft({...blue,'1-bit ink':0},blue,{'Dither'})['1-bit ink'],4);
    expect(()=>app.portableLook({...blue,'1-bit ink':5},c),throwsFormatException);
    expect(app.restoreEdit({...blue,'1-bit ink':20},app.editorDefaults(40),c)['1-bit ink'],4);
    expect(app.binaryInkName(4),'Blue');
    expect(app.binaryThresholdName(0),'Photo');expect(app.binaryThresholdName(1),'Manga threshold');expect(app.binaryThresholdName(2),'Line art');
    final names=c['Dither'] as List;
    names.remove('1-bit Colour');
    expect(app.openingProfileChoices(c),isNot(contains('1-bit Colour')));
    expect(app.sceneRecipe('1-bit Colour',c,base),isNull);
  });
  test('Ink selection is only offered for compatible binary colour finishes',(){
    for(final method in ['1-bit Colour','Pocket 1-bit']){
      expect(app.editorOptionControls('Dither',method).values.expand((v)=>v),contains('1-bit ink'));
      expect(app.editorOptionControls('Dither',method,pc:true).values.expand((v)=>v),isNot(contains('1-bit ink')));
    }
    for(final method in ['Grayscale Diffusion','Skipper Balanced','Official']){
      expect(app.editorOptionControls('Dither',method).values.expand((v)=>v),isNot(contains('1-bit ink')));
    }
    for(final method in ['1-bit Colour','Pocket 1-bit','Grayscale Diffusion','Skipper Balanced','Official']){
      final controls=app.editorOptionControls('Dither',method).values.expand((v)=>v);
      for(final k in ['1-bit threshold','Invert 1-bit']){
        expect(controls.contains(k),method=='1-bit Colour');
        expect(app.editorOptionControls('Dither',method,pc:true).values.expand((v)=>v),isNot(contains(k)));
      }
    }
    for(final profile in ['Grayscale','1-bit Colour']){
      final d=app.catalogDetails('Profile',profile)!;
      for(final pack in app.availableLanguages){
        for(final key in [profile,'1-bit ink','1-bit threshold','Invert 1-bit','Photo','Manga threshold','Line art','Inverted',d.features,d.bestFor,d.strengths,d.tradeOffs]){
          expect(pack.strings.containsKey(key),isTrue,reason:'${pack.code}: $key');
        }
      }
    }
  });
  for(final retro in [true,false]){
  testWidgets(retro?'Retro 1-bit uses the retro finish and supports ink changes':
      '1-bit ink swatches update rendering and support undo and redo',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':
          // Exercise the original threshold and inversion controls on a binary-only host.
          final c=catalogue();
          if(!retro)(c['Dither'] as List).remove('Pocket 1-bit');
          return {...c,'optionShelf':'{}','languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'defaultProfile':'1-bit Colour'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':case 'snapshot':return png;
        case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'saveProject':return true;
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
    await tap(find.text('Fill'));
    if(retro){
      expect(last['Profile'],49);
      expect(last['Dither'],4);
      await tap(find.text('Dither'));
      await tap(find.byTooltip('Dither options'));
      expect(find.byKey(const ValueKey('binary-threshold-0')),findsNothing);
      await tap(find.byKey(const ValueKey('binary-ink-4')));
      expect(last['1-bit ink'],4);
      expect(last['Dither'],4);
      await tap(find.byKey(const ValueKey('option-done')));
      await tap(find.byTooltip('Undo'));expect(last['1-bit ink'],0);
      await tap(find.byTooltip('Redo'));expect(last['1-bit ink'],4);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      return;
    }
    expect(last['Profile'],49);expect(last['Dither'],3);expect(last['1-bit ink'],0);
    await tap(find.text('Dither'));
    await tap(find.byTooltip('Dither options'));
    for(var i=0;i<5;i++)expect(find.byKey(ValueKey('binary-ink-$i')),findsOneWidget);
    await tap(find.byKey(const ValueKey('binary-ink-4')));
    expect(last['1-bit ink'],4);expect(last['Dither'],3);
    expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('binary-ink-4'))).selected,isTrue);
    for(var i=0;i<3;i++)expect(find.byKey(ValueKey('binary-threshold-$i')),findsOneWidget);
    await tap(find.byKey(const ValueKey('binary-threshold-2')));
    expect(last['1-bit threshold'],2);
    expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('binary-threshold-2'))).selected,isTrue);
    await tap(find.byKey(const ValueKey('option-control-Invert 1-bit')));
    expect(last['Invert 1-bit'],1);expect(last['1-bit ink'],4);
    await tap(find.byKey(const ValueKey('option-done')));
    await tap(find.byTooltip('Undo'));expect(last['Invert 1-bit'],0);expect(last['1-bit threshold'],2);
    await tap(find.byTooltip('Undo'));expect(last['1-bit threshold'],0);expect(last['1-bit ink'],4);
    await tap(find.byTooltip('Undo'));expect(last['1-bit ink'],0);
    await tap(find.byTooltip('Redo'));expect(last['1-bit ink'],4);
    await tap(find.byTooltip('Redo'));expect(last['1-bit threshold'],2);
    await tap(find.byTooltip('Redo'));expect(last['Invert 1-bit'],1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  }
}
