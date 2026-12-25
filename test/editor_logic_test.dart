import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  test('random Adjust variants stay in range and preserve the original selection',(){
    final base=app.editorDefaults(1)..addAll({'Brightness':60,'Contrast':40,'Strength':85,
      '@count':1,'@tool':0,'@x0':123,'@y0':70,'@brightness':12,'@contrast':0,
      '@saturation':0,'@radius':100,'@feather':70});
    final saved={...base};
    final random=math.Random(42);
    final controls=['Brightness','Contrast','Saturation','Sharpness','Adaptive sharpening',
      'Clarity','Exposure','S-curve','Lab range','Text protection','Selective'];
    final switches=<num>{};
    for(int i=0;i<50;i++){
      final variant=app.randomAdjustDraft(base,controls,random);
      for(final k in controls.where((k)=>k!='Selective')){
        final limits=app.adjustments[k]??app.pro[k]!;
        expect(variant[k],inInclusiveRange(limits[0],limits[1]));
        if(k!='Text protection')expect(variant[k],isNot(base[k]));
      }
      for(final k in ['@brightness','@contrast','@saturation','@radius','@feather']){
        expect(variant[k],isNot(base[k]));
      }
      switches.add(variant['Text protection']!);
      for(final k in ['@x0','@y0','@tool','Profile','Dither','Color','Strength','zoom']){
        expect(variant[k],base[k]);
      }
    }
    expect(switches,containsAll([0,1]));
    expect(base,saved);
  });
  test('six scene recipes resolve matching tables and retain framing',(){
    final names=['Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'];
    final colours=['Amber Light','Leaf Green','Petal Pink','Shadow Detail','Neon Contrast','Poster Colour'];
    final modes=['Serpentine Jarvis','Adaptive','Adaptive ordered','Serpentine Sierra','Spectra Ostromoukhov','Bayer 8 × 8'];
    final catalog={'Profile':['Default',...names],'Color':['Off','Standard',...colours],
      'Dither':['Profile default',...modes]};
    for(int i=0;i<names.length;i++){
      final result=app.sceneRecipe(names[i],catalog,{'Color':1,'zoom':2,'@x0':17})!;
      expect(result['Profile'],i+1);
      expect(result['Color'],i+2);
      expect(result['Dither'],i+1);
      expect(result['zoom'],2);
      expect(result['@x0'],17);
      expect(app.sceneRecipe(names[i],catalog,{'Color':0})!['Color'],0);
    }
  });
  test('Legacy profiles keep their renderer IDs in projects and shared looks',(){
    final catalog={'Profile':['Default','Standard','Orchid','Anime','Cel Shade'],
      'Color':['Off'],'Dither':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
    final old={...app.editorDefaults(0),'Profile':2};
    expect(app.restoreEdit(old,app.editorDefaults(0),catalog)['Profile'],2);
    expect(app.portableLook(old,catalog)['Profile'],2);
    expect(app.migrateLook(old,catalog)['Profile'],2);
  });

  test('Kuwahara smoothing survives a saved look independently of strength',(){
    final catalog={'Profile':['Default'],'Color':['Off','Standard'],
      'Dither':['Profile default','Kuwahara + Jarvis'],'Texture':['Off'],'Filter':['Natural']};
    final base=app.editorDefaults(1);
    expect(base['Softness'],35);
    expect(base['Smoothing'],65);
    final look=app.portableLook({...base,'Dither':1,'Smoothing':27,'Strength':83},catalog);
    final saved=app.restoreEdit(look,base,catalog);
    expect(saved['Smoothing'],27);
    expect(saved['Strength'],83);
    expect(saved['Dither'],1);
    expect(app.unavailableControl('Edges','Kuwahara + Jarvis'),isNull);
  });
  test('Quick and Pro use the same display names and preserve finish priority',(){
    expect(app.optionName('Color','Skipper',false),'Skipper Calibrated');
    expect(app.optionName('Color','Skipper',true),'Skipper Calibrated');
    expect(app.optionName('Dither','Adaptive ordered',false),'Adaptive Screen');
    expect(app.optionName('Dither','Adaptive',true),'Regional Diffusion');
    expect(app.optionName('Dither','Adaptive',false),'Regional Diffusion');
    expect(app.unavailableControl('Smart strength','Adaptive'),isNull);
    const order=['Profile default','Adaptive','Adaptive ordered',
      'Floyd–Steinberg','Bayer 8 × 8','Atkinson','Sierra-3 RGB','No Dithering','Bayer 16 × 16'];
    for(int i=0;i<order.length;i++)expect(app.finishRank(order[i],30-i),i);
    expect(app.finishRank('Sakura',0),greaterThan(order.length));
  });
  test('Controls follow the selected renderer',(){
    expect(app.unavailableControl('Strength','No Dithering'),isNotNull);
    expect(app.unavailableControl('Pattern size','Bayer 8 × 8'),isNotNull);
    expect(app.unavailableControl('Pattern size','Honeycomb'),isNull);
    expect(app.unavailableControl('Pattern size','Fingerprint'),isNull);
    for(final mode in ['Fractal Adaptive','Fractal Miniature']){
      expect(app.unavailableControl('Pattern size',mode),isNull);
      expect(app.unavailableControl('Pattern size',mode,pc:true),isNotNull);
    }
    expect(app.editorDefaults(1)['Adaptive sharpening'],5);
    expect(app.unavailableControl('Smart strength','Adaptive ordered'),isNull);
    expect(app.unavailableControl('Smart strength','Atkinson'),isNotNull);
  });
  test('Portable looks exclude framing and masks and reject unsupported settings',(){
    final catalog={'Profile':['Default'],'Color':['Off'],'Dither':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
    final data={'Profile':0,'Color':0,'Dither':0,'Texture':0,'Filter':0,'OLED lift':50,'@x0':43,'Border':1};
    final exported=app.portableLook(data,catalog);
    expect(exported['OLED lift'],50);expect(exported.containsKey('@x0'),false);
    expect(exported.containsKey('Border'),false);
    expect(()=>app.portableLook({...data,'Dither':-1},catalog),throwsFormatException);
    expect(()=>app.portableLook({...data,'OLED lift':101},catalog),throwsFormatException);
  });
  test('Retired finish falls back without shifting colour or Manga choices',(){
    final catalog={'Profile':['Default','Manga'],'Color':['Off','Standard'],
      'Dither':['Profile default','Atkinson','Adaptive ordered',''],
      'Mono':['Profile default','Adaptive ordered',''],'Texture':['Off'],'Filter':['Natural']};
    for(final profile in [0,1]){
      final retired=profile==0?3:2;
      final edit={'Profile':profile,'Color':1,'Dither':retired,'Texture':0,'Filter':0,'Viewing distance':2};
      final base={...edit,'Dither':0}..remove('Viewing distance');
      expect(app.portableLook(edit,catalog),base);
      expect(app.migrateLook(edit,catalog),base);
      expect(app.restoreEdit(edit,base,catalog),base);
      expect(app.migrateLook({...edit,'Dither':retired-1},catalog)['Dither'],retired-1);
    }
  });
  test('Partial looks resolve finish IDs against the effective current profile',(){
    final catalog={'Profile':['Default','Manga'],'Color':['Off','Skipper'],
      'Dither':['Profile default','Atkinson','Adaptive ordered','Bayer 16 × 16'],
      'Mono':['Profile default','Bayer 8 × 8',''],'Texture':['Off'],'Filter':['Natural']};
    final manga={...app.editorDefaults(1),'Profile':1,'Dither':1};
    final colour={...app.editorDefaults(1),'Dither':3};
    expect(app.migrateLook({'Dither':3},catalog,current:manga),{'Dither':0});
    expect(app.migrateLook({'Dither':2},catalog,current:manga),{'Dither':0});
    expect(app.migrateLook({'Dither':1},catalog,current:manga),{'Dither':1});
    expect(app.migrateLook({'Brightness':13},catalog,current:manga),{'Brightness':13});
    expect(app.migrateLook({'Profile':1},catalog,current:colour),{'Profile':1,'Dither':0});
    expect(app.migrateLook({'Profile':0},catalog,current:manga),{'Profile':0,'Dither':0});
    expect(app.migrateLook({'Profile':1},catalog,current:manga),{'Profile':1});
    expect(app.migrateLook({'Profile':0,'Dither':3},catalog,current:manga),{'Profile':0,'Dither':3});
  });
  test('Fill respects rotation, borders and zoom',(){
    for(final rotation in [0,90,180,270]){
      for(final zoom in [.3,1.0,1.75,6.0]){
        for(final sign in [-1,1]){
          final result=app.fillBounds([7,800,1000],{'rotation':rotation,'Border':50,
            'zoom':zoom,'x':sign*9999,'y':-sign*9999});
          final z=zoom<1?1:zoom;
          expect(result.zoom,z);
          final portrait=rotation%180==0;
          expect(result.position.dx,closeTo(sign*((portrait?1120:1750)*z-1000)/2,.001));
          expect(result.position.dy,closeTo(-sign*(1400*z-1400)/2,.001));
        }
      }
    }
    expect(app.fillBounds([7,800,1000],{'rotation':0,'Border':0,'zoom':2,'x':60,'y':-98}).position,const Offset(60,-98));
  });
  test('Layout bounds and repeatable boards',(){
    for(int n=2;n<=12;n++){
      for(int style=0;style<11;style++){
        for(final m in [0.0,42.0,100.0]){
          for(final gap in [0.0,20.0,58.0]){
            for(int seed=0;seed<4;seed++){
              final frames=app.collagePlan(n,style,m,gap,seed);
              expect(frames.length,n);
              final again=app.collagePlan(n,style,m,gap,seed);
              for(int i=0;i<n;i++){
                final tile=frames[i];
                expect(tile.frame,again[i].frame);
                expect(tile.angle,again[i].angle);
                expect(tile.photo.shortestSide,greaterThan(35),reason:'layout $style, count $n');
                for(final vertex in [tile.frame.topLeft,tile.frame.topRight,tile.frame.bottomLeft,tile.frame.bottomRight]){
                  final point=tile.local(vertex);
                  expect(point.dx,inInclusiveRange(-.01,1200.01));
                  expect(point.dy,inInclusiveRange(-.01,1600.01));
                }
              }
            }
          }
        }
      }
    }
  });
}
