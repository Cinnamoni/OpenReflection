// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

Map<String,dynamic> catalogue(){
  final colours=List<String>.filled(43,'')
    ..[0]='Off'..[40]='Skipper'..[41]='Ideal'..[42]='Skipper Refined';
  final profiles=List<String>.filled(47,'')
    ..[0]='Default'..[3]='Anime'..[34]='Skipper Balanced'
    ..[44]='Skipper Ideal'..[45]='Skipper Refined'..[46]='Anime Optimized';
  return {'Profile':profiles,'Color':colours,
    'Dither':['Profile default','Official','Skipper Balanced','Atkinson'],
    'defaultColor':40,'Texture':['Off'],'Filter':['Natural'],'Mono':['Profile default']};
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Anime is independent from Anime Classic and existing Skipper presets',(){
    final c=catalogue();
    app.selectAppLanguage('en');
    expect(app.catalogDisplayName('Profile','Anime Optimized'),'Anime');
    expect(app.catalogDisplayName('Profile','Anime'),'Anime Classic');
    app.selectAppLanguage('ja');
    expect(app.catalogDisplayName('Looks','Anime'),'Anime');
    app.selectAppLanguage('en');
    expect(app.collectionFor('Profile','Anime Optimized'),'Illustration');
    expect(app.openingProfileChoices(c),containsAll(['Anime Optimized','Anime','Skipper Refined','Skipper Ideal']));
    final base={...app.editorDefaults(40),'zoom':2,'@x0':17,'Strength':40,
      'PC-98':1,'Sharpening':1,'Sharpness':55,'Ideal softening':60,'Edge damping':1,
      'Table brightness 42':9};
    final edit=app.profileEdit(46,c,base);
    expect(edit['Profile'],46);
    expect(edit['Color'],42);
    expect(edit['Dither'],2);
    expect(edit['Saturation'],105);
    expect(edit['Contrast'],104);
    expect(edit['Clarity'],6);
    expect(edit['Brightness'],0);
    expect(edit['Strength'],100);
    for(final k in ['PC-98','Smart strength','Edge damping','Sharpening','Sharpness',
      'Adaptive sharpening','Ideal softening','Table brightness 42']){
      expect(edit[k],0,reason:k);
    }
    expect(edit['zoom'],2);
    expect(edit['@x0'],17);
    expect(base['Strength'],40);
    expect(base['Profile'],0);
    expect(app.sceneRecipe('Anime',c,base),isNull);
    final saved=app.openingPhotoDefaults(c,'Anime Optimized');
    expect(saved,app.profileEdit(46,c,app.editorDefaults(40)));
    expect(app.openingPhotoDefaults(c,'Anime')['Dither'],0);
    expect(app.preferredOpeningProfile({'defaultProfile':'Anime Optimized'}),'Anime Optimized');
    expect(app.preferredOpeningProfile({}),'Skipper Refined');
    final adjusted={...saved,'Dither':3,'Brightness':5};
    expect(app.openingPhotoDefaults(c,'Anime Optimized',look:adjusted),adjusted);
    expect(app.resetPhotoDefaults(c),app.openingPhotoDefaults(c,'Skipper Refined'));
  });
  test('Profile is offered only when its LUT and finish exist; translated guidance is complete',(){
    final c=catalogue();
    final detail=app.catalogDetails('Profile','Anime Optimized')!;
    for(final pack in app.availableLanguages){
      for(final key in ['Anime','Fine-grain colour and clean outlines for anime artwork.',
        detail.features,detail.bestFor,detail.strengths,detail.tradeOffs]){
        expect(pack.strings.containsKey(key),isTrue,reason:'${pack.code}: $key');
      }
    }
    (c['Color'] as List)[42]='';
    expect(app.openingProfileChoices(c),isNot(contains('Anime Optimized')));
    expect(app.sceneRecipe('Anime Optimized',c,app.editorDefaults(40)),isNull);
    (c['Color'] as List)[42]='Skipper Refined';
    c['Dither']=['Profile default'];
    expect(app.openingProfileChoices(c),isNot(contains('Anime Optimized')));
  });
}
