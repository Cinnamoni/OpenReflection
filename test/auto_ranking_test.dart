// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Skipper drafts compare four methods on the same compatible color table',(){
    final catalog=<String,dynamic>{
      'Color':['Off','Standard','Skipper','Imported'],
      'Profile':['Default','Anime','Skipper Balanced','Skipper Stronger Fills','Skipper Stock Approx'],
      'Dither':['Profile default','Official','Skipper Balanced','Skipper Stronger Fills','ErrorDiffusion Approx'],
      'animeCameraImport':true,
    };
    for(final c in [2,3]){
      final drafts=app.skipperAutoDrafts(catalog,{...app.editorDefaults(c),'zoom':2,'@x0':18});
      expect(drafts.map((e)=>e['Dither']),[2,3,4,1]);
      expect(drafts.last['Profile'],1);
      for(final recipe in drafts){
        expect(recipe['Color'],c);
        expect(recipe['Strength'],100);
        expect(recipe['Edge damping'],0);
        expect(recipe['Sharpening'],0);
        expect(recipe['zoom'],2);
        expect(recipe['@x0'],18);
      }
    }
    expect(app.skipperAutoDrafts(catalog,app.editorDefaults(0)),isEmpty);
    expect(app.skipperAutoDrafts(catalog,app.editorDefaults(1)),isEmpty);
    catalog['animeCameraImport']=false;
    expect(app.skipperAutoDrafts(catalog,app.editorDefaults(3)),isEmpty);
  });

  test('One repeatable variation leaves framing and edits alone',(){
    final base={...app.editorDefaults(1),'@x0':8};
    for(var i=0;i<12;i++){
      final a=app.controlledAutoDraft(base,i,text:false);
      expect(a,app.controlledAutoDraft(base,i,text:false));
      expect(a.keys.where((k)=>a[k]!=base[k]).length,1);
      expect(a['@x0'],8);
      expect(app.autoDraftKey(a),app.autoDraftKey(Map.fromEntries(a.entries.toList().reversed)));
    }
  });

  test('Native shadow penalties defeat visibly worse drafts without rewarding crush',(){
    expect(app.autoNativeScore(81,[0,0,0,0]),81);
    expect(app.autoNativeScore(82,[.6,0,0,0]),lessThan(81));
    expect(app.autoNativeScore(81,[0,0,0,1]),lessThan(app.autoNativeScore(81,[.2,0,0,0])));
    expect(app.autoNativeScore(81,[double.nan,0,0,0]),81);
  });
}
