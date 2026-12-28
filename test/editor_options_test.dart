import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Quick Edit hides legacy profiles and automatically includes new profile IDs',(){
    const names=['Default','Skipper Ideal','People','Skipper Balanced','',
      'Manga','Skipper Refined','Anime','Skipper Stronger Fills',
      'Future Anime','Future Landscape','Skipper Night Portrait','Standard+','City Lights','Standard'];
    final quick=app.catalogOptionIds('Profile',names,pro:false);
    expect(quick,[6,1,9,10],reason:'Use stable renderer IDs, not the display alias of Skipper Legacy');
    expect(quick.map((id)=>app.optionName('Profile',names[id],false)),
      ['Skipper Balanced','Skipper Quality','Future Anime','Future Landscape']);
    expect(app.catalogOptionIds('Profile',names,pro:true),
      app.catalogOptionIds('Profile',names));
    expect(app.catalogOptionIds('Profile',names,pro:true),
      containsAll([0,1,2,3,5,6,7,8,9,10]));
    expect(app.catalogOptionIds('Profile',names,pro:true).toSet().intersection({11,12,13,14}),isEmpty);
    expect(app.catalogOptionIds('Profile',['Default','Skipper Balanced'],pro:false),isEmpty);
    expect(app.catalogOptionIds('Profile',['Default','Future Profile'],pro:false),[1]);
    expect(app.catalogOptionIds('Dither',['Profile default','Adaptive'],pro:false),[0,1]);
  });

  test('Existing native profiles are classified without resurrecting retired variants',(){
    const native=['Default','Standard','Nature','Anime','People','Manga','Painting',
      'Night','Architecture','Sunset','Seascape','Snow','Macro','Food','Watercolour',
      'Comics','Document','Neon','Orchid','RGB full','Lab full','Lab errRGB full',
      'Kuwahara','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights',
      'Graphic Art','','','','Skipper Anime','Skipper Balanced','Skipper Stronger Fills',
      '','Skipper Night Portrait','Violet Fidelity','Neon Balance','Neon Pop',
      'Pastel Fidelity','Pastel Balance','Pastel Silk','Skipper Ideal','Skipper Refined'];
    expect(app.catalogOptionIds('Profile',native,pro:false).map((id)=>native[id]),
      ['Skipper Refined','Skipper Ideal']);
    expect(app.catalogOptionIds('Profile',native,pro:true).map((id)=>native[id]),
      ['Default','Anime','Skipper Anime','Skipper Balanced','Skipper Ideal','Skipper Refined',
       'Skipper Stronger Fills','Neon Balance','Pastel Balance','Cel Shade','People','Nature',
       'Seascape','Manga','Golden Hour','Woodland','Blossom','Backlight','Graphic Art']);
  });

  test('Profile and colour refinements have stable impact order',(){
    final profile=app.editorOptionControls('Looks','Adaptive');
    expect(profile['Refine image'],['Brightness','Contrast','Saturation']);
    expect(profile['Other looks'],['Saved looks']);
    final pro=app.editorOptionControls('Looks','Adaptive',proEdit:true,texture:true);
    expect(pro['Other looks'],['Saved looks','Filter','Texture','Texture mix']);
    final colour=app.editorOptionControls('Color','Adaptive',color:40,proEdit:true);
    expect(colour['Tone and colour'],['Table brightness 40','Saturation']);
    expect(colour['Advanced colour']!.take(2),['OLED lift','Mixer']);
    expect(app.editorOptionControls('Color','Adaptive',color:0)['Tone and colour'],['Saturation']);
    expect(app.editorOptionControls('Color','Adaptive',color:32)['Tone and colour'],['Saturation']);
  });

  test('Dithering controls follow capabilities and their switches',(){
    List<String> keys(String method,{bool pc=false,bool edge=false,bool sharpen=false})=>
      app.editorOptionControls('Dither',method,proEdit:true,pc:pc,edgeDamping:edge,sharpening:sharpen)
        .values.expand((v)=>v).toList();
    final adaptive=keys('Adaptive',edge:true,sharpen:true);
    expect(adaptive.take(2),['Strength','Shadow cutoff']);
    expect(adaptive,containsAll(['Edge damping','Edges','Sharpening','Sharpness','Adaptive sharpening','Smart strength']));
    expect(keys('Adaptive'),isNot(contains('Edges')));
    expect(keys('Adaptive'),isNot(contains('Adaptive sharpening')));
    expect(keys('Adaptive',pc:true),isNot(contains('Shadow cutoff')));
    expect(keys('Silk'),contains('Softness'));
    expect(keys('Adaptive Gradients'),contains('Softness'));
    expect(keys('Kuwahara + Jarvis'),contains('Smoothing'));
    expect(keys('Honeycomb'),contains('Pattern size'));
    expect(keys('Bayer 8 × 8'),isNot(contains('Pattern size')));
    expect(keys('No Dithering'),isNot(contains('Strength')));
    expect(keys('Official'),['PC-98']);
    expect(keys('Adaptive',pc:true),contains('Pixel size'));
    expect(keys('Atkinson'),isNot(contains('Smart strength')));
    expect(adaptive.toSet().length,adaptive.length);
  });

  test('Ideal softening is opt-in and exclusive to compatible Ideal dithering',(){
    final colors=List<String>.filled(43,'')..[0]='Off'..[40]='Skipper'..[41]='Ideal'..[42]='Skipper Refined';
    final catalog={'Profile':['Default','Skipper Balanced','Skipper Ideal'],'Color':colors,
      'Dither':['Profile default','Skipper Balanced'],'defaultColor':40};
    final defaults=app.editorDefaults(40);
    expect(defaults['Ideal softening'],0);
    final ideal=app.profileEdit(2,catalog,defaults);
    expect(ideal['Color'],41);
    expect(ideal['Ideal softening'],0);
    expect(app.editorOptionControls('Dither','Skipper Balanced',color:41)['Texture and detail'],contains('Ideal softening'));
    for(final color in [0,40,42]){
      expect(app.editorOptionControls('Dither','Skipper Balanced',color:color)['Texture and detail'],isNot(contains('Ideal softening')));
    }
    expect(app.editorOptionControls('Dither','Skipper Balanced',color:41,pc:true)['Texture and detail'],isNot(contains('Ideal softening')));
    expect(app.editorOptionControls('Dither','Official',color:41)['Texture and detail'],isNot(contains('Ideal softening')));
    expect(app.restoreEdit({...ideal,'Ideal softening':38},defaults,catalog)['Ideal softening'],38);
    expect(app.restoreEdit({...ideal,'Ideal softening':150},defaults,catalog)['Ideal softening'],100);
    expect(app.restoreEdit(ideal,defaults,catalog)['Ideal softening'],0);
  });

  test('Reference uses existing preset resolver without changing the edit',(){
    final colors=List<String>.filled(41,'')..[0]='Off'..[1]='Standard'..[40]='Skipper';
    final catalog={'Profile':['Default','Skipper Balanced'],'Color':colors,
      'Dither':['Profile default','Skipper Balanced'],'defaultColor':1};
    final current=app.editorDefaults(1)..['Profile']=1..['Brightness']=17..['Color']=40..['Strength']=63;
    final copy=Map<String,num>.of(current);
    final reference=app.editorProfileReference(catalog,current);
    expect(reference,app.profileEdit(1,catalog,app.editorDefaults(1)));
    expect(reference['Color'],40);
    expect(reference['Strength'],100);
    expect(current,copy);
  });
}
