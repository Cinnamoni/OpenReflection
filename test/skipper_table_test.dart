// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart';

void main(){
  test('Skipper has a stable independent colour ID and neutral brightness',(){
    final colours=List<String>.filled(41,'');
    colours[0]='Off';colours[1]='Standard';colours[35]='Imported';
    colours[39]='My Frame';colours[40]='Skipper';
    final catalog={
      'Color':colours,'Profile':['Default'],'Dither':['Profile default'],
      'Texture':['Off'],'Filter':['Off'],
    };
    final key=tableBrightnessKey(40);
    expect(tableLevels[key],[-15,15,0]);
    final base=editorDefaults(1);
    final restored=restoreEdit({'Color':40,key:9},base,catalog);
    expect(restored['Color'],40);
    expect(restored[key],9);
    expect(restored[tableBrightnessKey(35)],0);
    expect(migrateLook({'Color':40},catalog)['Color'],40);
    expect(migrateLook({'Color':39},catalog)['Color'],39);
    expect(migrateLook({'Color':35},catalog)['Color'],35);
  });
}
