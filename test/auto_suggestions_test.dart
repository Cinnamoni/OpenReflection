// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Refine preserves the starting recipe, geometry and locked controls',(){
    final base=<String,num>{'Brightness':58,'Saturation':110,'Contrast':100,'x':9};
    final rows=app.autoVariations(base,'Refine',{'Brightness','Framing'});
    expect(rows.first,base);
    expect(rows.length,5);
    expect(rows.map(app.autoDraftKey).toSet().length,5);
    for(final row in rows.skip(1)){
      expect(row['Brightness'],58);
      expect(row['x'],9);
      expect(base.keys.where((key)=>row[key]!=base[key]),hasLength(1));
    }
    expect(base['Contrast'],100);
  });
  test('Guided recipes clamp and remove duplicate or blocked variations',(){
    final base=<String,num>{'Brightness':58,'Shadows':100,'Saturation':200};
    final rows=app.autoVariations(base,'Too dark',{});
    expect(rows.map((r)=>r['Brightness']),[58,60]);
    expect(app.autoVariations(base,'Weak colours',{}),[base]);
    expect(app.autoVariations(base,'Too dark',{'Brightness'}),[base]);
  });
  test('Inspection ignores alpha and ranks separated areas by colour change',(){
    final a=Uint8List(90*120*4),b=Uint8List(a.length);
    for(int i=3;i<b.length;i+=4){b[i]=255;}
    expect(app.autoRegions(a,b),isEmpty);
    for(int y=0;y<15;y++){
      for(int x=0;x<15;x++){
        for(int cell=0;cell<4;cell++){
          b[4*((y+30*cell)*90+x)]=200-cell*30;
        }
      }
    }
    final points=app.autoRegions(a,b);
    expect(points.map((p)=>p.dy),[.5/8,2.5/8,4.5/8]);
    expect(points.every((p)=>p.dx==.5/6),isTrue);
  });
}
