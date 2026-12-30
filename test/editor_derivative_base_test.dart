// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));

  testWidgets('Derivative base setting persists and refreshes the current edit without changing its table ID',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final idealPng=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGPYLmUBAAKVAQp4yYSIAAAAAElFTkSuQmCC');
    final proofRequests=<Map>[];
    var failNextProof=true;
    final colors=List<String>.filled(43,'')..[0]='Off'..[18]='Portrait Soft'..[23]='Adaptive'
      ..[35]='Imported'..[39]='My Frame'..[40]='Skipper'..[41]='Ideal'..[42]='Skipper Refined';
    const choices=['Automatic','Skipper','Ideal','Skipper Refined','My Frame','Imported'];
    var preferred='Automatic',base='My Frame';
    final changes=<String>[],renderBases=<String>[];
    final renders=<Map>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default','Anime','Manga'],'Color':colors,
          'defaultColor':18,'languageCode':'en','Dither':['Profile default','Adaptive'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'derivativeBase':base,'projectTags':'{}'};
        case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}',
          'measured':true,'privatePlus':true,'derivativeBasePreference':preferred,
          'derivativeBase':base,'derivativeBaseOptions':choices};
        case 'setDerivativeBase':
          preferred=call.arguments as String;
          base=preferred=='Automatic'?'My Frame':preferred;
          changes.add(preferred);return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [11,800,1000,1];
        case 'render':renders.add(Map.of(call.arguments as Map));renderBases.add(base);
          return {'texture':33,'thumb':base=='Ideal'?idealPng:png};
        case 'draft':return {'texture':22};
        case 'inkProof':
          proofRequests.add(Map.of(call.arguments as Map));
          if(failNextProof){failNextProof=false;return null;}
          return base=='Ideal'?idealPng:png;
        case 'snapshot':case 'optionPreview':return base=='Ideal'?idealPng:png;
        case 'saveProject':case 'releaseSource':return true;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
      await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
      await tester.tap(f);await tester.pumpAndSettle();
    }
    Future<void> back()async{await tester.binding.handlePopRoute();await tester.pumpAndSettle();}
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    expect(renders.last['Color'],18);
    await tap(find.text('Fit'));
    await tap(find.text('Pin A'));
    final pinned=Map.of(renders.last);
    expect(find.text('Clear A'),findsOneWidget);
    await tap(find.text('Fill'));
    final original=Map.of(renders.last);
    await tap(find.widgetWithText(TextButton,'Done'));
    final baseRow=find.byKey(const ValueKey('derivative-base-setting'));
    Future<void> openTables()async{
      await tap(find.text('Settings'));
      final tables=find.text('Colour tables');
      if(tables.evaluate().isEmpty)await tester.scrollUntilVisible(tables,150,scrollable:find.byType(Scrollable).first);
      await tap(tables);expect(baseRow,findsOneWidget);
    }
    Future<void> choose(String name,{required String current})async{
      await tap(baseRow);
      final radios=find.byType(RadioListTile<String>);
      expect(tester.widgetList<RadioListTile<String>>(radios).map((x)=>x.value),choices);
      expect(tester.widget<RadioListTile<String>>(radios.first).groupValue,current);
      await tap(find.widgetWithText(RadioListTile<String>,name));
    }
    await openTables();
    expect(find.text('My Calibration'),findsOneWidget);
    await choose('Skipper Quality',current:'Automatic');
    expect(changes,['Ideal']);expect(find.text('Skipper Quality'),findsOneWidget);
    await back();await back();
    expect(renderBases.last,'Ideal');expect(renders.last,original);
    expect(proofRequests,hasLength(1),reason:'Refresh on Settings return');
    await tap(find.text('Edit'));
    expect(find.text('Clear A'),findsOneWidget);
    expect(find.byWidgetPredicate((w)=>w is Image&&w.image is MemoryImage&&listEquals((w.image as MemoryImage).bytes,png)),findsNothing,reason:'Never display stale pinned bytes');
    await tap(find.text('A/B'));
    expect(find.widgetWithText(AppBar,'Compare'),findsOneWidget);
    expect(proofRequests,hasLength(2),reason:'Retry the failed refresh before comparing');
    expect(proofRequests.every((p)=>p['fill']==pinned['fill']&&p['Color']==pinned['Color']),isTrue);
    final displayed=tester.widgetList<Image>(find.descendant(of:find.byType(Scaffold).last,matching:find.byType(Image))).where((i)=>i.image is MemoryImage).map((i)=>(i.image as MemoryImage).bytes);
    expect(displayed, isNotEmpty);
    expect(displayed.every((bytes)=>listEquals(bytes,idealPng)),isTrue);
    await tap(find.text('Use A'));
    expect(renders.last['fill'],0);
    await tap(find.text('Pin A'));
    await tap(find.text('Fill'));
    await tap(find.widgetWithText(TextButton,'Done'));
    await openTables();
    expect(find.text('Skipper Quality'),findsOneWidget);
    await choose('Automatic',current:'Ideal');
    await back();await back();
    expect(changes,['Ideal','Automatic']);
    expect(renderBases.last,'My Frame');expect(renders.last,original);
    expect(proofRequests,hasLength(3),reason:'Successful parent change refreshes pinned A immediately');
    await tap(find.text('Edit'));
    await tap(find.text('A/B'));
    expect(find.widgetWithText(AppBar,'Compare'),findsOneWidget);
    expect(proofRequests,hasLength(3),reason:'Fresh A does not need another proof');
    final restored=tester.widgetList<Image>(find.descendant(of:find.byType(Scaffold).last,matching:find.byType(Image))).where((i)=>i.image is MemoryImage).map((i)=>(i.image as MemoryImage).bytes);
    expect(restored,isNotEmpty);
    expect(restored.every((bytes)=>listEquals(bytes,png)),isTrue);
    await tap(find.text('Use B'));
    expect(app.optionDescription('Color','Portrait Soft',derivativeBase:'Ideal'),endsWith('Based on Skipper Quality'));
    expect(app.optionDescription('Color','Skipper',derivativeBase:'Ideal'),isNot(contains('Based on')));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });


  for(final derivative in [true,false]){
    testWidgets('Imported LUT replacement preserves or refreshes A for ${derivative?'creative':'standalone'} table',(tester)async{
      tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final before=onePixelPng(),after=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGPYLmUBAAKVAQp4yYSIAAAAAElFTkSuQmCC');
      final colors=List<String>.filled(43,'')..[0]='Off'..[18]='Portrait Soft'..[35]='Imported'..[40]='Skipper';
      var version=0,imports=0,proofs=0;
      final color=derivative?18:40;
      final proof=()=>derivative&&version!=0?after:before;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime','Manga'],'Color':colors,'defaultColor':color,
            'languageCode':'en','Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'derivativeBase':'Imported','derivativeBaseIdentity':'imported-$version','projectTags':'{}'};
          case 'settings':return {'hardware':'skipper','appearance':'Dark','presets':'{}','privatePlus':true,
            'derivativeBasePreference':'Imported','derivativeBase':'Imported',
            'derivativeBaseOptions':['Automatic','Skipper','Ideal','Skipper Refined','Imported']};
          case 'importPlus':imports++;if(imports==2)version++;return true;
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [11,800,1000,1];
          case 'render':return {'texture':33,'thumb':proof()};
          case 'draft':return {'texture':22};
          case 'inkProof':proofs++;expect((call.arguments as Map)['Color'],color);return proof();
          case 'snapshot':case 'optionPreview':return proof();
          case 'saveProject':case 'releaseSource':return true;
        }
        return null;
      });
      app.main();await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        if(f.hitTestable().evaluate().isEmpty)await tester.ensureVisible(f.last);
        await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
        await tester.tap(f);await tester.pumpAndSettle();
      }
      Future<void> back()async{await tester.binding.handlePopRoute();await tester.pumpAndSettle();}
      await tap(find.byKey(const ValueKey('home-choose-photo')));
      await tap(find.text('Pin A'));
      for(var visit=1;visit<=2;visit++){
        await tap(find.widgetWithText(TextButton,'Done'));
        await tap(find.text('Settings'));
        final tables=find.text('Colour tables');
        if(tables.evaluate().isEmpty)await tester.scrollUntilVisible(tables,150,scrollable:find.byType(Scrollable).first);
        await tap(tables);await tap(find.text('Import .bin LUT'));
        await back();await back();await tap(find.text('Edit'));
        expect(imports,visit);
        expect(proofs,derivative&&visit==2?1:0,reason:'Refresh only when the selected parent content changes');
        expect(find.text('Clear A'),findsOneWidget);
        await tap(find.text('A/B'));
        expect(find.widgetWithText(AppBar,'Compare'),findsOneWidget);
        final images=tester.widgetList<Image>(find.descendant(of:find.byType(Scaffold).last,matching:find.byType(Image))).where((i)=>i.image is MemoryImage).map((i)=>(i.image as MemoryImage).bytes);
        expect(images,isNotEmpty);
        expect(images.every((bytes)=>listEquals(bytes,proof())),isTrue);
        await back();
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for(final measured in [false,true]){
    testWidgets('Missing derivative preference selects Skipper Balanced, measured=$measured',(tester)async{
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='settings')return {'hardware':'skipper','appearance':'Dark','presets':'{}',
          'measured':measured};
        return null;
      });
      await tester.pumpWidget(const MaterialApp(home:app.Workspace(null,null,initialCategory:'tables')));
      await tester.pumpAndSettle();
      final setting=find.byKey(const ValueKey('derivative-base-setting'));
      expect((tester.widget<ListTile>(setting).title as Text).data,'Skipper Balanced');
      await tester.tap(setting);await tester.pumpAndSettle();
      final radios=find.byType(RadioListTile<String>);
      expect(tester.widget<RadioListTile<String>>(radios.first).groupValue,'Skipper Refined');
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Unavailable stored base shows the effective fallback and excludes missing LUTs',(tester)async{
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return {'hardware':'skipper','appearance':'Dark','presets':'{}',
        'measured':false,'privatePlus':false,'derivativeBasePreference':'Imported',
        'derivativeBase':'Skipper','derivativeBaseOptions':['Automatic','Skipper','Ideal','Skipper Refined']};
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home:app.Workspace(null,null,initialCategory:'tables')));
    await tester.pumpAndSettle();
    expect(find.text('Skipper Legacy'),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('derivative-base-setting')));await tester.pumpAndSettle();
    expect(find.text('Selected base unavailable. Using Skipper Legacy instead.').hitTestable(),findsOneWidget);
    final radios=find.byType(RadioListTile<String>);
    expect(tester.widgetList<RadioListTile<String>>(radios).map((x)=>x.value),
      ['Automatic','Skipper','Ideal','Skipper Refined']);
    expect(tester.widget<RadioListTile<String>>(radios.first).groupValue,'Automatic');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
