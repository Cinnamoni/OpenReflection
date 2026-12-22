import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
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
    expect(app.editorOptionControls('Color','Adaptive',color:32)['Tone and colour'],['Table brightness 32','Saturation']);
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
