// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  tearDown(()=>app.selectAppLanguage('en'));
  test('English uses British UI copy and keeps stable catalogue keys',(){
    app.selectAppLanguage('en');
    expect(app.widgetLocale,const Locale('en','GB'));
    expect(app.tr('Color calibration'),'Colour calibration');
    expect(app.tr('Color table'),'Colour table');
    expect(app.tr('Add to Favorites'),'Add to Favourites');
    expect(app.tr('Grayscale Diffusion'),'Greyscale Diffusion');
    final american=RegExp(r'\b(colors?|favorites?|gray(scale)?|artifacts?|prioritizes?|synchronizing|checkmark)\b',caseSensitive:false);
    for(final text in app.currentLanguage.strings.values){
      expect(text.replaceAll(RegExp(r'\{\w+\}'),''),isNot(matches(american)),reason:text);
    }
  });
  test('US English restores separately and keeps file extensions intact',(){
    app.selectAppLanguage(app.savedAppLanguage({'languageCode':'en-US'}));
    expect(app.widgetLocale,const Locale('en','US'));
    expect(app.currentLanguage.name,'English (US)');
    expect(app.tr('Colours'),'Colors');
    expect(app.tr('Color calibration'),'Color calibration');
    expect(app.tr('Add to Favorites'),'Add to Favorites');
    expect(app.tr('Grayscale Diffusion'),'Grayscale Diffusion');
    expect(app.tr('Export .bin'),'Export .bin');
    expect(app.trFormat('Favourite {name}',{'name':'Grey'}),'Favorite Grey');
    app.selectAppLanguage(app.savedAppLanguage({}));
    expect(app.currentLanguage.name,'English (UK)');
    expect(app.tr('Colours'),'Colours');
  });
  const languages=['en','en-US','nb','zh','hi','es','ar','fr','ja','vi'];
  test('Windows Home actions and drop instructions are translated in every pack',(){
    const labels=[
      'Open folder','Paste from clipboard','Process multiple photos',
      'Drop photos here','Click to browse or drag photos from File Explorer.',
    ];
    for(final pack in app.availableLanguages){
      for(final label in labels){
        final translated=pack.strings[label];
        expect(translated,isNotNull,reason:'${pack.code}: $label');
        if(pack.locale.languageCode!='en')expect(translated,isNot(label),reason:pack.code);
      }
    }
  });
  test('Independent bundled language packs are discovered, with consistent keys and placeholders',(){
    final byCode={for(final p in app.availableLanguages)p.code:p};
    expect(byCode.keys,containsAll(languages));
    final english=byCode['en']!;
    expect(english.strings.length,greaterThanOrEqualTo(1376));
    final placeholder=RegExp(r'\{[a-zA-Z][a-zA-Z0-9_]*\}');
    List<String> marks(String text)=>placeholder.allMatches(text).map((m)=>m[0]!).toList()..sort();
    for(final code in languages){
      final pack=byCode[code]!;
      expect(pack.strings.keys,containsAll(english.strings.keys),reason:code);
      for(final entry in pack.strings.entries){
        expect(entry.value.trim(),isNotEmpty,reason:'$code: ${entry.key}');
        expect(marks(entry.value),marks(entry.key),reason:'$code: ${entry.key}');
      }
      app.selectAppLanguage(code);
      expect(app.currentLanguage.code,code);
      expect(app.currentLanguage.rtl,code=='ar');
      if(pack.locale.languageCode!='en')expect(app.tr('Choose photo'),isNot('Choose photo'),reason:code);
      expect(app.tr('Unknown label without a pack entry'),'Unknown label without a pack entry');
      expect(app.trFormat('Delete {count} projects?',{'count':12}),contains('12'));
    }
    expect(app.savedAppLanguage({'norwegian':true}),'nb');
    expect(app.savedAppLanguage({'norwegian':false}),'en');
    expect(app.savedAppLanguage({'languageCode':'ja','norwegian':true}),'ja');
    expect(app.AppLanguage.fromJson({'code':'pt-BR','name':'Português','rtl':false,'strings':{'Save':'Salvar'}}).locale.countryCode,'BR');
    expect(()=>app.AppLanguage.fromJson({'code':'../evil','name':'bad','rtl':false,'strings':{}}),throwsFormatException);
  });

  for(final code in languages){
    for(final largeText in [false,true]){
    testWidgets('Home shows current language immediately: $code / large text $largeText',(tester)async{
      tester.view.physicalSize=largeText?const Size(320,700):const Size(393,851);
      tester.view.devicePixelRatio=1;
      if(largeText)tester.platformDispatcher.textScaleFactorTestValue=1.8;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='catalog')return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'languageCode':code};
        if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':'Dark'};
        if(call.method=='projects')return [];
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      app.main();await tester.pumpAndSettle();
      expect(app.currentLanguage.code,code);
      final choose=find.text(app.tr('Choose photo'));
      expect(choose,findsOneWidget);
      expect(Directionality.of(tester.element(choose)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
      final globe=find.byKey(const ValueKey('home-language'));
      await tester.tap(globe);await tester.pumpAndSettle();
      final selected=find.widgetWithText(ListTile,app.currentLanguage.name);
      expect(selected.hitTestable(),findsOneWidget,reason:'Current language must be visible without scrolling');
      final tiles=find.descendant(of:find.byType(BottomSheet),matching:find.byType(ListTile));
      expect(tester.widget<ListTile>(tiles.first).selected,isTrue);
      expect(tester.widget<ListTile>(selected).selected,isTrue);
      expect(tester.takeException(),isNull);
    });
    }
  }
}
