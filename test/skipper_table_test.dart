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

  test('The Skipper shortcuts select their renderer and reproduce lab controls',(){
    final colours=List<String>.filled(41,'');
    colours[0]='Off';colours[35]='Imported';colours[40]='Skipper';
    const names=['Skipper Balanced','Skipper Stronger Fills','Skipper Night Portrait'];
    final catalog=<String,dynamic>{
      'Color':colours,'Profile':['Default','Skipper Anime',...names],
      'Dither':['Profile default','Adaptive','ErrorDiffusion Approx',...names.take(2),names.last],
      'animeCameraImport':true,
    };
    final base=editorDefaults(35)..addAll({
      'zoom':2,'@x0':19,'PC-98':1,'Strength':60,'Smart strength':1,
      'Edge damping':1,'Sharpening':1,'Sharpness':50,'Adaptive sharpening':50,
    });
    for(var i=0;i<names.length;i++){
      final edit=sceneRecipe(names[i],catalog,base)!;
      expect(edit['Profile'],i+2);
      expect(edit['Dither'],[3,4,5][i]);
      expect(edit['Color'],35);
      expect(edit['Strength'],100);
      for(final k in ['PC-98','Smart strength','Edge damping','Sharpening','Sharpness','Adaptive sharpening']){
        expect(edit[k],0,reason:k);
      }
      expect(edit['zoom'],2);
      expect(edit['@x0'],19);
      expect(sceneRecipe(names[i],catalog,{...base,'Color':0})!['Color'],40);
    }
    expect(base['Strength'],60);
    expect(sceneRecipe('Skipper Anime',catalog,base)!['Sharpening'],1);
    catalog['animeCameraImport']=false;
    expect(sceneRecipe(names.first,catalog,base)!['Color'],40);
  });
  test('Violet recipes are opt-in and select distinct stable dithers',(){
    const names=['Violet Fidelity','Neon Balance','Neon Pop'];
    final catalog=<String,dynamic>{
      'Color':['Off','Standard','Skipper','Imported'],
      'Profile':['Default','Anime','Skipper Balanced','Skipper Stronger Fills',
        '','Skipper Night Portrait',...names],
      'Dither':['Profile default','Official','Skipper Balanced','Skipper Stronger Fills',
        'ErrorDiffusion Approx','Skipper Night Portrait',...names],
      'animeCameraImport':true,
    };
    final base=editorDefaults(3)..addAll({'zoom':2,'@x0':17,'Strength':50,'Sharpening':1,'PC-98':1});
    for(var i=0;i<names.length;i++){
      final edit=sceneRecipe(names[i],catalog,base)!;
      expect(edit['Profile'],6+i);
      expect(edit['Dither'],6+i);
      expect(edit['Color'],3);
      expect(edit['Strength'],100);
      for(final k in ['PC-98','Smart strength','Edge damping','Sharpening','Sharpness','Adaptive sharpening']){
        expect(edit[k],0,reason:k);
      }
      expect(edit['zoom'],2);
      expect(edit['@x0'],17);
      expect(sceneRecipe(names[i],catalog,{...base,'Color':0})!['Color'],2);
    }
    expect(skipperAutoDrafts(catalog,base).map((e)=>e['Dither']),[2,3,1]);
    expect(base['Strength'],50);
  });
  test('Pastel recipes select their stable modes and remain opt-in',(){
    const names=['Pastel Fidelity','Pastel Balance','Pastel Silk'];
    final catalog=<String,dynamic>{
      'Color':['Off','Standard','Skipper','Imported'],
      'Profile':['Default','Anime','Skipper Balanced','Skipper Stronger Fills',
        '','Skipper Night Portrait','Violet Fidelity','Neon Balance','Neon Pop',...names],
      'Dither':['Profile default','Official','Skipper Balanced','Skipper Stronger Fills',
        'ErrorDiffusion Approx','Skipper Night Portrait','Violet Fidelity','Neon Balance','Neon Pop',...names],
      'animeCameraImport':true,
    };
    final base=editorDefaults(3)..addAll({'zoom':2,'@x0':17,'Strength':50,'Sharpening':1,'PC-98':1});
    for(var i=0;i<names.length;i++){
      final edit=sceneRecipe(names[i],catalog,base)!;
      expect(edit['Profile'],9+i);
      expect(edit['Dither'],9+i);
      expect(edit['Color'],3);
      expect(edit['Strength'],100);
      for(final k in ['PC-98','Smart strength','Edge damping','Sharpening','Sharpness','Adaptive sharpening']){
        expect(edit[k],0,reason:k);
      }
      expect(edit['zoom'],2);
      expect(edit['@x0'],17);
      expect(sceneRecipe(names[i],catalog,{...base,'Color':0})!['Color'],2);
    }
    expect(skipperAutoDrafts(catalog,base).map((e)=>e['Dither']),[2,3,1]);
    expect(base['Strength'],50);
  });
  test('Only consolidated Neon and Pastel appear for new selections',(){
    const names=['Default','Skipper Balanced','Violet Fidelity','Neon Balance','Neon Pop',
      'Pastel Fidelity','Pastel Balance','Pastel Silk','City Lights'];
    final catalog={'Color':['Off','Skipper'],'Profile':names,'Dither':names,'defaultColor':1};
    expect(openingProfileChoices(catalog),['Default','Skipper Balanced','Neon Balance','Pastel Balance']);
    expect(catalogOptionIds('Dither',names),[0,1,3,6,8]);
    expect(preferredOpeningProfile({'defaultProfile':'Violet Fidelity'}),'Neon Balance');
    expect(effectiveOpeningProfile(catalog,'Pastel Silk'),'Pastel Balance');
    expect(migrateLook({'Profile':2,'Dither':2},catalog),{'Profile':2,'Dither':2});
  });
  test('Night Portrait is consolidated into Balanced without losing saved edits',(){
    const names=['Default','Skipper Balanced','Skipper Night Portrait','Neon Balance','Pastel Balance'];
    final catalog={'Color':['Off','Skipper'],'Profile':names,'Dither':names,'defaultColor':1,
      'Texture':['Off'],'Filter':['Off']};
    expect(openingProfileChoices(catalog),['Default','Skipper Balanced','Neon Balance','Pastel Balance']);
    expect(catalogOptionIds('Dither',names),[0,1,3,4]);
    expect(preferredOpeningProfile({'defaultProfile':'Skipper Night Portrait'}),'Skipper Balanced');
    expect(effectiveOpeningProfile(catalog,'Skipper Night Portrait'),'Skipper Balanced');
    final saved={'Profile':2,'Dither':2,'Color':1,'Brightness':7,'zoom':2};
    expect(migrateLook(saved,catalog),{...saved,'Profile':1,'Dither':1});
    final restored=restoreEdit(saved,editorDefaults(1),catalog);
    expect(restored['Profile'],1);
    expect(restored['Dither'],1);
    expect(restored['Brightness'],7);
    expect(restored['zoom'],2);
  });
}
