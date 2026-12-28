// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

Map<String,dynamic> catalogue(){
  final colours=List<String>.filled(43,'')..[0]='Off'..[40]='Skipper'
    ..[41]='Ideal'..[42]='Skipper Refined';
  final profiles=List<String>.filled(48,'')..[0]='Default'..[3]='Anime'
    ..[4]='People'..[34]='Skipper Balanced'..[44]='Skipper Ideal'
    ..[45]='Skipper Refined'..[46]='Anime Optimized'..[47]='Photos';
  return {'Profile':profiles,'Color':colours,
    'Dither':['Profile default','Official','Skipper Balanced','Atkinson'],
    'Texture':['Off'],'Filter':['Natural'],'Mono':['Profile default'],'defaultColor':40};
}
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async{await app.loadLanguagePacks();});
  test('Photos is a complete, independent, selectable photographic recipe',(){
    final c=catalogue();
    app.selectAppLanguage('en');
    expect(app.catalogDisplayName('Profile','Photos'),'Photos');
    expect(app.collectionFor('Profile','Photos'),'Photography');
    expect(app.openingProfileChoices(c),containsAll(['Photos','Anime Optimized','Anime','People','Skipper Refined']));
    final base={...app.editorDefaults(40),'zoom':2,'@x0':17,'Strength':40,
      'PC-98':1,'Sharpness':55,'Ideal softening':60,'Edge damping':1,'Table brightness 42':9};
    final edit=app.profileEdit(47,c,base);
    expect(edit['Profile'],47);expect(edit['Color'],42);expect(edit['Dither'],2);
    expect(edit['Saturation'],105);expect(edit['Contrast'],104);
    expect(edit['Clarity'],8);expect(edit['Brightness'],0);expect(edit['Strength'],100);
    expect(edit['Sharpening'],1);expect(edit['Sharpness'],8);
    for(final k in ['PC-98','Smart strength','Edge damping',
      'Adaptive sharpening','Ideal softening','Table brightness 42']){expect(edit[k],0,reason:k);}
    expect(edit['zoom'],2);expect(edit['@x0'],17);
    expect(base['Strength'],40);
    expect(app.openingPhotoDefaults(c,'Photos'),app.profileEdit(47,c,app.editorDefaults(40)));
    expect(app.preferredOpeningProfile({'defaultProfile':'Photos'}),'Photos');
    expect(app.preferredOpeningProfile({}),'Skipper Refined');
    expect(app.resetPhotoDefaults(c),app.openingPhotoDefaults(c,'Skipper Refined'));
    final adjusted={...app.openingPhotoDefaults(c,'Photos'),'Dither':3,'Brightness':5};
    expect(app.openingPhotoDefaults(c,'Photos',look:adjusted),adjusted);
    expect(app.openingPhotoDefaults(c,'Anime Optimized')['Profile'],46);
    expect(app.openingPhotoDefaults(c,'Anime')['Profile'],3);
  });
  test('Photos fails closed when unavailable and has nine-language guidance',(){
    final c=catalogue();
    final d=app.catalogDetails('Profile','Photos')!;
    for(final pack in app.availableLanguages){
      for(final key in ['Photos','Natural colour and fine texture for real photographs.',
        d.features,d.bestFor,d.strengths,d.tradeOffs]){
        expect(pack.strings.containsKey(key),isTrue,reason:'${pack.code}: $key');
      }
    }
    (c['Color'] as List)[42]='';
    expect(app.openingProfileChoices(c),isNot(contains('Photos')));
    expect(app.sceneRecipe('Photos',c,app.editorDefaults(40)),isNull);
    (c['Color'] as List)[42]='Skipper Refined';
    c['Dither']=['Profile default'];
    expect(app.openingProfileChoices(c),isNot(contains('Photos')));
  });
}
