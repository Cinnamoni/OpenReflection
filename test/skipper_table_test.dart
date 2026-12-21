// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart';

void main(){
  test('Skipper has a stable independent colour ID and neutral brightness',(){
    final colours=List<String>.filled(41,'');
    colours[0]='Off';colours[1]='Standard';colours[35]='Imported';
    colours[39]='My Frame';colours[40]='Skipper';
    final catalog={
      'Color':colours,'Profile':['Default'],'Dither':['Profile default'],
      'Texture':['Off'],'Filter':['Off'],
    };
    final key=tableBrightnessKey(40);
    expect(tableLevels[key],[-15,15,0]);
    final base=editorDefaults(1);
    final restored=restoreEdit({'Color':40,key:9},base,catalog);
    expect(restored['Color'],40);
    expect(restored[key],9);
    expect(restored[tableBrightnessKey(35)],0);
    expect(migrateLook({'Color':40},catalog)['Color'],40);
    expect(migrateLook({'Color':39},catalog)['Color'],39);
    expect(migrateLook({'Color':35},catalog)['Color'],35);
  });

  test('Skipper Anime uses the refined Adaptive renderer settings',(){
    final colours=List<String>.filled(41,'');
    colours[0]='Off';colours[1]='Standard';colours[35]='Imported';colours[40]='Skipper';
    final catalog=<String,dynamic>{
      'Color':colours,'Profile':['Default','Anime','Skipper Anime'],
      'Dither':['Profile default','Adaptive ordered','Adaptive'],
    };
    final base=editorDefaults(0)..addAll({
      'Profile':1,'zoom':2,'@x0':17,'PC-98':1,'Strength':50,'Smart strength':1,
    });
    final edit=sceneRecipe('Skipper Anime',catalog,base)!;
    expect(edit['Profile'],2);
    expect(edit['Color'],40);
    expect(edit['Dither'],2);
    expect(edit['PC-98'],0);
    expect(edit['Strength'],100);
    expect(edit['Smart strength'],0);
    expect(edit['zoom'],2);
    expect(edit['@x0'],17);
    expect(base['Color'],0);
    expect(base['Profile'],1);
    expect(sceneRecipe('Anime',catalog,base),isNull);

    final withImported={...base,'Color':35};
    expect(sceneRecipe('Skipper Anime',catalog,withImported)!['Color'],40);
    catalog['animeCameraImport']=true;
    expect(sceneRecipe('Skipper Anime',catalog,withImported)!['Color'],35);
    expect(sceneRecipe('Skipper Anime',catalog,base)!['Color'],40);
    colours[35]='';
    expect(sceneRecipe('Skipper Anime',catalog,withImported)!['Color'],40);
    catalog['Dither']=['Profile default','Adaptive ordered'];
    expect(sceneRecipe('Skipper Anime',catalog,base),isNull);
  });
}
