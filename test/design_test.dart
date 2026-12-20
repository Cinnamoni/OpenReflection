import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Default pairs Standard with built-in Official even from Off or Legacy',(){
    final colors=List<String>.filled(36,'')..[0]='Off'..[1]='Legacy'..[34]='Standard';
    final catalog=<String,dynamic>{'Color':colors,'Profile':['Default','Legacy+',''],
      'Dither':['Profile default','Atkinson','Official'],'defaultColor':34};
    expect(app.officialDefaults(catalog),isNull);
    expect(app.startupDefaults(catalog),app.standardDefaults(catalog));
    for(final start in [0,1,34,35]){
      final old=app.editorDefaults(start)..['zoom']=2..['PC-98']=1..['Dither']=1;
      final result=app.sceneRecipe('Default',catalog,old)!;
      for(final pair in {'Profile':0,'Color':34,'Dither':2,'Strength':100,
          'Sharpness':0,'Adaptive sharpening':0,'Edges':0,'PC-98':0,
          'Table brightness 34':1,'zoom':2}.entries){
        expect(result[pair.key],pair.value,reason:pair.key);
      }
    }
    catalog['defaultColor']=0;
    expect(app.startupDefaults(catalog)['Color'],0);
    colors[16]='Official';
    catalog['defaultColor']=16;
    expect(app.startupDefaults(catalog)['Color'],16);
    expect(app.standardDefaults(catalog)['Color'],34);
  });
  test('DKE defaults, subject recipes and saved table IDs remain independent',(){
    final colors=List<String>.filled(36,'')..[0]='Off'..[1]='Legacy'..[19]='Landscape'
      ..[20]='Cel Colour'..[31]='Skin Natural'..[32]='Legacy+'..[34]='Standard';
    final catalog={'Color':colors,'Profile':['Default','People','Nature','Anime','Cel Shade','Seascape'],
      'Dither':['Profile default','Adaptive Gradients']};
    final base=app.editorDefaults(34);
    expect(base['Table brightness 34'],1);
    expect(base['Table brightness 1'],-5);
    expect(base['Saturation'],99);
    for(final id in [1,32,34]){
      expect(app.migrateLook(app.editorDefaults(id),catalog)['Color'],id);
    }
    for(final pair in {'People':31,'Nature':19,'Anime':20,'Cel Shade':34,'Seascape':34}.entries){
      final v=app.sceneRecipe(pair.key,catalog,base)!;
      expect(v['Color'],pair.value);
      expect(v['Dither'],pair.key=='Seascape'?1:0);
      expect(app.sceneRecipe(pair.key,catalog,app.editorDefaults(0))!['Color'],0);
    }
  });
  test('Paperless uses DKE inks without installed or imported tables',(){
    final colors=List<String>.filled(36,'')..[0]='Off'..[32]='Legacy+'..[1]='Legacy'..[34]='Standard';
    final catalog={'Color':colors,'Profile':['Default','Legacy+','','Paperless'],
      'Dither':['Profile default','Adaptive regional','Official']};
    final base=app.editorDefaults(0)..['zoom']=2..['@count']=1..['PC-98']=1
      ..['Table brightness 34']=-10..['Table brightness 32']=4..['Clarity']=50;
    final result=app.sceneRecipe('Paperless',catalog,base)!;
    for(final e in {'Profile':3,'Color':34,'Dither':2,'Table brightness 34':1,
        'Table brightness 32':4,'zoom':2,'@count':1,'PC-98':0,'Clarity':0,
        'Saturation':99,'Contrast':100,'Brightness':0,'Strength':100,
        'Edges':0,'Adaptive sharpening':0,'Smart strength':0}.entries){
      expect(result[e.key],e.value,reason:e.key);
    }
    expect(base['Table brightness 34'],-10);
    colors[34]='';
    expect(app.sceneRecipe('Paperless',catalog,base),isNull);
  });
  test('Imported LUT leaves built-in Legacy+ and its brightness independent',(){
    final colors=List<String>.filled(36,'')..[0]='Off'..[32]='Legacy+'..[35]='Imported';
    final catalog=<String,dynamic>{'Profile':['Default','Legacy+'],'Color':colors,
      'Dither':['Profile default','Adaptive regional','Official'],'Texture':['Off'],'Filter':['Off'],'privatePlus':true};
    final edit=app.editorDefaults(35)..['zoom']=2..['Contrast']=140;
    expect(app.officialDefaults(catalog),isNull);
    final local=app.sceneRecipe('Legacy+',catalog,edit)!;
    expect(local['Profile'],1);expect(local['Color'],32);expect(local['Dither'],1);
    expect(local['Contrast'],100);expect(local['Table brightness 32'],-5);
    expect(edit['Table brightness 35'],0);
    expect(app.portableLook(edit,catalog)['Color'],35);
    expect(local['zoom'],2);
    colors[35]='';
    catalog['privatePlus']=false;
    expect(app.migrateLook(edit,catalog)['Color'],0);
    expect(app.sceneRecipe('Legacy+',catalog,edit)!['Dither'],1);
  });
  test('Legacy+ keeps full diffusion in warm areas without changing other profiles',(){
    final catalog={'Profile':['Default','Legacy+','Woodland'],
      'Color':['Off','Legacy+','Leaf Green'],'Dither':['Profile default','Adaptive regional']};
    final base=app.editorDefaults(0)..['Smart strength']=1..['Strength']=45;
    final plus=app.sceneRecipe('Legacy+',catalog,base)!;
    expect(plus['Color'],1);
    expect(plus['Dither'],1);
    expect(plus['Strength'],100);
    expect(plus['Smart strength'],0);
    expect(app.sceneRecipe('Woodland',catalog,plus)!['Smart strength'],1);
  });
  test('Enhanced Official remains independent of Official and requires its slot',(){
    final colors=List<String>.filled(34,'')..[0]='Off'..[16]='Official'..[33]='Enhanced Official';
    final catalog={'Profile':['Default'],'Dither':['Profile default'],'Color':colors,
      'Filter':['Natural'],'Texture':['Off']};
    final edit=app.editorDefaults(33)..['Table brightness 33']=5;
    expect(app.portableLook(edit,catalog)['Color'],33);
    expect(app.restoreEdit(edit,app.editorDefaults(1),catalog)['Table brightness 33'],5);
    expect(edit['Table brightness 16'],0);
    expect(app.officialDefaults(catalog)!['Color'],16);
    colors[33]='';
    expect(app.migrateLook(edit,catalog)['Color'],0);
  });
  test('Official preset resolves the named dither and its controls are fixed',(){
    final colors=List<String>.filled(17,'')..[16]='Official';
    final catalog={'Color':colors,'Profile':['Default','Official'],
      'Dither':['Profile default','Adaptive regional','Official']};
    expect(app.officialDefaults(catalog)!['Dither'],2);
    for(final key in ['Strength','Edges','Sharpness','Adaptive sharpening','Edge damping','Sharpening']){
      expect(app.unavailableControl(key,'Official'),isNotNull);
      expect(app.unavailableControl(key,'Adaptive regional'),isNull);
    }
    colors[16]='';
    expect(app.officialDefaults(catalog),isNull);
    expect(app.unavailableControl('Edge damping','Bayer 8 × 8'),isNotNull);
  });
  test('Official profile needs both verified slots and resets rendering while keeping framing',(){
    final colors=List<String>.filled(17,'')..[0]='Off'..[16]='Official';
    final profiles=['Default','Legacy+','Official'];
    final catalog={'Profile':profiles,'Color':colors,'Dither':['Profile default']};
    final base=<String,num>{...app.editorDefaults(0),'PC-98':1,'Dither':4,'Edges':80,
      'Strength':47,'Smart strength':1,'zoom':2,'rotation':1,'Table brightness 16':10,
      'Table brightness 32':-8,'@count':2};
    final v=app.sceneRecipe('Official',catalog,base)!;
    expect(v['Profile'],2);expect(v['Color'],16);
    expect(v['zoom'],2);expect(v['rotation'],1);expect(v['Table brightness 32'],-8);
    expect(v['Strength'],100);expect(v['Lanczos3'],1);expect(v.containsKey('@count'),isFalse);
    for(final k in ['Edges','Dither','Smart strength','PC-98','Table brightness 16',
        'Sharpness','Adaptive sharpening','Clarity'])expect(v[k],0,reason:k);
    profiles[2]='';
    expect(app.sceneRecipe('Official',catalog,base),isNull);
    colors[16]='';
    final restored=app.migrateLook(v,catalog);
    expect(restored['Profile'],0);expect(restored['Color'],0);
    profiles[2]='Official';
    expect(app.sceneRecipe('Official',catalog,base),isNull);
  });
  test('Old Prism and retired styles map to Legacy, disabled Official to Off',(){
    final colors=['Off','Legacy',...List.filled(16,''),'Portrait Soft','Landscape','Cel Colour','Pastel Wash','Night Glow'];
    final catalog={'Profile':['Default'],'Dither':['Profile default'],'Texture':['Off'],
      'Filter':['Natural'],'Color':colors};
    for(final id in [1,2,15,17,18,22]){
      final look=app.editorDefaults(id);
      final expected=id<18?1:id;
      expect(app.portableLook(look,catalog)['Color'],expected);
      expect(app.migrateLook(look,catalog)['Color'],expected);
      expect(app.restoreEdit(look,app.editorDefaults(1),catalog)['Color'],expected);
    }
    expect(app.migrateLook(app.editorDefaults(16),catalog)['Color'],0);
    colors[16]='Official';
    expect(app.officialDefaults(catalog)!['Color'],16);
  });
  test('Official requires a verified slot and restores the entire editor',(){
    final catalog={'Profile':['Default'],'Color':['Off','Spectra 6','Official'],
      'Dither':['Profile default'],'Filter':['Natural'],'Texture':['Off']};
    final settings=app.officialDefaults(catalog)!;
    expect(settings['Color'],2);
    for(final k in ['Profile','Dither','Filter','Texture','fill','rotation','flip','x','y',
      'Border','Sharpness','Brightness','Clarity','Smart strength','PC-98','OLED lift','paper',
      'Exposure','S-curve','Lab range','Text protection',for(int i=0;i<27;i++)'mix$i']){
      expect(settings[k],0,reason:k);
    }
    for(final k in ['Saturation','Contrast','Strength'])expect(settings[k],100);
    expect(settings['zoom'],1);expect(settings['Lanczos3'],1);
    expect(settings.keys.any((k)=>k.startsWith('@')),isFalse);
    final exported=app.portableLook(settings,catalog);
    expect(exported['Color'],2);
    catalog['Color']=['Off','Spectra 6',''];
    expect(app.officialDefaults(catalog),isNull);
    expect(app.migrateLook(exported,catalog)['Color'],0);
    expect(app.restoreEdit(settings,app.editorDefaults(1),catalog)['Color'],0);
    expect(()=>app.portableLook(exported,catalog),throwsFormatException);
  });
  test('Retired choices and damaged slider values recover independently',(){
    final base={'Profile':0,'Color':1,'Dither':0,'Filter':0,'Texture':0,'Brightness':0};
    final restored=app.restoreEdit({'Profile':1,'Dither':1,'Color':3,'Brightness':900,'@x0':43},base,
      {'Profile':['Default','Manga'],'Dither':['Default','Colour only'],'Mono':['Default'],
       'Color':['Off','Natural'],'Texture':['Off'],'Filter':['Natural']});
    expect(restored['Profile'],1);
    expect(restored['Dither'],0);
    expect(restored['Color'],0);
    expect(restored['Brightness'],60);
    expect(restored['@x0'],43);
  });
  test('Collections classify canonical renderer names',(){
    expect(app.collectionFor('Color','Amethyst 6'),'Illustration');
    expect(app.collectionFor('Profile','Nature'),'Photography');
    expect(app.collectionFor('Dither','Adaptive regional'),'Everyday');
    expect(app.collectionFor('Dither','Honeycomb'),'Artistic');
    expect(app.collectionFor('Dither','Lab full'),'Technical');
  });
  testWidgets('Returning to the first guide page restores its pixels',(tester)async{
    final key=GlobalKey();
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:RepaintBoundary(key:key,child:const app.WelcomeTour())));
    await tester.pumpAndSettle();
    final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final before=await tester.runAsync(()=>boundary.toImage());
    expect(before,isNotNull);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Frame your photo'),findsOneWidget);
    await tester.fling(find.byType(PageView),const Offset(640,0),1200);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds:1));
    final after=await tester.runAsync(()=>boundary.toImage());
    expect(after,isNotNull);
    await tester.runAsync(()async{
      final first=await before!.toByteData(),last=await after!.toByteData();
      expect(listEquals(first!.buffer.asUint8List(),last!.buffer.asUint8List()),isTrue);
      before.dispose();after.dispose();
    });
  });
  for(final width in [320.0,412.0,768.0]){
    testWidgets('Tour layout at $width logical pixels',(tester)async{
      tester.view.devicePixelRatio=1;
      tester.view.physicalSize=Size(width,640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),home:const app.WelcomeTour()));
      await tester.pumpAndSettle();
      expect(find.text('Next').hitTestable(),findsOneWidget);
      expect(find.text('Skip').hitTestable(),findsOneWidget);
      expect(tester.takeException(),isNull);
    });
  }
}
