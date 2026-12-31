// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();app.selectAppLanguage('en');});
  final native=File('android/app/src/main/java/org/openreflection/handoff/ArchivedOptions.java').readAsStringSync();
  List<String> keys(String field)=>RegExp(r'"([^"]+)"')
    .allMatches(native.split('$field = Arrays.asList(').last.split(');').first)
    .map((m)=>m[1]!).toList();
  final retired=keys('PROFILES'),tables=keys('COLORS');
  final profiles=['Default',...retired,'Skipper Balanced','Skipper Ideal','Skipper Refined',
    'Skipper Vivid','Skipper Smooth','Anime Optimized','Photos','Art','Grayscale','1-bit Colour'];
  final colours=['Off',...tables,'Neon Contrast','Landscape','Skipper Refined','Skipper','Ideal','Skipper Smooth'];
  final catalog={
    'Profile':profiles,'Color':colours,'archivedProfiles':retired,'archivedColors':tables,
    'Dither':['Profile default','Skipper Balanced','Grayscale Diffusion','Neon Balance','Pastel Balance'],
    'Mono':['Profile default','Adaptive'],'Texture':['Off'],'Filter':['Off'],
    'defaultColor':colours.indexOf('Skipper Refined'),
  };
  test('Archive is category specific and leaves native IDs intact',(){
    expect(retired.map((n)=>app.catalogDisplayName('Profile',n)),unorderedEquals([
      'Anime Classic','Cel Animation','Portrait','Landscape','Ocean','Manga Mono',
      'Golden Hour','Forest','Floral','Shadow Recovery','Graphic Poster',
      'Skipper Textured','Skipper Illustration','Neon','Pastel Balanced',
    ]));
    expect(tables.map((n)=>app.catalogDisplayName('Color',n)),unorderedEquals([
      'Amber Boost','Foliage Boost','Pink & Violet','Shadow Lift','Poster Contrast',
    ]));
    final ids=app.catalogOptionIds('Profile',profiles,catalog:catalog);
    expect(ids.map((i)=>profiles[i]),unorderedEquals(profiles.where((n)=>!retired.contains(n))));
    expect(app.catalogOptionIds('Profile',profiles,pro:false,catalog:catalog).every(ids.contains),isTrue);
    expect(app.desktopColourComparisonIds(catalog,{'Color':1}),[0,6,7,8,9,10,11]);
    expect(app.catalogOptionIds('Dither',catalog['Dither'] as List,catalog:catalog),[0,1,2,3,4]);
    expect(app.effectiveOpeningProfile(catalog,'Nature'),'Skipper Refined');
  });
  test('Saved recipes survive while new suggestions use active choices',(){
    final base=app.editorDefaults(8);
    for(var i=1;i<=retired.length;i++){
      final edit={...base,'Profile':i,'Color':1+i%tables.length,'Dither':1};
      final saved=app.restoreEdit(edit,base,catalog);
      for(final key in ['Profile','Color','Dither']){
        expect(saved[key],edit[key]);
      }
      final next=app.suggestionRecipe(catalog,saved);
      expect(retired, isNot(contains(profiles[next['Profile']!.toInt()])));
      expect(tables, isNot(contains(colours[next['Color']!.toInt()])));
      if(profiles[i]=='Manga')expect(next['Dither'],2);
      expect(saved['Profile'],i);
    }
  });
}
