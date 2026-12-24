// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart';

void main(){
  test('Experimental tables keep independent IDs and brightness on restore',(){
    final colours=List<String>.filled(43,'');
    colours[0]='Off';
    colours[40]='Skipper';
    colours[41]='Ideal';
    colours[42]='Skipper Refined';
    final catalog={
      'Color':colours,'Profile':['Default'],'Dither':['Profile default'],
      'Texture':['Off'],'Filter':['Off'],
    };
    expect(catalogOptionIds('Color',colours),[0,40,41,42]);
    for(final id in [41,42]){
      final key=tableBrightnessKey(id);
      final saved={'Color':id,key:8};
      final edit=restoreEdit(migrateLook(saved,catalog),editorDefaults(40),catalog);
      expect(edit['Color'],id);
      expect(edit[key],8);
      expect(edit[tableBrightnessKey(40)],0);
      expect(collectionFor('Color',colours[id]),'Experimental');
    }
  });
}
