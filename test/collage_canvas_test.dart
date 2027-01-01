import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('both frame orientations keep all eleven templates inside the panel',(){
    for(final canvas in [const Size(1200,1600),const Size(1600,1200)]){
      for(int count=2;count<=12;count++){
        for(int style=0;style<11;style++){
          final frames=app.collagePlan(count,style,42,20,0,canvas:canvas);
          expect(frames,hasLength(count));
          for(final item in frames){
            expect(item.photo.isEmpty,isFalse);
            expect(item.frame.left,greaterThanOrEqualTo(0));
            expect(item.frame.top,greaterThanOrEqualTo(0));
            expect(item.frame.right,lessThanOrEqualTo(canvas.width));
            expect(item.frame.bottom,lessThanOrEqualTo(canvas.height));
          }
        }
      }
    }
  });
}
