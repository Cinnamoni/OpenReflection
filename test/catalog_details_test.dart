// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});
  test('Each visible profile and available colour table has complete guidance',(){
    final profiles=['Default','Anime','Skipper Anime','Skipper Balanced','Skipper Ideal',
      'Skipper Refined','Skipper Stronger Fills','Neon Balance','Pastel Balance','Cel Shade',
      'People','Nature','Seascape','Manga','Golden Hour','Woodland','Blossom','Backlight','Graphic Art'];
    final colours=['Off','Skipper','Ideal','Skipper Refined','My Frame','Imported',
      'Portrait Soft','Landscape','Cel Colour','Pastel Wash','Night Glow','Adaptive','Reduced',
      'Amber Light','Leaf Green','Petal Pink','Shadow Detail','Neon Contrast','Poster Colour','Skin Natural'];
    expect(app.catalogOptionIds('Profile',profiles),hasLength(19));
    expect(app.catalogOptionIds('Profile',[...profiles,'City Lights']),hasLength(19));
    expect(app.catalogDetails('Profile','City Lights'),isNotNull);
    expect(app.catalogOptionIds('Color',colours),hasLength(colours.length));
    for(final (category,names) in [('Profile',profiles),('Color',colours)]){
      for(final name in names){
        final detail=app.catalogDetails(category,name);
        expect(detail,isNotNull,reason:'$category: $name');
        for(final value in [detail!.features,detail!.bestFor,detail!.strengths,detail!.tradeOffs]){
          expect(value.trim(),isNotEmpty,reason:'$category: $name');
          for(final pack in app.availableLanguages){
            expect(pack.strings.containsKey(value),isTrue,reason:pack.code);
          }
        }
      }
    }
    expect(app.catalogDetails('Dither','Skipper Balanced'),isNull);
  });
  test('Core profile guidance is localized in all non-English language packs',(){
    const profiles=['Default','Anime','Skipper Anime','Skipper Balanced','Skipper Refined',
      'Skipper Vivid','Skipper Ideal','Skipper Stronger Fills'];
    const languages=['nb','ar','es','fr','hi','ja','vi','zh'];
    try{
      for(final code in languages){
        app.selectAppLanguage(code);
        expect(app.currentLanguage.code,code);
        for(final name in profiles){
          final detail=app.catalogDetails('Profile',name)!;
          for(final text in [detail.bestFor,detail.strengths,detail.tradeOffs,
            // This feature is a named pipeline rather than ordinary prose.
            if(name!='Skipper Vivid')detail.features]){
            expect(app.tr(text),isNot(text),reason:'$code: $name: $text');
          }
        }
      }
      final guidance=app.catalogDetails('Profile','Default')!;
      app.selectAppLanguage('nb');
      expect(app.tr(guidance.strengths),'Et forutsigbart utgangspunkt som bevarer bildets karakter.');
      app.selectAppLanguage('ar');
      expect(app.tr(guidance.strengths),'نقطة بداية يمكن توقع نتائجها وتحافظ على طابع الصورة.');
      expect(app.currentLanguage.rtl,isTrue);
    }finally{app.selectAppLanguage('en');}
  });
  test('Core colour-table guidance is localized in all non-English packs',(){
    const tables=['Off','Skipper','Ideal','Skipper Refined','Skipper Smooth','My Frame','Imported'];
    for(final pack in app.availableLanguages.where((pack)=>pack.locale.languageCode!='en')){
      app.selectAppLanguage(pack.code);
      for(final name in tables){
        final detail=app.catalogDetails('Color',name)!;
        for(final text in [detail.features,detail.bestFor,detail.strengths,detail.tradeOffs]){
          expect(pack.strings[text],isNotNull,reason:'${pack.code}: $name: $text');
          expect(app.tr(text),isNot(text),reason:'${pack.code}: $name: $text');
        }
      }
      final warm=app.catalogDetails('Profile','Skipper Smooth')!;
      expect(app.tr(warm.strengths),isNot(warm.strengths));
      expect(app.tr(warm.tradeOffs),isNot(warm.tradeOffs));
    }
    app.selectAppLanguage('nb');
    expect(app.tr(app.catalogDetails('Color','Off')!.features),'Hopper over korrigering med fargetabell.');
    app.selectAppLanguage('ar');
    expect(app.tr(app.catalogDetails('Color','My Frame')!.bestFor),'معايرة مخصصة للإطار.');
    expect(app.currentLanguage.rtl,isTrue);
    app.selectAppLanguage('en');
  });
  test('Creative colour-table and retained City Lights guidance is localized',(){
    const tables=['Portrait Soft','Landscape','Cel Colour','Pastel Wash','Night Glow',
      'Adaptive','Reduced','Neon Contrast','Skin Natural'];
    try{
      for(final pack in app.availableLanguages.where((p)=>p.locale.languageCode!='en')){
        app.selectAppLanguage(pack.code);
        for(final (category,name) in [('Profile','City Lights'),
          for(final name in tables)('Color',name)]){
          final detail=app.catalogDetails(category,name)!;
          for(final text in [detail.features,detail.bestFor,detail.strengths,detail.tradeOffs]){
            expect(pack.strings[text],isNotNull,reason:'${pack.code}: $name: $text');
            expect(app.tr(text),isNot(text),reason:'${pack.code}: $name: $text');
          }
        }
      }
      app.selectAppLanguage('nb');
      expect(app.tr(app.catalogDetails('Color','Portrait Soft')!.strengths),
        'Myk kontrast og naturlige hudtoner.');
      app.selectAppLanguage('ar');
      expect(app.tr(app.catalogDetails('Color','Night Glow')!.strengths),
        'وضوح أفضل لتفاصيل الألوان الداكنة.');
      expect(app.currentLanguage.rtl,isTrue);
    }finally{app.selectAppLanguage('en');}
  });
  test('Renaming changes labels only; saved recipes and LUT identities remain distinct',(){
    app.selectAppLanguage('en');
    expect(app.catalogDisplayName('Profile','Skipper Balanced'),'Skipper Legacy');
    expect(app.catalogDisplayName('Profile','Skipper Refined'),'Skipper Balanced');
    expect(app.catalogDisplayName('Profile','Skipper Ideal'),'Skipper Quality');
    expect(app.catalogDisplayName('Color','Skipper'),'Skipper Legacy');
    expect(app.catalogDisplayName('Color','Skipper Refined'),'Skipper Balanced');
    expect(app.catalogDisplayName('Color','Ideal'),'Skipper Quality');
    expect(app.optionMatches('Color','Skipper','Skipper Calibrated'),isTrue);
    expect(app.optionMatches('Profile','Skipper Refined','Skipper Refined'),isTrue);
    expect(app.optionMatches('Profile','Skipper Ideal','Skipper Quality'),isTrue);
    expect(app.preferredOpeningProfile({'defaultProfile':'Skipper Balanced'}),'Skipper Balanced');
    expect(app.preferredOpeningProfile({'defaultProfile':'Skipper Refined'}),'Skipper Refined');
    expect(app.preferredOpeningProfile({}),'Skipper Refined');
  });
}
