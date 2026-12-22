// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('All experimental modes occupy their own collection and remain searchable',(){
    for(final name in app.experimentalDithers){
      expect(app.collectionFor('Dither',name),'Experimental');
      expect(app.optionMatches('Dither',name,name),isTrue);
      expect(app.optionDescription('Dither',name),contains('Experimental'));
    }
    expect(app.experimentalDithers.length,10);
    expect(app.finishRank('Riemersma',0),greaterThan(app.finishRank('Stucki',100)));
    expect(app.unavailableControl('Smart strength','Riemersma'),isNull);
    expect(app.unavailableControl('Edges','Burkes'),isNull);
    expect(app.unavailableControl('Edges','Arithmetic ADD'),isNotNull);
  });
  test('Classic Studio and Flutter use the same English names for every catalogue key',(){
    final source=File('lib/catalog_names.dart').readAsStringSync();
    final java=File('android/app/src/main/java/org/openreflection/handoff/DisplayNames.java').readAsStringSync();
    final previous=app.norwegian;
    app.norwegian=false;
    addTearDown(()=>app.norwegian=previous);
    final categories={'Profile':1,'Color':5,'Dither':4};
    for(final category in categories.keys){
      final section=source.split("  '$category':{\n")[1].split('  },')[0];
      final native=java.split("if(tab==${categories[category]})switch(name){\n")[1].split('        }')[0];
      final names=RegExp(r"'([^']+)':'([^']+)'").allMatches(section);
      final seen=<String>{};
      expect(names.length,greaterThanOrEqualTo(category=='Profile'?20:category=='Color'?25:45));
      for(final match in names){
        final old=match[1]!,label=match[2]!;
        expect(seen.add(label),isTrue,reason:'Unique $category display names');
        expect(app.optionName(category,old,false),label);
        expect(app.optionName(category,old,true),label);
        expect(native,contains('case "$old":return "$label";'));
        expect(app.optionMatches(category,old,old),isTrue);
        expect(app.optionMatches(category,old,label),isTrue);
        expect(app.optionDescription(category,old),isNotEmpty);
      }
    }
    expect(app.optionName('Looks','Anime',false),'Anime',reason:'User look names are not renamed');
    expect(app.optionMatches('Dither','Adaptive','Detailed'),isTrue);
    expect(app.optionMatches('Dither','Adaptive','Adaptive regional'),isTrue);
    expect(app.optionMatches('Dither','Adaptive ordered','Clean'),isTrue);
    expect(app.optionMatches('Color','Adaptive','Regional Diffusion'),isFalse);
  });
  test('Derivative origin matches the active base; independent tables have no inherited origin',(){
    final previous=app.norwegian;
    app.norwegian=false;
    addTearDown(()=>app.norwegian=previous);
    expect(app.optionDescription('Color','Adaptive',derivativeBase:'Official'),endsWith('Based on Reflection Default v2'));
    expect(app.optionDescription('Color','Reduced',derivativeBase:'My Frame'),endsWith('Based on My Calibration'));
    expect(app.optionDescription('Color','Landscape',derivativeBase:'Standard'),endsWith('Based on Prism 6'));
    for(final standalone in ['Standard','Standard+','Skipper','My Frame','Skin Natural','Official','Enhanced Official','Imported','PhotoPainter','ESP32 Spectra E6','Paperlesspaper DKE 13.3','Off']){
      expect(app.optionDescription('Color',standalone,derivativeBase:'Official'),isNot(contains('Based on')));
    }
    app.norwegian=true;
    expect(app.optionName('Dither','Skipper Balanced',false),'Hybriddiffusjon');
    expect(app.optionName('Profile','Skipper Balanced',true),'Skipper Balansert');
    expect(app.optionDescription('Color','Adaptive',derivativeBase:'My Frame'),endsWith('Basert på Min kalibrering'));
    expect(app.optionMatches('Profile','People','Portrett'),isTrue);
    expect(app.optionMatches('Profile','People','Portrait'),isTrue);
  });
  test('Profile grouping does not change renderer keys',(){
    expect(app.collectionFor('Profile','Skipper Balanced'),'Everyday');
    expect(app.collectionFor('Profile','Skipper Anime'),'Skipper');
    expect(app.collectionFor('Profile','Paperless'),'External calibrations');
    expect(app.collectionFor('Profile','Cel Shade'),'Illustration');
    expect(app.collectionFor('Profile','Nature'),'Photography');
    final c={'Profile':['Default','Anime','Skipper Balanced'],
      'Color':['Off','Standard','Skipper'],'Dither':['Profile default','Skipper Balanced'],'defaultColor':1};
    final edit=app.openingPhotoDefaults(c,'Skipper Balanced');
    expect(edit['Profile'],2);expect(edit['Color'],2);expect(edit['Dither'],1);
    expect(edit,app.sceneRecipe('Skipper Balanced',c,app.editorDefaults(1)));
  });
}
