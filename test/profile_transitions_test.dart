// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

// Independent expectations in stable profile and colour slots. Dithers are
// resolved by name, since the mono and colour pickers have different indices.
const _automatic='Profile default';
const _hybrid='Skipper Balanced';
const _expected=<int,(String,int,String)>{
  0:('Default',40,_automatic),
  2:('Nature',19,_automatic),
  3:('Anime',20,_automatic),
  4:('People',18,_automatic),
  5:('Manga',0,_automatic),
  10:('Seascape',19,_automatic),
  23:('Cel Shade',20,_automatic),
  24:('Golden Hour',25,'Serpentine Jarvis'),
  25:('Woodland',26,'Adaptive'),
  26:('Blossom',27,'Adaptive ordered'),
  27:('Backlight',28,'Serpentine Sierra'),
  29:('Graphic Art',30,'Bayer 8 × 8'),
  33:('Skipper Anime',40,'Adaptive'),
  34:('Skipper Balanced',40,_hybrid),
  35:('Skipper Stronger Fills',40,'Skipper Stronger Fills'),
  39:('Neon Balance',40,'Neon Balance'),
  42:('Pastel Balance',40,'Pastel Balance'),
  44:('Skipper Ideal',41,_hybrid),
  45:('Skipper Refined',42,_hybrid),
  46:('Anime Optimized',42,_hybrid),
  47:('Photos',42,_hybrid),
  48:('Grayscale',0,'Grayscale Diffusion'),
  49:('1-bit Colour',0,'Pocket 1-bit'),
  50:('Art',42,'Official'),
  51:('Skipper Vivid',41,'Official'),
  53:('Skipper Smooth',44,'Serpentine Floyd–Steinberg'),
};

Map<String,dynamic> _catalog(){
  final profiles=List.filled(54,'');
  for(final e in _expected.entries){profiles[e.key]=e.value.$1;}
  final colours=List.filled(45,'')..[0]='Off'..[18]='Portrait Soft'..[19]='Landscape'
    ..[20]='Cel Colour'..[25]='Amber Light'..[26]='Leaf Green'..[27]='Petal Pink'
    ..[28]='Shadow Detail'..[30]='Poster Colour'..[35]='Imported'..[40]='Skipper'
    ..[41]='Ideal'..[42]='Skipper Refined'..[44]='Skipper Smooth';
  return {'Profile':profiles,'Color':colours,'defaultColor':40,
    'Dither':[_automatic,'1-bit Colour',...(_expected.values.map((e)=>e.$3).toSet()..remove(_automatic))],
    'Mono':[_automatic,'Pocket 1-bit'],'Filter':['Natural','Gallery'],'Texture':['Off']};
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();app.selectAppLanguage('en');});

  test('All 650 directed profile switches select their own table and finish',(){
    final c=_catalog();
    expect(app.catalogOptionIds('Profile',c['Profile']),unorderedEquals(_expected.keys));
    var count=0;
    for(final source in _expected.entries){
      final start=app.openingPhotoDefaults(c,source.value.$1);
      expect(start['Profile'],source.key);
      final base={...start,'zoom':2,'rotation':1,'PC-98':1};
      final original=Map.of(base);
      for(final target in _expected.entries){
        if(target.key==source.key)continue;
        final (name,colour,method)=target.value;
        final reason='${source.value.$1} → $name';
        final edit=app.profileEdit(target.key,c,base);
        final names=c[name=='Manga'?'Mono':'Dither'] as List;
        expect(edit['Profile'],target.key,reason:reason);
        expect(edit['Color'],colour,reason:reason);
        expect(names[edit['Dither']!.toInt()],method,reason:reason);
        expect(edit['PC-98'],0,reason:reason);
        expect(edit['zoom'],2,reason:reason);
        expect(edit['rotation'],1,reason:reason);
        if(colour!=0)expect(edit['Saturation'],greaterThan(0),reason:reason);
        count++;
      }
      expect(base,original);
    }
    expect(count,650);
  });

  test('Explicit selection is independent of Auto, saved looks and project restore',(){
    final c=_catalog();
    final old={...app.editorDefaults(40),'Profile':4,'Color':44,'Dither':1,'PC-98':1};
    expect(app.restoreEdit(old,app.editorDefaults(40),c),old);
    expect(app.openingPhotoDefaults(c,'People',look:old),old);
    expect(app.profileEdit(4,c,old)['Color'],18);
    final off={...old,'Color':0};
    expect(app.sceneRecipe('Golden Hour',c,off)!['Color'],0);
    expect(app.profileEdit(24,c,off)['Color'],25);
    expect(app.profileEdit(0,c,off)['Color'],0);
    expect(app.openingPhotoDefaults(c,'Manga')['Color'],0);
    final full={...c,'full':[5]};
    expect(app.openingPhotoDefaults(full,'Manga')['Color'],40);
    expect(app.profileEdit(5,full,old)['Color'],44);
    final startOff={...c,'defaultColor':0};
    expect(app.openingPhotoDefaults(startOff,'Anime')['Color'],0);
    expect(app.profileEdit(3,startOff,{...off,'Profile':49})['Color'],20);
    expect(app.profileEdit(3,startOff,old)['Color'],20);
    c['animeCameraImport']=true;
    expect(app.profileEdit(34,c,{...old,'Color':35})['Color'],35);
  });

  test('Specialised labels follow the active renderer without changing IDs',(){
    final c=_catalog();
    String label(Map edit)=>app.recipeLabel('Dither',_hybrid,c,edit);
    for(final id in [44,45,46,47]){
      final edit=app.profileEdit(id,c,app.editorDefaults(40));
      expect(label(edit),id==44?'Scene-aware diffusion':'Six-pigment coverage');
      expect(label({...edit,'Strength':69}),'Hybrid Diffusion');
      expect(label({...edit,'PC-98':1}),'Hybrid Diffusion');
      expect(label({...edit,app.tableBrightnessKey(edit['Color']!.toInt()):1}),'Hybrid Diffusion');
      expect(label({...edit,'Color':40}),'Hybrid Diffusion');
      expect(app.recipeLabel('Dither','Official',c,edit),'Calibrated Floyd–Steinberg');
    }
    expect(app.catalogDisplayName('Dither',_hybrid),'Hybrid Diffusion');
  });
}
