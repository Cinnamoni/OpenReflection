// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

Map<String,dynamic> artCatalogue(){
  final profiles=List<String>.filled(51,'')..[0]='Default'..[3]='Anime'
    ..[34]='Skipper Balanced'..[44]='Skipper Ideal'..[45]='Skipper Refined'..[46]='Anime Optimized'..[47]='Photos'..[48]='Grayscale'..[49]='1-bit Colour'..[50]='Art';
  final colors=List<String>.filled(43,'')..[0]='Off'..[40]='Skipper'
    ..[41]='Ideal'..[42]='Skipper Refined';
  return {'Profile':profiles,'Color':colors,
    'Dither':['Profile default','Skipper Balanced','Official','Atkinson'],
    'Mono':['Profile default'],'Texture':['Off','Canvas'],
    'Filter':['Natural','Vivid','Amber','Cool','Pastel','Noir','Sepia','Pop','Twilight','Ink','Gallery'],
    'defaultColor':40,'optionShelf':'{}'};
}

const artSettings={'Profile':50,'Color':42,'Dither':2,'Filter':10,'Texture':0,
  'PC-98':0,'Table brightness 42':0,'Saturation':100,'Contrast':100,'Brightness':0,
  'Clarity':0,'Strength':100,'Smart strength':0,'Edge damping':0,'Edges':0,
  'Sharpening':0,'Sharpness':0,'Adaptive sharpening':0};

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Skipper Smooth selects the smooth table and explicit serpentine pass',(){
    final c=artCatalogue();
    c['Profile']=[...(c['Profile'] as List),'Skipper Vivid','Skipper Toned','Skipper Smooth'];
    c['Color']=[...(c['Color'] as List),'Skipper Toned','Skipper Smooth'];
    c['Dither']=[...(c['Dither'] as List),'Serpentine Floyd–Steinberg'];
    final smooth=app.sceneRecipe('Skipper Smooth',c,{'PC-98':1,'Strength':40,'Filter':10})!;
    expect(app.openingProfileChoices(c),contains('Skipper Smooth'));
    expect(app.openingPhotoDefaults(c,'Skipper Smooth')['Color'],44);
    expect(smooth['Profile'],53);
    expect(smooth['Color'],44);
    expect(smooth['Dither'],4);
    expect(smooth['Strength'],100);
    expect(smooth['PC-98'],0);
    expect(smooth['Filter'],0);
    for(final pro in [false,true]){
      expect(app.catalogOptionIds('Profile',c['Profile'],pro:pro),contains(53));
      expect(app.catalogOptionIds('Color',c['Color'],pro:pro),contains(44));
    }
    c['Color']=['Off'];
    expect(app.openingProfileChoices(c),isNot(contains('Skipper Smooth')));
  });

  test('Skipper Toned selects the toned table and explicit serpentine pass',(){
    final c=artCatalogue();
    c['Profile']=[...(c['Profile'] as List),'Skipper Vivid','Skipper Toned'];
    c['Color']=[...(c['Color'] as List),'Skipper Toned'];
    c['Dither']=[...(c['Dither'] as List),'Serpentine Floyd–Steinberg'];
    final toned=app.sceneRecipe('Skipper Toned',c,{'PC-98':1,'Strength':40,'Filter':10})!;
    expect(app.openingProfileChoices(c),contains('Skipper Toned'));
    expect(app.openingPhotoDefaults(c,'Skipper Toned')['Color'],43);
    expect(toned['Profile'],52);
    expect(toned['Color'],43);
    expect(toned['Dither'],4);
    expect(toned['Strength'],100);
    expect(toned['PC-98'],0);
    expect(toned['Filter'],0);
    for(final pro in [false,true]){
      expect(app.catalogOptionIds('Profile',c['Profile'],pro:pro),contains(52));
      expect(app.catalogOptionIds('Color',c['Color'],pro:pro),contains(43));
    }
    c['Color']=['Off'];
    expect(app.openingProfileChoices(c),isNot(contains('Skipper Toned')));
  });

  test('Skipper Vivid matches Quality with calibrated Floyd–Steinberg',(){
    final c=artCatalogue();
    c['Profile']=[...(c['Profile'] as List),'Skipper Vivid'];
    final base=app.editorDefaults(40);
    final quality=app.sceneRecipe('Skipper Ideal',c,base)!;
    final vivid=app.sceneRecipe('Skipper Vivid',c,base)!;
    expect(vivid,{...quality,'Profile':51,'Dither':2});
    expect(vivid['Color'],41);
    expect(app.openingProfileChoices(c),contains('Skipper Vivid'));
    for(final pro in [false,true]){
      expect(app.catalogOptionIds('Profile',c['Profile'],pro:pro),contains(51));
    }
  });
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Art resolves a museum recipe without moving existing IDs or the opening default',(){
    final c=artCatalogue();
    final base=app.editorDefaults(40);
    final edited={...base,'rotation':90,'zoom':1.8,'x':27,'y':-15,'fill':1,
      'Color':41,'Dither':3,'Filter':5,'Texture':1,'PC-98':1,'Saturation':140,
      'Contrast':115,'Brightness':12,'Clarity':25,'Strength':40,'Smart strength':1,
      'Edge damping':1,'Edges':90,'Sharpening':1,'Sharpness':60,'Adaptive sharpening':50,
      'Table brightness 42':-9,'@count':1,'@brightness':8};
    final art=app.profileEdit(50,c,edited);
    for(final e in artSettings.entries)expect(art[e.key],e.value,reason:e.key);
    for(final key in ['rotation','zoom','x','y','fill','@count','@brightness'])
      expect(art[key],edited[key],reason:'Keep deliberate framing and local edits');
    expect(edited['Filter'],5);
    expect(app.restoreEdit(art,base,c),art);
    expect(app.migrateLook(art,c),art);
    expect(app.openingPhotoDefaults(c,'Art'),app.profileEdit(50,c,base));
    expect(app.openingProfileChoices(c),contains('Art'));
    expect(app.preferredOpeningProfile({}),'Skipper Refined');
    expect(app.openingPhotoDefaults(c,'Skipper Refined')['Profile'],45);
    expect(app.catalogOptionIds('Profile',c['Profile']),contains(50));
    expect(app.catalogOptionIds('Profile',c['Profile'],pro:false),[45,44,47,46,48,49,50]);
    expect(app.optionName('Profile','Art',false),'Art');
    expect(app.catalogDetails('Profile','Art')!.features,contains('calibrated serpentine Floyd–Steinberg'));
    expect(app.skipperAutoDrafts(c,base).any((d)=>d['Profile']==50),isFalse,
      reason:'A creative look is opt-in, not a new unsolicited Auto candidate');
    c['Filter']=['Natural'];
    expect(app.openingProfileChoices(c),isNot(contains('Art')));
    expect(app.openingPhotoDefaults(c,'Art')['Profile'],45);
  });
  for(final pro in [false,true])testWidgets('Art is selectable, previews the actual recipe and keeps framing (Pro Edit=$pro)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final c=artCatalogue(),png=onePixelPng();
    Map last={};
    final previews=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return c;
        case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':pro,'languageCode':'en'};
        case 'setting':case 'saveProject':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'snapshot':case 'inkProof':return png;
        case 'optionPreview':previews.add(Map.of(call.arguments as Map));return png;
        case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
        case 'draft':return {'texture':300};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.hitTestable(),findsWidgets);
      await tester.tap(f.hitTestable().last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    await tap(find.text('Fill'));
    expect(last['Profile'],45);
    final original=Map.of(last);
    await tap(find.text(pro?'Looks':'Profile'));
    await tap(find.byTooltip(pro?'Looks options':'Profile options'));
    await tap(find.byKey(const ValueKey('option-choice-Profile')));
    await tester.enterText(find.byType(TextField),'Art');await tester.pumpAndSettle();
    final art=find.text('Art');
    expect(art.hitTestable(),findsWidgets);
    await tap(art);
    for(final e in artSettings.entries)expect(last[e.key],e.value,reason:e.key);
    for(final key in ['rotation','zoom','x','y','fill'])expect(last[key],original[key]);
    final candidate=previews.lastWhere((p)=>p['Profile']==50);
    for(final e in artSettings.entries)expect(candidate[e.key],e.value,reason:'Preview matches final: ${e.key}');
    await tap(find.byKey(const ValueKey('option-done')));
    await tap(find.byTooltip('Undo'));expect(last,original);
    await tap(find.byTooltip('Redo'));expect(last['Profile'],50);expect(last['Dither'],2);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
