import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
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
  testWidgets('Tap guide, upload and frame acceptance', (tester)async{
    final png=onePixelPng();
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
    final png=onePixelPng();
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
    final png=onePixelPng();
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
    final png=onePixelPng();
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
    const quickAccent=app.accent;
    const proAccent=Color(0xff76d3c3);
    Color currentAccent(Finder element)=>Theme.of(tester.element(element)).colorScheme.primary;
    expect(currentAccent(find.text('Choose photo')),quickAccent);
    await press(find.text('Choose photo'));
    expect(currentAccent(find.byTooltip('Tools')),quickAccent);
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
    expect(currentAccent(find.byTooltip('Tools')),proAccent);
    final panel=tester.widget<AnimatedContainer>(find.byKey(const ValueKey('editor-controls-panel')));
    expect(((panel.decoration as BoxDecoration).border as Border).top.color,proAccent.withAlpha(120));
    await press(find.byTooltip('Tools'));
    expect(currentAccent(find.text('Switch to Quick Edit')),proAccent);
    await press(find.text('Switch to Quick Edit'));
    expect(pro,isFalse);expect(last,beforeMode);
    expect(currentAccent(find.byTooltip('Tools')),quickAccent);
    await press(find.byTooltip('Tools'));
    await press(find.text('Switch to Pro Edit'));
    expect(pro,isTrue);expect(last,beforeMode);
    expect(currentAccent(find.byTooltip('Tools')),proAccent);
    await press(find.text('Dither'));await press(find.byTooltip('Dither options'));
    expect(find.text('Viewing distance'),findsNothing);
    // Automatic has no adjustable smart strength; unsupported controls are hidden.
    expect(find.text('Smart strength'),findsNothing);
    expect(find.byKey(const ValueKey('option-slider-Strength')),findsOneWidget);
    expect(currentAccent(find.byKey(const ValueKey('option-slider-Strength'))),proAccent);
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
    expect(currentAccent(find.byKey(const ValueKey('home-dashboard'))),quickAccent);
    expect(writes.length,afterEdit,reason:'An unchanged exit does not rewrite the project');
    await press(find.text('Continue editing'));
    expect(currentAccent(find.byTooltip('Tools')),proAccent);
    expect(last['fill'],0);
    await press(find.byTooltip('Redo'));
    expect(last['fill'],1);
    expect(find.text('Send'),findsNothing);
    await press(find.byTooltip('Tools'));
    await press(find.text('Send'));
    expect(directSends,1);
    expect(currentAccent(find.text('Done').last),quickAccent);
    await press(find.text('Done').last);
    expect(currentAccent(find.byTooltip('Tools')),proAccent);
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
  testWidgets('Home collage crops photos, exports a native resolution page and opens the editor',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    final png=onePixelPng();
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
          return true; // the current native hosts acknowledge the installed combined source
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
