// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

Map<String,dynamic> catalog(){
  final colors=List<String>.filled(43,'');
  colors[0]='Off';colors[40]='Skipper';colors[42]='Skipper Refined';
  return {'Profile':['Default','Anime','Cel Shade','Skipper Balanced','Skipper Refined',''],
    'Color':colors,'Dither':['Profile default','Skipper Balanced','Official'],
    'defaultColor':40,'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
    'full':[1]};
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  test('Fresh images use the complete Skipper Balanced recipe',(){
    final c=catalog();
    final profile=app.preferredOpeningProfile({});
    expect(profile,'Skipper Refined');
    expect(app.preferredOpeningProfile({'defaultProfile':'Skipper Balanced'}),'Skipper Balanced');
    final base=app.editorDefaults(40);
    final edit=app.openingPhotoDefaults(c,profile);
    expect(edit,app.sceneRecipe(profile,c,base));
    expect(edit['Profile'],4);
    expect(edit['Color'],42);
    expect(edit['Dither'],1);
    expect(edit['Strength'],100);
    expect(edit['Edge damping'],0);
    expect(edit['Sharpening'],0);
    expect(edit['Adaptive sharpening'],0);
    expect(base['Profile'],0);
  });
  test('Explicit choices are by name and legacy colour settings do not override the starting profile',(){
    final c=catalog();
    expect(app.preferredOpeningProfile({'calibrationOff':true}),'Skipper Refined');
    expect(app.preferredOpeningProfile({'defaultProfile':'Default','calibrationOff':true}),'Default');
    expect(app.preferredOpeningProfile({'startOfficial':true,'officialAvailable':true}),'Skipper Refined');
    expect(app.preferredOpeningProfile({'startOfficial':true,'officialAvailable':false}),'Skipper Refined');
    expect(app.preferredOpeningProfile({'defaultProfile':'Anime','calibrationOff':true}),'Anime');
    expect(app.openingPhotoDefaults(c,'Default'),app.editorDefaults(40));
    final anime=app.openingPhotoDefaults(c,'Anime');
    expect(anime['Profile'],1);
    expect(anime['Dither'],0);
    expect(anime['Strength'],85);
    expect(app.openingPhotoDefaults(c,'Cel Shade')['Strength'],100);
    c['Profile']=['Default','Cel Shade','Anime','Skipper Balanced',''];
    expect(app.openingPhotoDefaults(c,'Anime')['Profile'],2);
    c['defaultColor']=0;
    expect(app.openingPhotoDefaults(c,'Default')['Color'],0);
    expect(app.openingPhotoDefaults(c,'Skipper Balanced')['Color'],40);
  });
  test('Unavailable recipes fall back without modifying the saved preference',(){
    final c=catalog();
    expect(app.openingProfileChoices(c),['Default','Anime','Skipper Balanced','Skipper Refined','Cel Shade']);
    expect(app.openingPhotoDefaults(c,'Unknown'),app.resetPhotoDefaults(c));
    expect(app.openingPhotoDefaults(c,'Official'),app.resetPhotoDefaults(c));
    c['Dither']=['Profile default','Official'];
    expect(app.openingProfileChoices(c),isNot(contains('Skipper Balanced')));
    expect(app.openingPhotoDefaults(c,'Skipper Balanced'),app.editorDefaults(40));
    expect(app.resetPhotoDefaults(c),app.editorDefaults(40));
    (c['Color'] as List)[16]='';
    expect(app.openingProfileChoices(c),isNot(contains('Official')));
    expect(app.openingPhotoDefaults(c,'Official'),app.editorDefaults(40));
    expect(app.openingPhotoDefaults(c,'Retired'),app.editorDefaults(40));
    expect(app.openingPhotoDefaults(c,'Unknown'),app.editorDefaults(40));
    expect(app.preferredOpeningProfile({'defaultProfile':'Official'}),'Skipper Balanced');
  });
  test('An explicitly supplied saved look overrides startup without inheriting its recipe',(){
    final c=catalog();
    final look=<String,num>{'Color':40,'Brightness':12,'Profile':1,'Dither':0};
    final edit=app.openingPhotoDefaults(c,'Skipper Balanced',look:look);
    expect(edit,{...app.editorDefaults(40),...look});
    expect(edit['Edge damping'],app.editorDefaults(40)['Edge damping']);
    expect(look.length,4);
  });
  testWidgets('Choose and persist a default profile without changing the current edit',(tester)async{
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final previousLanguage=app.norwegian;
    app.norwegian=false;
    addTearDown(()=>app.norwegian=previousLanguage);
    final c=catalog();
    String? preference;
    int writes=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return c;
        case 'settings':return {'hardware':'skipper','presets':'{}','defaultProfile':preference,
          'officialAvailable':true};
        case 'setDefaultProfile':preference=call.arguments as String;writes++;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    final current=app.openingPhotoDefaults(c,'Skipper Balanced');
    final before=Map.of(current);
    Future<void> open()async{
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        home:app.Workspace(current,null,catalog:c,initialCategory:'editor')));
      await tester.pumpAndSettle();
    }
    await open();
    expect(find.text('Default profile'),findsOneWidget);
    expect(find.text('Skipper Balanced'),findsOneWidget);
    await tester.tap(find.text('Default profile'));await tester.pumpAndSettle();
    final selected=find.widgetWithText(RadioListTile<String>,'Skipper Balanced');
    expect(tester.widget<RadioListTile<String>>(selected).groupValue,'Skipper Refined');
    await tester.tap(find.widgetWithText(RadioListTile<String>,'Anime Classic'));await tester.pumpAndSettle();
    expect(preference,'Anime');
    expect(writes,1);
    expect(find.text('Anime Classic'),findsOneWidget);
    expect(current,before);
    await tester.pumpWidget(const SizedBox.shrink());
    await open();
    expect(find.text('Anime Classic'),findsOneWidget);
    expect(app.openingPhotoDefaults(c,app.preferredOpeningProfile({'defaultProfile':preference}))['Profile'],1);
    await tester.tap(find.text('Default profile'));await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(writes,1);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Studio applies the configured profile to new photos',(tester)async{
    final c=catalog();
    final png=onePixelPng();
    String? preference;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return c;
        case 'settings':return {'hardware':'skipper','presets':'{}','defaultProfile':preference,
          'officialAvailable':true};
        case 'setDefaultProfile':preference=call.arguments as String;return true;
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,900,1200,1];
        case 'draft':return {'texture':22};
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
        case 'snapshot':return png;
        case 'saveProject':return true;
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder finder)async{await tester.tap(finder);await tester.pumpAndSettle();}
    await tap(find.text('Choose photo'));
    expect(last['Profile'],4);expect(last['Color'],42);expect(last['Dither'],1);
    await tap(find.text('Done'));
    await tap(find.byTooltip('Home'));
    await tap(find.byTooltip('Settings'));
    await tap(find.text('Editor & rendering'));
    await tap(find.text('Default profile'));
    await tap(find.widgetWithText(RadioListTile<String>,'Anime Classic'));
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tap(find.text('Choose photo'));
    expect(last['Profile'],1);expect(last['Color'],40);expect(last['Dither'],0);
    // Full Reset deliberately returns to Balanced, not the current custom
    // opening choice, while the neutral Classic and saved project defaults stay intact.
    await tap(find.byTooltip('Tools'));
    final reset=find.text('Reset');
    final menu=find.descendant(of:find.byType(BottomSheet),matching:find.byType(Scrollable));
    if(reset.evaluate().isEmpty)await tester.scrollUntilVisible(reset,180,scrollable:menu.first);
    await tester.ensureVisible(reset);await tester.pumpAndSettle();
    await tap(reset);
    final expected=app.resetPhotoDefaults(c);
    for(final entry in expected.entries)expect(last[entry.key],entry.value,reason:entry.key);
    await tap(find.byTooltip('Undo'));
    expect(last['Profile'],1);expect(last['Dither'],0);
    expect(preference,'Anime');
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(),isNull);
  });
}
