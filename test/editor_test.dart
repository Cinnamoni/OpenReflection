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
  testWidgets('The guide can be skipped or completed',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>TextButton(
      onPressed:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const app.WelcomeTour())),
      child:const Text('Replay')))));
    Future<void> press(String label)async{
      await tester.tap(find.text(label));await tester.pumpAndSettle();
    }
    await press('Replay');await press('Skip');await press('Replay');
    for(int i=0;i<4;i++)await press('Next');
    expect(find.text('Send to frame'),findsOneWidget);
    await press('Get started');expect(find.text('Replay'),findsOneWidget);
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
  testWidgets('Tap guide, upload and frame acceptance', (tester)async{
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    int stage=0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='progress')stage++;
        return {'busy':stage<2,'accepted':stage==2,'log':'',
          'text':['Tap the NFC corner of your frame','Sending photo','Accepted'][stage],
          'percent':[-1,35,100][stage]};
      });
    await tester.pumpWidget(MaterialApp(home:app.Review(png,'Review photo')));
    await tester.tap(find.text('Send to frame'));await tester.pump();
    expect(find.textContaining('Hold the back'),findsOneWidget);
    await tester.pump(const Duration(milliseconds:190));await tester.pump();
    final counter=find.byKey(const ValueKey('transfer-percent'));
    expect(counter,findsOneWidget);
    expect(int.parse(tester.widget<Text>(counter).data!.replaceAll('%','')),
      lessThan(35));
    await tester.pump(const Duration(milliseconds:190));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);
  });
  testWidgets('Choose hardware once, change it in Settings and restore it on launch',(tester)async{
    String model='',theme='Dark';
    int writes=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off'],'defaultColor':0,
          'Dither':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'hardware':model,'presets':'{}','appearance':theme};
        case 'setAppearance':theme=call.arguments as String;return true;
        case 'setHardware':model=call.arguments as String;writes++;return true;
        case 'projects':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> tap(Finder item)async{await tester.tap(item);await tester.pumpAndSettle();}
    app.main();await tester.pump();
    await tester.pump(const Duration(milliseconds:350));
    await tester.tapAt(tester.getCenter(find.byType(Scaffold).first));
    await tester.pumpAndSettle();
    expect(find.text('Choose your frame'),findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton,'Continue')).onPressed,isNull);
    await tap(find.text('Ringlet · 10″'));
    await tap(find.text('Continue'));
    expect(model,'ringlet');
    await tap(find.byTooltip('Settings'));
    expect(find.text('Ringlet · 10″'),findsOneWidget);
    expect(find.text('Dark'),findsOneWidget);
    await tap(find.text('Appearance'));
    await tap(find.text('Theme'));
    await tap(find.text('Light'));
    expect(theme,'Light');
    expect(Theme.of(tester.element(find.text('Theme'))).brightness,Brightness.light);
    await tap(find.text('Theme'));
    await tap(find.text('OLED'));
    expect(theme,'OLED');
    expect(Theme.of(tester.element(find.text('Theme'))).scaffoldBackgroundColor,Colors.black);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tap(find.text('Frame & transfer'));
    await tap(find.text('Frame hardware'));
    await tap(find.text('Skipper · 13.3″'));
    await tap(find.text('Save'));
    expect(model,'skipper');
    expect(find.text('Skipper · 13.3″'),findsOneWidget);
    await tap(find.text('Frame hardware'));
    await tap(find.text('Other'));
    await tap(find.text('Save'));
    expect(model,'other');
    expect(find.text('Other'),findsOneWidget);
    expect(find.text('Share through another app'),findsOneWidget);
    expect(find.text('Fast Bluetooth transfer'),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    app.main();await tester.pumpAndSettle();
    expect(find.text('Choose your frame'),findsNothing);
    expect(find.text('Choose photo'),findsOneWidget);
    expect(writes,3);
    expect(find.text('Other'),findsOneWidget);
    expect(Theme.of(tester.element(find.text('Choose photo'))).scaffoldBackgroundColor,Colors.black);
  });
  testWidgets('Other hardware opens a review before sharing even without confirmSend',(tester)async{
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final messages=<String>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      messages.add(call.method);
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off'],'defaultColor':0,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'hardware':'other','presets':'{}','confirmSend':false};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,900,1200,1];
        case 'draft':return {'texture':22};
        case 'render':return {'texture':33,'thumb':png};
        case 'snapshot':return png;
        case 'saveProject':return true;
        case 'sharePhoto':expect(call.arguments,false);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('gallery-send')));await tester.pumpAndSettle();
    expect(find.byType(app.Review),findsOneWidget);
    expect(messages,isNot(contains('send')));expect(messages,isNot(contains('sharePhoto')));
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pumpAndSettle();
    expect(messages.where((m)=>m=='sharePhoto').length,1);
    expect(messages,isNot(contains('send')));
    expect(find.text('Share image'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Settings groups related controls and retains conditionals and route results',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prevAppearance=app.appearance.value,prevContrast=app.contrastMode.value,prevLanguage=app.norwegian;
    app.norwegian=false;
    addTearDown((){
      app.appearance.value=prevAppearance;app.contrastMode.value=prevContrast;app.norwegian=prevLanguage;
    });
    final settings=<String,dynamic>{
      'appearance':'Dark','hardware':'skipper','presets':jsonEncode({'Warm look':{'Color':1}}),
      'highContrast':false,'confirmSend':true,'fast':true,'keep':true,'advanced':false,
      'officialSupport':false,'officialAvailable':false,'startOfficial':false,'calibrationOff':false,
      'privatePlus':true,'measured':true,'mix51':true,'banks':['Daylight'],'recent':true,
      'derivativeBase':'My Frame',
    };
    final changes=<String>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'settings':return Map.of(settings);
        case 'setting':
          final key=call.arguments['key'] as String;
          final value=call.arguments['value'];
          settings[key]=value;changes.add(key);
          if(key=='officialSupport'){
            settings['officialAvailable']=value;settings['startOfficial']=false;
            settings['derivativeBase']=value==true?'Official':'My Frame';
          }
          return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    Object? result;
    bool photo=false;
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:const TextScaler.linear(1.3)),
        child:child!),
      home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()async{
        result=await Navigator.push(context,MaterialPageRoute(builder:(_)=>app.Workspace(
          photo?app.editorDefaults(1):null,photo?png:null)));
      },child:const Text('Open settings'))))));
    Future<void> tapText(String label,{double delta=160})async{
      final f=find.text(label);
      if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,delta,scrollable:find.byType(Scrollable).first);
      await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();await tester.tap(f.last);await tester.pumpAndSettle();
    }
    Future<void> back()async{await tester.binding.handlePopRoute();await tester.pumpAndSettle();}
    Future<void> open(String label,{double delta=160})async{
      await tapText(label,delta:delta);
      expect(find.widgetWithText(AppBar,label),findsOneWidget);
    }
    await tapText('Open settings');
    expect(find.widgetWithText(AppBar,'Settings'),findsOneWidget);
    expect(find.text('Reflection Frame support'),findsNothing);
    final search=find.byKey(const ValueKey('settings-search'));
    await tester.enterText(search,'BLE');await tester.pumpAndSettle();
    expect(find.text('Fast Bluetooth transfer'),findsOneWidget);
    await tapText('Fast Bluetooth transfer');
    expect(find.widgetWithText(AppBar,'Frame & transfer'),findsOneWidget);
    expect(settings['fast'],isTrue); // navigating to a search result is not a toggle
    await back();
    await open('Appearance');
    expect(find.text('Theme'),findsOneWidget);
    expect(find.text('High contrast'),findsOneWidget);
    expect(find.text('Fast Bluetooth transfer'),findsNothing);
    await back();
    await open('Frame & transfer');
    expect(find.text('Frame hardware'),findsOneWidget);
    expect(find.text('Confirm before sending'),findsOneWidget);
    expect(find.text('Fast Bluetooth transfer'),findsOneWidget);
    expect(find.text('Reflection Frame support'),findsNothing);
    await tapText('Fast Bluetooth transfer');expect(settings['fast'],isFalse);
    await back();
    await open('Editor & rendering');
    expect(find.text('Legacy tools'),findsNothing);
    expect(find.text('Classic Studio'),findsNothing);
    await tapText('Advanced adjustments');
    expect(settings['advanced'],isTrue);
    expect(find.text('Legacy tools'),findsOneWidget);
    expect(find.text('Classic Studio'),findsOneWidget);
    await back();
    await open('Editor & rendering');
    expect(find.text('Classic Studio'),findsOneWidget);
    await tapText('Advanced adjustments');
    expect(settings['advanced'],isFalse);
    expect(find.text('Legacy tools'),findsNothing);
    expect(find.text('Classic Studio'),findsNothing);
    await back();
    await open('Colour tables');
    expect(find.text('Derivative base'),findsOneWidget);
    expect(find.text('My Calibration'),findsOneWidget);
    expect(find.text('Start with Reflection Default v2'),findsNothing);
    expect(find.text('Reflection Frame support'),findsNothing);
    await tapText('Start uncalibrated',delta:-160);
    await tester.scrollUntilVisible(find.text('Remove imported LUT'),160);
    expect(find.text('Import .bin LUT'),findsOneWidget);
    expect(find.text('Remove imported LUT'),findsOneWidget);
    expect(find.text('Photograph chart'),findsNothing);
    await back();
    await open('Camera calibration');
    expect(find.text('51 measured colours'),findsOneWidget);
    expect(find.text('Use My Calibration on this photo'),findsNothing);
    await tester.scrollUntilVisible(find.text('Save calibration profile'),160);
    expect(find.text('Save calibration profile'),findsOneWidget);
    await tester.scrollUntilVisible(find.text('Reset camera calibration'),160);
    expect(find.text('Reset camera calibration'),findsOneWidget);
    await back();
    await open('Saved looks');
    expect(find.text('Import .orlook'),findsOneWidget);
    expect(find.text('Export .orlook'),findsOneWidget);
    expect(find.text('Warm look'),findsOneWidget);
    expect(find.text('Save current look'),findsNothing);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'Warm look')).onTap,isNull);
    await back();
    await open('Reading');
    expect(find.text('Open book'),findsOneWidget);
    expect(find.text('Continue reading'),findsOneWidget);
    expect(find.text('Create a layout'),findsNothing);
    expect(find.text('Create collage'),findsNothing);
    await back();
    await open('Help');
    expect(find.text('Getting started'),findsOneWidget);
    expect(find.text('Classic Studio'),findsNothing);
    await back();await back();
    expect(find.text('Open settings'),findsOneWidget);
    expect(changes,containsAll(['fast','advanced','calibrationOff']));
    photo=true;
    await tapText('Open settings');
    await open('Camera calibration');
    await tapText('Use My Calibration on this photo');
    expect(result,'myFrame');
    await tapText('Open settings');
    await open('Saved looks');
    expect(find.text('Save current look'),findsOneWidget);
    await tapText('Warm look');
    expect(result,{'Color':1});
    expect(tester.takeException(),isNull);
  });
  testWidgets('Projects restore edits and redo after leaving the editor',(tester)async{
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    Map? saved;
    final writes=<Map>[];
    int thumbnailRenders=0;
    int directSends=0;bool pro=false,rejectSave=false;
    Map last={};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off'],'defaultColor':0,
          'Dither':['Profile default','Adaptive ordered','Adaptive',''],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','proEdit':pro,'hardware':'skipper'};
        case 'setting':pro=call.arguments['value'];return true;
        case 'snapshot':return png;
        case 'send':directSends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
        case 'pick':return true;
        case 'source':return [11,900,1200,1];
        case 'draft':return {'texture':22};
        case 'render':last=call.arguments;return {'texture':33,'thumb':png};
        case 'smartImage':return List.generate(3,(i)=>{'profile':'Anime','color':'Off'});
        case 'optionPreview':thumbnailRenders++;return png;
        case 'saveProject':if(rejectSave)return false;saved=call.arguments;writes.add(saved!);return true;
        case 'projects':return [if(saved!=null)[saved!['id'],1000000000000,png]];
        case 'openProject':return saved!['state'];
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> press(Finder item)async{await tester.tap(item);await tester.pumpAndSettle();}
    await press(find.text('Choose photo'));
    await press(find.text('Fill'));
    expect(last['fill'],1);
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    expect(writes,isNotEmpty);
    expect(writes.first['thumb'],png);
    expect(thumbnailRenders,0,reason:'Autosaving reuses the final thumbnail');
    final count=writes.length;
    await tester.pump(const Duration(seconds:1));
    expect(writes.length,count,reason:'Unchanged state is not written again');
    final beforeMode=Map.of(last);
    await press(find.byTooltip('Tools'));
    expect(find.text('Lab'),findsNothing);
    await press(find.text('Switch to Pro Edit'));
    expect(pro,isTrue);expect(last,beforeMode);
    await press(find.text('Dither'));await press(find.byTooltip('Dither options'));
    expect(find.text('Viewing distance'),findsNothing);
    // Automatic has no adjustable smart strength; unsupported controls are hidden.
    expect(find.text('Smart strength'),findsNothing);
    expect(find.byKey(const ValueKey('option-slider-Strength')),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await press(find.byTooltip('Undo'));expect(last['fill'],0);
    // Home is available directly in the editor, without pressing Done.
    expect(find.byTooltip('Home'),findsOneWidget);
    expect(find.byTooltip('Undo'),findsOneWidget);
    expect(find.text('Done'),findsOneWidget);
    await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
    final afterEdit=writes.length;
    expect(jsonDecode(saved!['state'])['edit']['fill'],0);
    await press(find.byTooltip('Home'));
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(writes.length,afterEdit,reason:'An unchanged exit does not rewrite the project');
    await press(find.text('Continue editing'));
    expect(last['fill'],0);
    await press(find.byTooltip('Redo'));
    expect(last['fill'],1);
    expect(find.text('Send'),findsNothing);
    await press(find.byTooltip('Tools'));
    await press(find.text('Send'));
    expect(directSends,1);
    await press(find.text('Done').last);
    expect(directSends,1);
    // If the native source cannot be saved, stay in the editor rather than discard edits.
    rejectSave=true;
    await press(find.byTooltip('Undo'));expect(last['fill'],0);
    await press(find.byTooltip('Home'));
    expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
    expect(find.text('Could not save project. Please try again.'),findsOneWidget);
    expect(find.byTooltip('Undo'),findsOneWidget);
    rejectSave=false;
    await press(find.byTooltip('Home'));
    expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
    expect(jsonDecode(saved!['state'])['edit']['fill'],0);
    await press(find.text('Continue editing'));
    expect(last['fill'],0);
    await press(find.byTooltip('Redo'));expect(last['fill'],1);
  });
  testWidgets('Preview before transfer', (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    var sent=false,confirmSend=false;
    var sends=0;
    bool nativeProofs=false;
    final proofRequests=<Map>[];
    final closedProofs=<String>[];
    final scored=<Map>[];
    final pausedScore=Completer<double>();
    bool pauseAuto=false,failAutoRender=false;
    var savedLooks='{}',shelf='{}';
    Map last={};
    int finals=0;
    final thumbs=<Map>[];
    final drafts=<int>[];
    Map texture(int width)=>{'texture':width,'width':width,'resize':'cached','prepared':true,'processing':10,'display':1};
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    Object proofResponse(Map args){
      if(!nativeProofs||!args.containsKey('proofSlot'))return png;
      proofRequests.add(args);
      return {'texture':{'audition':901,'a':902,'b':903}[args['proofSlot']]};
    }
    Map book(int n)=>{'page':n,'count':2,'preview':png,'type':'EPUB','size':46,'margin':56,'mono':true,'manga':false};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'optionShelf':shelf=call.arguments as String;return null;
          case 'catalog':return {'optionShelf':shelf,'Profile':['Default','Anime','Manga','Standard','People','Nature',for(int i=0;i<18;i++)i==4?'Seascape':'Other $i','Cel Shade','Golden Hour','Woodland','Blossom','Backlight','City Lights','Graphic Art'],'defaultColor':0,
            'Color':['Off','Skipper','Cel Colour'],'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered','',
              'Serpentine Jarvis','Serpentine Sierra','Spectra Ostromoukhov','Kuwahara + Jarvis',
              'Fractal Adaptive','Fractal Miniature','Fingerprint','Bayer 8 × 8','Adaptive Gradients','Silk'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
          case 'book':return book(0);
          case 'page':return book(call.arguments['page']);
          case 'settings':return {'presets':savedLooks,'hardware':'skipper','confirmSend':confirmSend};
          case 'setting':if(call.arguments['key']=='confirmSend')confirmSend=call.arguments['value']==true;return true;
          case 'presets':savedLooks=call.arguments;return true;
          case 'projects':return [];
          case 'list':return [];
          case 'sheet':return png;
          case 'pick':return true;
          case 'source':return [77,800,1000];
          case 'optionPreview':thumbs.add(call.arguments);return proofResponse(call.arguments);
          case 'inkProof':return proofResponse(call.arguments);
          case 'closeProofTextures':closedProofs.add(call.arguments as String);return null;
          case 'draft':
            drafts.add(call.arguments['previewWidth']);
            return texture(drafts.last);
          case 'sampleHue':return 7;
          case 'snapshot':return png;
          case 'scorePreview':
            final m=call.arguments as Map;scored.add(m);
            if(m['autoMetrics']!=true)return 65.0;
            if(pauseAuto)return [await pausedScore.future,0,0];
            final risky=m['Profile']==0&&m['Dither']==0&&m['Brightness']==4;
            if(m['autoNative']==true)return [risky?1:0,0,0,0];
            final vivid=m['Saturation'] as num;
            List<num> score(double overall,double smooth)=>[overall,smooth,vivid,
              if(m['autoDetails']==true)...[.83,.72,.93,.84,.75,.9]];
            if(m['Profile']==1&&m['Dither']==3&&m['Smart strength']==0&&m['Brightness']==8&&vivid==110)return score(93.7,.3);
            // The middle-resolution shortlist picks a different winner. Only the final pass should decide.
            if(risky)return score(m['previewWidth']==300?98.4:95.0,.99);
            return score(65.0,.5);
          case 'smartImage':return [for(final title in ['Contours','Softer tones','Crisper detail']){'title':title,'profile':'Anime','color':'Skipper','Brightness':title=='Contours'?8:4}];
          case 'render':last=call.arguments;finals++;return failAutoRender?null:texture(1200);
          case 'send':sent=true;sends++;return {'busy':false,'accepted':true,'text':'Sent','percent':100,'log':''};
        }
        return null;
      });
    app.main();
    await tester.pumpAndSettle();
    Future<void> tap(String text)async{
      if(find.text(text).hitTestable().evaluate().isEmpty){await tester.ensureVisible(find.text(text).last);await tester.pumpAndSettle();}
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }
    Future<void> options(String name)async{
      await tester.tap(find.byTooltip('$name options'));await tester.pumpAndSettle();
    }
    Future<void> panelTap(String text,String group)async{
      final list=find.byKey(ValueKey('option-panel-$group'));
      final item=find.text(text);
      if(item.hitTestable().evaluate().isEmpty){
        await tester.scrollUntilVisible(item,180,scrollable:find.descendant(of:list,matching:find.byType(Scrollable)).first);
        await tester.pumpAndSettle();
      }
      await tester.tap(item.last);await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('home-choose-photo')),findsOneWidget);
    expect(find.byKey(const ValueKey('home-create-collage')),findsOneWidget);
    expect(find.text('No recent projects'),findsOneWidget);
    expect(find.text('Create collage').hitTestable(),findsOneWidget);
    await tap('Create collage');
    expect(find.widgetWithText(AppBar,'Collage'),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.text('Create collage'),findsOneWidget);
    expect(find.text('Fit'),findsNothing);
    await tap('Choose photo');
    expect(find.text('Fit'),findsOneWidget);
    expect(find.text('Fill'),findsOneWidget);
    expect(last['Profile'],0);
    final beforeFullScreen=Map.of(last);
    await tester.tap(find.byTooltip('Full screen'));await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer),findsOneWidget);
    await tester.tap(find.byTooltip('Reset zoom'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));await tester.pumpAndSettle();
    expect(last,beforeFullScreen);
    final handle=find.byKey(const ValueKey('drawerHandle'));
    final viewport=tester.getRect(find.byType(Texture).first);
    await tester.drag(handle,const Offset(0,-110));await tester.pumpAndSettle();
    expect(find.text('Reset section'),findsOneWidget);
    expect(tester.getRect(find.byType(Texture).first),viewport);
    await tester.drag(handle,const Offset(0,100));await tester.pumpAndSettle();
    expect(find.text('Reset section'),findsNothing);
    await tester.drag(handle,const Offset(0,110));await tester.pumpAndSettle();
    expect(find.byTooltip('Show controls'),findsOneWidget);
    final collapsedPreview=tester.getRect(find.byType(Texture).first);
    expect(collapsedPreview.width,greaterThan(viewport.width));
    expect(collapsedPreview.height,greaterThan(viewport.height));
    expect(collapsedPreview.width / collapsedPreview.height,closeTo(.75,.001));
    await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(Texture).first),viewport);
    final originalHold=await tester.startGesture(viewport.center);
    await tester.pump(const Duration(milliseconds:650));
    expect(find.text('Original'),findsOneWidget);
    await originalHold.up();await tester.pumpAndSettle();
    expect(find.text('Original'),findsNothing);
    await tap('Frame');await tap('Fill');
    Future<void> expandControls() async {
      if(find.text('Reset section').evaluate().isEmpty){
        await tester.drag(handle,const Offset(0,-110));
        await tester.pumpAndSettle();
      }
      expect(find.text('Reset section'),findsOneWidget);
    }
    Future<void> compactControls() async {
      if(find.text('Reset section').evaluate().isNotEmpty){
        await tester.drag(handle,const Offset(0,110));
        await tester.pumpAndSettle();
      }
    }
    await expandControls();
    expect(find.textContaining('Fill crops the edges'),findsOneWidget);
    await compactControls();
    thumbs.clear();await tap('Profile');await options('Profile');
    expect(find.text('Ideas'),findsNothing);
    // Profile, colour and dithering options share a single sheet. Switching
    // between them alone does not mutate the current edit or render a proof.
    final beforePanel=Map.of(last),beforePanelFinals=finals;
    await tester.tap(find.byKey(const ValueKey('option-tab-Color')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('option-choice-Color')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('option-tab-Dither')));await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('option-choice-Dither')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('option-tab-Looks')));await tester.pumpAndSettle();
    expect(last,beforePanel);expect(finals,beforePanelFinals);
    final inlineBrightness=find.byKey(const ValueKey('option-slider-Brightness'));
    await tester.scrollUntilVisible(inlineBrightness,160,
      scrollable:find.descendant(of:find.byKey(const ValueKey('option-panel-Looks')),matching:find.byType(Scrollable)).first);
    // An unchanged slider interaction must not invalidate or rerender the proof.
    final untouchedInline=tester.widget<Slider>(inlineBrightness);
    final noOpInlineFinals=finals,noOpInlineDrafts=drafts.length;
    untouchedInline.onChangeStart?.call(untouchedInline.value);
    untouchedInline.onChanged?.call(untouchedInline.value);
    untouchedInline.onChangeEnd?.call(untouchedInline.value);
    await tester.pumpAndSettle();
    print('No-op inline slider: final renders=${finals-noOpInlineFinals}, drafts=${drafts.length-noOpInlineDrafts}');
    expect(finals,noOpInlineFinals);
    expect(drafts.length,noOpInlineDrafts);
    expect(last,beforePanel);
    await tester.drag(inlineBrightness,const Offset(35,0));await tester.pumpAndSettle();
    expect(last['Brightness'],isNot(beforePanel['Brightness']));
    expect({...last,'Brightness':beforePanel['Brightness']},beforePanel);
    await tester.ensureVisible(find.byTooltip('Brightness · Reset'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Brightness · Reset'));await tester.pumpAndSettle();
    expect(last,beforePanel);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('option-choice-Profile')),-180,
      scrollable:find.descendant(of:find.byKey(const ValueKey('option-panel-Looks')),matching:find.byType(Scrollable)).first);
    await tester.tap(find.byKey(const ValueKey('option-choice-Profile')));await tester.pumpAndSettle();
    final beforeBrowse=finals;
    expect(thumbs.isNotEmpty,true);
    expect(thumbs.length,lessThan(25));
    expect(thumbs.every((m)=>m['fill']==1&&m['previewWidth']==120),true);
    expect(find.byType(TextField),findsOneWidget);
    expect(thumbs.every((m)=>[0,1,2,4,5,10,24,25,26,27,28,29,30].contains(m['Profile'])),isTrue);
    await tester.enterText(find.byType(TextField),'Anime');await tester.pumpAndSettle();
    expect(find.text('Anime Classic'),findsOneWidget);
    await tester.longPress(find.text('Anime Classic'));await tester.pumpAndSettle();
    expect(thumbs.last['previewWidth'],600);expect(thumbs.last['Profile'],1);
    await tap('Back');
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(finals,beforeBrowse);expect(last['Profile'],0);
    await tester.tap(find.byKey(const ValueKey('option-done')));await tester.pumpAndSettle();
    final old=Map.of(last);
    // Live audition is temporary and uses the same native option-preview recipe.
    await tap('Classic');
    await tester.tap(find.byTooltip('Try options live'));await tester.pumpAndSettle();
    await tap('Anime Classic');
    expect(last,old);expect(finals,beforeBrowse);
    await tester.tap(find.byTooltip('Full catalogue'));await tester.pumpAndSettle();
    await tap('Classic');
    await tap('Cancel');
    expect(last,old);expect(finals,beforeBrowse);
    nativeProofs=true;
    await options('Profile');await tester.tap(find.byTooltip('Try options live'));await tester.pumpAndSettle();await tap('Anime Classic');
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==901),findsOneWidget);
    final auditionSession=proofRequests.last['proofSession'];
    await tap('Apply');
    expect(closedProofs,contains(auditionSession));
    expect(last['Profile'],1);
    expect(finals,beforeBrowse+1);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,old);
    // Zoom is viewport-only outside the Frame section.
    final beforeInspect=finals;
    final point=tester.getCenter(find.byType(Texture).first);
    await tester.tapAt(point);await tester.pump(const Duration(milliseconds:60));await tester.tapAt(point);await tester.pumpAndSettle();
    expect(find.byTooltip('Reset inspection zoom'),findsOneWidget);
    await tester.dragFrom(point,const Offset(35,10));await tester.pumpAndSettle();
    expect(last,old);expect(finals,beforeInspect);
    await tester.tap(find.byTooltip('Reset inspection zoom'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hide controls'));await tester.pumpAndSettle();
    expect(find.byTooltip('Image type · Classic'),findsNothing);
    await tester.tap(find.byTooltip('Show controls'));await tester.pumpAndSettle();
    await expandControls();
    await tester.tap(find.byTooltip('Image type · Classic'));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Favourite Anime Classic'));await tester.pumpAndSettle();
    expect(jsonDecode(shelf)['stars/Profile'],['Anime']);
    await tap('Favourites');
    expect(find.text('Manga Mono'),findsNothing);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(last,old);
    await tap('Classic');
    expect(find.byTooltip('Remove Anime Classic from favourites'),findsOneWidget);
    await tester.tap(find.byTooltip('Remove Anime Classic from favourites'));await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await compactControls();
    expect(jsonDecode(shelf)['stars/Profile'],isEmpty);
    await options('Profile');await panelTap('Saved looks','Looks');
    expect(find.textContaining('Save your first'),findsOneWidget);
    await tap('Save current look');
    await tester.enterText(find.byType(TextField),'My look');
    await tap('Save');
    await tester.pump(const Duration(seconds:5));await tester.pumpAndSettle();
    final bank=jsonDecode(savedLooks);
    expect(bank['My look'].containsKey('fill'),false);
    bank['Legacy']={...bank['My look'],'Profile':1,'Brightness':13,'fill':0,'Border':50};
    savedLooks=jsonEncode(bank);
    await options('Profile');await panelTap('Saved looks','Looks');
    expect(thumbs.last['previewWidth'],120);
    await tester.longPress(find.text('Legacy'));await tester.pumpAndSettle();
    expect(thumbs.last['previewWidth'],600);
    expect(thumbs.last['Brightness'],13);
    expect(thumbs.last['fill'],1);
    expect(thumbs.last['Border'],0);
    expect(last,old);
    await tap('Apply');
    expect(last['Brightness'],13);
    expect(last['fill'],1);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,old);
    await tester.tap(find.byTooltip('Redo'));await tester.pumpAndSettle();
    expect(last['Brightness'],13);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    await options('Profile');await panelTap('Saved looks','Looks');await tap('Legacy');
    expect(last['Profile'],1);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,old);
    debugPrint('Looks save, thumbnail, inspection, apply, crop, undo passed');
    final autoRoom=find.byKey(const ValueKey('operation-room'));
    expect(tester.widget<AnimatedOpacity>(autoRoom).opacity,0);
    await tester.drag(handle,const Offset(0,-130));
    await tester.pumpAndSettle();
    expect(find.text('Reset section'),findsOneWidget);
    pauseAuto=true;
    await tester.tap(find.text('Auto'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    expect(find.text('Comparing profiles'),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-progress')),findsOneWidget);
    expect(find.byType(app.OperationMosaic),findsOneWidget);
    final panel=find.byKey(const ValueKey('editor-controls-panel'));
    final flightPaint=find.byWidgetPredicate((w)=>w is CustomPaint&&w.painter is app.MosaicFlightPainter);
    final mosaic=tester.state(find.byType(app.OperationMosaic));
    void expectPanelClear(){
      final frame=tester.getRect(find.byType(Texture).first);
      final overlay=tester.getRect(flightPaint);
      final flight=tester.widget<CustomPaint>(flightPaint).painter! as app.MosaicFlightPainter;
      final clip=flight.paintBounds(overlay.size)!;
      expect(frame.height,greaterThan(90));
      expect(frame.bottom,lessThanOrEqualTo(tester.getTopLeft(panel).dy));
      expect(clip.bottom+overlay.top,lessThanOrEqualTo(tester.getTopLeft(panel).dy));
    }
    expectPanelClear();
    await tester.drag(handle,const Offset(0,130));
    await tester.pump(const Duration(milliseconds:50));
    expectPanelClear();
    expect(tester.state(find.byType(app.OperationMosaic)),same(mosaic));
    expect(find.byKey(const ValueKey('auto-progress')),findsOneWidget);
    expect(tester.widget<AnimatedOpacity>(autoRoom).opacity,1);
    expect(find.byKey(const ValueKey('auto-percent')),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    await tester.tap(find.byTooltip('Cancel Auto'));
    pauseAuto=false;
    pausedScore.complete(100);
    await tester.pumpAndSettle();
    expect(last,old);
    expect(find.text('Compare'),findsNothing);
    expect(find.byKey(const ValueKey('auto-progress')),findsNothing);
    expect(find.byType(app.OperationMosaic),findsNothing);
    expect(tester.widget<AnimatedOpacity>(autoRoom).opacity,0);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    scored.clear();
    await tap('Auto');
    await tester.pump(const Duration(seconds:15));
    expect(find.text('Compare'),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-complete')),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-progress')),findsNothing);
    expect(find.byType(app.OperationMosaic),findsNothing);
    expect(last['Profile'],1);
    expect(last['fill'],1);
    expect(last['Color'],0);
    expect(last['Brightness'],8);
    await tap('Compare');
    expect(find.text('Auto suggestions'),findsOneWidget);
    final firstPass=scored.where((m)=>m['previewWidth']==150);
    final middlePass=scored.where((m)=>m['previewWidth']==300);
    final finalPass=scored.where((m)=>m['previewWidth']==600);
    expect(firstPass.length,greaterThanOrEqualTo(20));
    expect(middlePass.length,inInclusiveRange(5,24));
    expect(middlePass.length,lessThan(firstPass.length));
    for(final candidate in middlePass){
      final settings=Map.of(candidate)..remove('previewWidth');
      expect(firstPass.any((m)=>settings.keys.every((key)=>m[key]==settings[key])),isTrue);
    }
    expect(firstPass.any((m)=>m['Dither']==13),isTrue);
    expect(firstPass.any((m)=>m['Dither']==14),isTrue);
    final nativePass=scored.where((m)=>m['previewWidth']==1200);
    expect(nativePass.length,inInclusiveRange(5,8));
    expect(nativePass.every((m)=>m['autoNative']==true),isTrue);
    expect(nativePass.any((m)=>m['Profile']==0&&m['Dither']==0&&m['Brightness']==4),isTrue);
    for(final n in nativePass){
      final recipe=Map.of(n)..remove('previewWidth')..remove('autoNative');
      expect(finalPass.any((m)=>recipe.keys.every((key)=>m[key]==recipe[key])),isTrue);
    }
    // Each controlled variant has one nearby parent, not a different frame,
    // kernel or ten simultaneously changed controls.
    final sampledDrafts=firstPass.toList();
    final tweakKeys=['Brightness','Contrast','Saturation'];
    expect(sampledDrafts.asMap().entries.any((e)=>sampledDrafts.take(e.key).any((parent){
      final diff=e.value.keys.where((key)=>e.value[key]!=parent[key]).toList();
      return diff.length==1&&tweakKeys.contains(diff.single);
    })),isTrue);
    expect(scored.where((m)=>m['autoMetrics']==true).every((m)=>m['autoScene']=='illustration'),isTrue);
    expect(finalPass.length,inInclusiveRange(5,12));
    expect(find.byTooltip('Zoom preview'),findsNWidgets(5));
    for(final label in ['Error diffusion','Ordered','Smoothest','Most vivid']){
      expect(find.text(label),findsWidgets);
    }
    expect(finalPass.any((m)=>m['Saturation']>=130),isTrue);
    expect(firstPass.map((m)=>m['Profile']),containsAll([24,25,26,27,28,30]));
    expect(firstPass.any((m)=>m['Profile']==29),isFalse);
    expect(scored.every((m)=>[0,1,2,4,5,10,24,25,26,27,28,29,30].contains(m['Profile'])),isTrue);
    expect(firstPass.map((m)=>m['Dither']),containsAll([5,6,7,8,9]));
    expect(scored.any((m)=>m['Dither']==10||m['Dither']==11),isFalse);
    expect(last.containsKey('previewWidth'),isFalse);
    expect(scored.any((m)=>m['Dither']==4),isFalse);
    expect(scored.every((m)=>m['Color']==0&&m['fill']==1),true);
    expect(last['Dither'],3);
    expect(find.text('93.7/100'),findsOneWidget);
    expect(find.text('Best score'),findsOneWidget);
    expect(find.text('Applied'),findsOneWidget);
    final beforeComparison=Map.of(last);
    await tap('Compare any two');
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==902),findsOneWidget);
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==903),findsOneWidget);
    final comparisonSession=proofRequests.last['proofSession'];
    expect(proofRequests.where((m)=>m['proofSession']==comparisonSession).map((m)=>m['proofSlot']),containsAll(['a','b']));
    expect(find.text('Use A'),findsOneWidget);expect(find.text('Use B'),findsOneWidget);
    await tap('Score breakdown');expect(find.text('Colour accuracy'),findsNWidgets(2));
    expect(find.text('83/100'),findsNWidgets(2));
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tap('Ink pixels');expect(find.text('Use B'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(last,beforeComparison);
    expect(closedProofs,contains(comparisonSession));
    await tester.tap(find.byTooltip('Zoom preview').first);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tap('Smoothest');
    await tap('Compare');
    expect(find.text('Applied'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(last['Profile'],0);
    expect(last['Dither'],0);
    expect(last['Brightness'],4);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,old);
    expect(sent,false);
    failAutoRender=true;
    await tap('Auto');
    await tester.pump(const Duration(seconds:2));
    await tester.pumpAndSettle();
    expect(find.text('Retry preview'),findsOneWidget);
    expect(find.text('Compare'),findsOneWidget);
    expect(find.byKey(const ValueKey('auto-complete')),findsNothing);
    failAutoRender=false;
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(last,old);
    await tester.pump(const Duration(seconds:5));
    await tester.pumpAndSettle();
    debugPrint('Auto, alternatives and undo passed');
    for(final text in ['Classic','Anime Classic','Colours','Uncalibrated','Skipper Calibrated']){
      await tap(text);
    }
    await tester.tap(find.byTooltip('Compare colours'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('colour-a')),findsOneWidget);
    expect(find.byKey(const ValueKey('colour-b')),findsOneWidget);
    expect(find.text('Swap and edit A'),findsNothing);
    await tap('Use B');
    expect(last['Color'],2);
    await tap('Illustration Vivid');
    await tap('Skipper Calibrated');
    await expandControls();
    await tester.tap(find.byTooltip('Image finish · Automatic'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'atkinson');
    await tester.pumpAndSettle();
    await tap('Atkinson');await tap('Done');
    expect(sent,false);
    await compactControls();
    expect(jsonDecode(shelf)['recent/Dither'],['Atkinson']);
    await tester.tap(find.byTooltip('Image settings'));await tester.pumpAndSettle();
    expect(find.text('Adaptive sharpening'),findsOneWidget);
    await tap('Adaptive sharpening');
    await tester.tap(find.byTooltip('Adaptive sharpening +1'));
    await tester.pumpAndSettle();
    expect(last['Adaptive sharpening'],6);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    await tap('Dithering');
    await tap('Done');
    expect(tester.getTopLeft(find.text('Settings')).dy,lessThan(tester.getTopLeft(find.text('Send to Skipper')).dy));
    expect(find.text('Continue to send'),findsNothing);
    expect(find.text('Start sending, then tap the frame.'),findsNothing);
    expect(sent,false);
    final readyRect=tester.getRect(find.byType(Texture).first);
    await tap('Send to Skipper');
    expect(sent,true);
    expect(sends,1);
    expect(tester.getRect(find.byKey(const ValueKey('transfer-artwork'))),readyRect);
    await tap('Done');
    await tap('Settings');
    Future<void> back()async{
      await tester.pageBack();await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(find.text('Frame & transfer'),180,scrollable:find.byType(Scrollable).first);
    await tap('Frame & transfer');await tap('Confirm before sending');expect(confirmSend,true);
    await back();await back();
    await tap('Review photo'); // Opt-in review must never send automatically.
    expect(sends,1);
    expect(find.text('Send to Skipper'),findsOneWidget);
    await tap('Send to Skipper');expect(sends,2);
    await tap('Done');
    await tap('Settings');
    await tester.scrollUntilVisible(find.text('Reading'),180,scrollable:find.byType(Scrollable).first);
    await tap('Reading');
    expect(find.text('Create a layout'),findsNothing);
    await tap('Open book');await tap('Review page');await back();
    expect(find.text('1 of 2'),findsOneWidget);
    await tap('Review page');await tester.tap(find.byKey(const ValueKey('transfer-primary')));await tester.pumpAndSettle();await tap('Done');
    expect(find.text('2 of 2'),findsOneWidget);await back();await back();
    await tap('Photo library');await tap('Favourites');
    expect(find.text('No favourites yet'),findsOneWidget);await back();await back();
    await tester.scrollUntilVisible(find.text('Editor & rendering'),-180,scrollable:find.byType(Scrollable).first);
    await tap('Editor & rendering');
    await tester.ensureVisible(find.text('Six-way test sheet'));
    await tap('Six-way test sheet');await tap('Build sheet');
    expect(find.byKey(const ValueKey('transfer-primary')),findsOneWidget);
    await back();await back();await back();await back();
    await tap('Edit');
    await tester.tap(find.byTooltip('Loupe magnification'));await tester.pumpAndSettle();
    await tap('8×');
    final hold=await tester.startGesture(tester.getCenter(find.byType(Texture).first));
    await tester.pump(const Duration(milliseconds:650));await tester.pump();
    expect(find.text('8×'),findsOneWidget);
    await hold.moveBy(const Offset(8,10));await tester.pump();
    await hold.up();await tester.pumpAndSettle();
    expect(find.text('8×'),findsNothing);
    await tap('Pin A');await tap('Clear A');
    final liveStrength=find.byKey(const ValueKey('liveStrength'));
    expect(liveStrength,findsOneWidget);
    expect(SliderTheme.of(tester.element(liveStrength)).activeTrackColor,Colors.transparent);
    final startStrength=last['Strength'];
    final untouchedStrength=tester.widget<Slider>(liveStrength);
    final noOpStrengthFinals=finals,noOpStrengthDrafts=drafts.length;
    untouchedStrength.onChangeStart?.call(untouchedStrength.value);
    untouchedStrength.onChanged?.call(untouchedStrength.value);
    untouchedStrength.onChangeEnd?.call(untouchedStrength.value);
    await tester.pumpAndSettle();
    print('No-op strength slider: final renders=${finals-noOpStrengthFinals}, drafts=${drafts.length-noOpStrengthDrafts}');
    expect(finals,noOpStrengthFinals);
    expect(drafts.length,noOpStrengthDrafts);
    final draftCount=drafts.length;
    await tester.drag(liveStrength,const Offset(-35,0));
    await tester.pumpAndSettle();
    expect(drafts.length,greaterThan(draftCount));
    expect(last['Strength'],lessThan(startStrength));
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last['Strength'],startStrength);
    await tap('Atkinson');await tap('Regional Diffusion');
    expect(last['Dither'],2);
    await tap('Regional Diffusion');
    if(find.text('Adaptive Screen').hitTestable().evaluate().isEmpty){
      await tester.enterText(find.byType(TextField),'Adaptive Screen');await tester.pumpAndSettle();
    }
    await tap('Adaptive Screen');
    expect(last['Dither'],3);expect(last['PC-98'],0);
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last['Dither'],2);
    await tap('Pin A');
    final pinned=Map.of(last);
    await tester.tap(find.byTooltip('Tools'));await tester.pumpAndSettle();
    await tap('Switch to Pro Edit');
    await tap('Color');await options('Color');
    await panelTap('Advanced colour','Color');
    await panelTap('Mixer','Color');
    await tester.tap(find.byType(Image).last);await tester.pumpAndSettle();
    expect(find.text('Magenta'),findsOneWidget);
    await tester.drag(find.byType(Slider).first,const Offset(48,0));await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).last);await tester.pumpAndSettle();
    expect(thumbs.last['gamutWarning'],true);
    await tap('Apply');
    expect(last['mix21'],greaterThan(0));
    expect(last.containsKey('gamutWarning'),false);
    await tap('A/B');
    expect(find.text('A'),findsOneWidget);expect(find.text('B'),findsOneWidget);
    await tester.tapAt(const Offset(75,210));
    await tester.pump(const Duration(milliseconds:90));
    await tester.tapAt(const Offset(75,210));await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset zoom'));await tester.pumpAndSettle();
    await tester.drag(find.byIcon(Icons.swap_horiz).first,const Offset(60,0));await tester.pumpAndSettle();
    final one=await tester.startGesture(const Offset(75,310),pointer:8);
    final two=await tester.startGesture(const Offset(210,310),pointer:9);
    await one.moveBy(const Offset(-36,0));await two.moveBy(const Offset(40,0));
    await tester.pump();await one.up();await two.up();await tester.pumpAndSettle();
    await tap('Swap and edit A');
    expect(last,pinned);
    await tap('A/B');await tap('Use A');
    expect(last['mix21'],greaterThan(0));
    await tester.tap(find.byTooltip('Undo'));await tester.pumpAndSettle();
    expect(last,pinned);

    debugPrint('Mixer, warning, swap, A/B and undo passed');
    expect(drafts.contains(600),isTrue);
    await tester.ensureVisible(find.text('Frame'));await tap('Frame');
    await tester.tap(find.byTooltip('Composition grid'));await tester.pumpAndSettle();
    final before=finals;
    final drag=await tester.startGesture(tester.getCenter(find.byType(Texture).first));
    await drag.moveBy(const Offset(40,10));await tester.pump();
    await drag.moveBy(const Offset(15,10));await tester.pump(const Duration(milliseconds:200));
    expect(finals,before);
    expect(tester.widget<Texture>(find.byType(Texture).first).textureId,77);
    await drag.up();await tester.pumpAndSettle();
    expect(finals,before+1);
    expect(last['fill'],1);
    expect(last['x'],closeTo(40,0.01));
    expect(last['y'],closeTo(0,0.01));
    await tester.ensureVisible(find.text('Frame'));await tap('Frame');
    await tap('Fit');
    await tester.drag(find.byType(Texture).first,const Offset(70,50));
    await tester.pumpAndSettle();
    expect(last['x'],greaterThan(40));expect(last['y'],greaterThan(0));
    await tap('Fill');

    await tester.ensureVisible(find.text('Adjust'));
    await tap('Adjust');
    final slider=await tester.startGesture(tester.getCenter(find.byType(Slider)));
    await slider.moveBy(const Offset(35,0));await tester.pump();
    await slider.moveBy(const Offset(12,0));await tester.pump();
    await slider.up();await tester.pumpAndSettle();
    expect(drafts.contains(300),isTrue);
    expect(tester.widget<Texture>(find.byType(Texture).first).textureId,1200);
    await tester.longPress(find.text('Auto'));await tester.pumpAndSettle();
    expect(find.text('Preview timing'),findsOneWidget);
    debugPrint('Studio and preview smoke passed');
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
  testWidgets('Home collage crops photos, exports a native resolution page and opens the editor',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    final png=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    final crops=<Map>[];
    var width=0,height=0,sourceCalls=0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off'],'defaultColor':0,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [];
        case 'source':sourceCalls++;return [77,1200,1600];
        case 'draft':return {'texture':300,'width':300,'processing':10,'display':1};
        case 'render':return {'texture':1200,'width':1200,'processing':10,'display':1};
        case 'snapshot':return png;
        case 'photos':return [for(int i=0;i<2;i++){'id':i,'w':2200,'h':800,'png':png}];
        case 'collageCrop':crops.add(call.arguments);return png;
        case 'design':
          final view=ByteData.sublistView(call.arguments as Uint8List);
          width=view.getUint32(16);height=view.getUint32(20);
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Create collage'));await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar,'Collage'),findsOneWidget);
    Future<void> waitFor(bool Function() done)async{
      for(int i=0;i<150&&!done();i++){
        await tester.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:15));});
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(done(),true);
    }
    await tester.runAsync(()async{await tester.tap(find.text('Choose 2–12 photos'));});
    await waitFor(()=>find.text('Open in editor').evaluate().isNotEmpty);
    final board=find.byKey(const Key('collage-board'));
    final start=tester.getCenter(board)-Offset(0,tester.getSize(board).height*.25);
    await tester.dragFrom(start,const Offset(65,0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spacing'));await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider),const Offset(40,0));await tester.pumpAndSettle();
    await tester.tap(find.text('Paper'));await tester.pumpAndSettle();
    await tester.tap(find.text('Sand'));await tester.pumpAndSettle();
    await tester.runAsync(()async{await tester.tap(find.text('Open in editor'));});
    await waitFor(()=>width>0);
    expect(width,1200);expect(height,1600);expect(crops.length,2);
    expect(crops.first['left']+crops.first['right'],lessThan(1.0));
    expect(crops.last['left']+crops.last['right'],closeTo(1,.00001));
    await waitFor(()=>sourceCalls==1);
    await tester.pumpAndSettle();
    expect(find.text('Fit'),findsOneWidget);
    expect(find.text('Create collage'),findsNothing);
    expect(tester.takeException(),isNull);
  });
}



