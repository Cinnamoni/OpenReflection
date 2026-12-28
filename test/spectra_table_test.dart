// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart';

void main(){
  test('Ideal and Refined shortcuts preserve Balanced controls and stable LUT IDs',(){
    final colors=List<String>.filled(43,'');
    colors[0]='Off';colors[35]='Imported';colors[40]='Skipper';
    colors[41]='Ideal';colors[42]='Skipper Refined';
    final catalog=<String,dynamic>{
      'Color':colors,'Profile':['Default','Anime','Skipper Balanced','Skipper Ideal','Skipper Refined'],
      'Dither':['Profile default','Skipper Balanced','Official'],
      'defaultColor':40,'animeCameraImport':true,'Texture':['Off'],'Filter':['Off'],
    };
    final base=editorDefaults(40)..addAll({'zoom':2,'Strength':45,'PC-98':1,
      'Smart strength':1,'Sharpening':1,'Edge damping':1,'Sharpness':50,'Adaptive sharpening':50});
    final balanced=sceneRecipe('Skipper Balanced',catalog,base)!;
    for(final (name,id,table) in [('Skipper Ideal',3,41),('Skipper Refined',4,42)]){
      final settings=sceneRecipe(name,catalog,base)!;
      expect(settings,{...balanced,'Profile':id,'Color':table});
      expect(sceneRecipe(name,catalog,{...base,'Color':35})!['Color'],table);
      expect(openingPhotoDefaults(catalog,name),
        {...resetPhotoDefaults(catalog),'Profile':id,'Color':table});
      expect(restoreEdit(migrateLook(settings,catalog),editorDefaults(40),catalog)['Color'],table);
    }
    expect(openingProfileChoices(catalog),['Default','Anime','Skipper Balanced','Skipper Ideal','Skipper Refined']);
    expect(preferredOpeningProfile({}),'Skipper Refined');
    expect(preferredOpeningProfile({'defaultProfile':'Skipper Balanced'}),'Skipper Balanced');
    expect(resetPhotoDefaults(catalog)['Color'],42);
    expect(skipperAutoDrafts(catalog,base).every((e)=>e['Color']==40),isTrue);
    colors[41]='';
    expect(openingProfileChoices(catalog),isNot(contains('Skipper Ideal')));
    expect(openingPhotoDefaults(catalog,'Skipper Ideal'),resetPhotoDefaults(catalog));
  });
  test('Experimental tables keep independent IDs and brightness on restore',(){
    final colours=List<String>.filled(43,'');
    colours[0]='Off';
    colours[40]='Skipper';
    colours[41]='Ideal';
    colours[42]='Skipper Refined';
    final catalog={
      'Color':colours,'Profile':['Default'],'Dither':['Profile default'],
      'Texture':['Off'],'Filter':['Off'],
    };
    expect(catalogOptionIds('Color',colours),[0,40,41,42]);
    for(final id in [41,42]){
      final key=tableBrightnessKey(id);
      final saved={'Color':id,key:8};
      final edit=restoreEdit(migrateLook(saved,catalog),editorDefaults(40),catalog);
      expect(edit['Color'],id);
      expect(edit[key],8);
      expect(edit[tableBrightnessKey(40)],0);
      expect(collectionFor('Color',colours[id]),'Experimental');
    }
  });
}
