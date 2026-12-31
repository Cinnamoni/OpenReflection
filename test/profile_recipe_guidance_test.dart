// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

const profiles=['Default','Anime','Skipper Anime','Skipper Balanced','Skipper Ideal',
  'Skipper Refined','Skipper Stronger Fills','Neon Balance','Pastel Balance','Cel Shade',
  'People','Nature','Seascape','Manga','Golden Hour','Woodland','Blossom','Backlight',
  'Graphic Art','Art','Photos','Anime Optimized','Skipper Vivid','Skipper Smooth',
  'Grayscale','1-bit Colour'];
Map<String,dynamic> catalogue(){
  final colours=List.filled(45,'')..[0]='Off'..[18]='Portrait Soft'..[19]='Landscape'
    ..[20]='Cel Colour'..[25]='Amber Light'..[26]='Leaf Green'..[27]='Petal Pink'
    ..[28]='Shadow Detail'..[30]='Poster Colour'..[35]='Imported'..[40]='Skipper'
    ..[41]='Ideal'..[42]='Skipper Refined'..[44]='Skipper Smooth';
  return {'Profile':profiles,'Color':colours,'defaultColor':40,'derivativeBase':'Skipper Refined',
    'Dither':['Profile default','Official','Skipper Balanced','Adaptive','Adaptive ordered',
      'Skipper Stronger Fills','Neon Balance','Pastel Balance','Serpentine Jarvis',
      'Serpentine Sierra','Bayer 8 × 8','Pocket 1-bit','Grayscale Diffusion','Serpentine Floyd–Steinberg'],
    'Mono':['Profile default'],'Texture':['Off','Paper'],'Filter':['Natural','Gallery'],
    'optionShelf':'{}','languageCode':'en'};
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  setUp(()=>app.selectAppLanguage('en'));
  tearDown(()=>app.selectAppLanguage('en'));
  test('Each profile has translated guidance and reports the preview settings',(){
    final c=catalogue();
    expect(app.openingProfileChoices(c),unorderedEquals(profiles));
    expect(app.availableLanguages.length,greaterThanOrEqualTo(10));
    for(final name in profiles){
      final edit=app.openingPhotoDefaults(c,name);
      final rows=app.profileRecipeRows(c,edit);
      final d=app.catalogDetails('Profile',name)!;
      final short=app.optionDescription('Profile',name);
      expect(short,isNotEmpty);
      for(final pack in app.availableLanguages){
        for(final key in [short,d.features,d.strengths,d.bestFor,d.tradeOffs,'Profile recipe',...rows.keys]){
          expect(pack.strings[key],isNotNull,reason:'${pack.code} / $name / $key');
        }
      }
      expect(rows['Color table'],app.catalogDisplayName('Color',c['Color'][edit['Color']]));
      expect(rows['Dithering'],isNotEmpty);
      if(['Skipper Refined','Photos','Anime Optimized','Skipper Ideal'].contains(name)){
        final note=app.optionDescription('Dither','Skipper Balanced',catalog:c,edit:edit);
        final key=name=='Skipper Ideal'?'Skipper Ideal':'Skipper Refined';
        expect(note,app.tr(app.catalogDetails('Profile',key)!.features));
      }
      expect(rows['Strength'],'${edit["Strength"]}%');
      expect(rows['Saturation'],'${edit["Saturation"]}%');
      expect(rows['Contrast'],'${edit["Contrast"]}%');
      expect(rows['Filter'],name=='Art'?'Gallery':'Off');
    }
  });

  test('Each switch starts the target recipe without carrying the previous treatment',(){
    final c=catalogue();
    final fresh={for(final name in profiles)name:app.openingPhotoDefaults(c,name)};
    for(final source in profiles){
      final input={...fresh[source]!,'zoom':2,'@count':1,'@x0':17,'Texture':1,
        'Table brightness 42':9,'Exposure':4,'mix0':8};
      for(final target in profiles.where((name)=>name!=source)){
        final next=app.profileEdit(profiles.indexOf(target),c,input);
        expect(app.profileRecipeRows(c,next),app.profileRecipeRows(c,fresh[target]!),
          reason:'$source → $target');
        expect(next['zoom'],2);
        expect(next['@x0'],17);
        if(target!='Default'){
          expect(next['Exposure'],4);
          expect(next['mix0'],8);
        }
      }
    }
    final old={...fresh['Photos']!,'Filter':1,'Texture':1,'Clarity':22,'Saturation':151};
    expect(app.restoreEdit(old,app.editorDefaults(40),c),old);
    expect(app.openingPhotoDefaults(c,'Art',look:old),old);
  });

  testWidgets('Expanded recipe follows the enlarged proof without another render',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final png=onePixelPng();
    var proofs=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return catalogue();
        case 'settings':return {'hardware':'skipper','proEdit':false,'presets':'{}'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'render':return {'texture':33};
        case 'draft':return {'texture':30};
        case 'snapshot':return png;
        case 'optionPreview':
          if((call.arguments as Map)['previewWidth']==600)proofs++;
          return png;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Profile'));
    await tap(find.byTooltip('Profile options'));
    await tap(find.byKey(const ValueKey('option-choice-Profile')));
    await tester.enterText(find.byType(TextField),'Skipper Refined');
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Skipper Balanced').last);
    await tester.pump();await tester.pump(const Duration(milliseconds:350));
    await settleCatalogueProof(tester);
    await tap(find.text('Profile recipe'));
    final recipe=find.byKey(const ValueKey('profile-recipe'));
    expect(find.descendant(of:recipe,matching:find.text('Six-pigment coverage')),findsOneWidget);
    expect(proofs,1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
