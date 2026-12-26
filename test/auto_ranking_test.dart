// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Personal Auto learns bounded choices and resets to neutral',(){
    final neutral=List.filled(6,0.0),low=List.filled(6,.1),high=List.filled(6,.9);
    var bias=neutral;
    for(int i=0;i<10;i++)bias=app.updatedAutoBias(bias,low,high);
    expect(bias.every((v)=>v<=1&&v>0),isTrue);
    expect(app.personalAutoScore(70,high,bias),73);
    expect(app.personalAutoScore(70,low,bias),67);
    expect(app.personalAutoScore(70,null,bias),70);
    expect(app.personalAutoScore(70,high,neutral),70);
  });
  test('Fast screening is bounded, unique and keeps reserved candidates',(){
    final ids=app.autoScreenIds(130,40,[0,3,97]);
    expect(ids.length,40);
    expect(ids.toSet().length,40);
    expect(ids,containsAll([0,3,97]));
    expect(ids.last,greaterThan(120));
    expect(app.autoScreenIds(3,40,[0]),[0,1,2]);
  });
  test('Auto locks retain table brightness, mode namespace and framing',(){
    final original={...app.editorDefaults(1),'Profile':3,'Dither':4,'Brightness':9,'zoom':2};
    final draft={...app.editorDefaults(2),'Profile':8,'Dither':7,'Brightness':20,'Saturation':135,'zoom':1};
    final locked=app.autoLockedDraft(draft,original,{'Color','Dither','Brightness','Framing'});
    for(final key in ['Color','Profile','Dither','PC-98','Brightness','zoom',app.tableBrightnessKey(1)]){
      expect(locked[key],original[key]);
    }
    expect(locked['Saturation'],135);
    expect(draft['Color'],2);
    expect(app.autoPreferenceScore('Balanced',72,[1,1,1,1,1,1]),72);
    final smooth=[.6,.9,.2,.6,.95,.8];
    final detailed=[.6,.4,.95,.6,.2,.8];
    expect(app.autoPreferenceScore('Smooth',72,smooth),greaterThan(app.autoPreferenceScore('Smooth',72,detailed)));
    expect(app.autoPreferenceScore('Detailed',72,smooth),lessThan(app.autoPreferenceScore('Detailed',72,detailed)));
  });

  test('Skipper drafts compare surviving methods on the same compatible color table',(){
    final catalog=<String,dynamic>{
      'Color':['Off','Standard','Skipper','Imported'],
      'Profile':['Default','Anime','Skipper Balanced','Skipper Stronger Fills','','Skipper Night Portrait'],
      'Dither':['Profile default','Official','Skipper Balanced','Skipper Stronger Fills','ErrorDiffusion Approx','Skipper Night Portrait'],
      'animeCameraImport':true,
    };
    for(final c in [2,3]){
      final drafts=app.skipperAutoDrafts(catalog,{...app.editorDefaults(c),'zoom':2,'@x0':18});
      expect(drafts.map((e)=>e['Dither']),[2,3,1]);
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
