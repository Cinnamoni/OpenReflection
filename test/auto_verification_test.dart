// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  test('Shortlists protect the leader and the baseline within each budget',(){
    for(final budget in [3,5,6,8]){
      final ids=app.autoNativeCandidates([9,8,7,6,5,4,3,2,1,0],[5,6,5,4,11],budget);
      expect(ids.take(3),[9,0,8]);
      expect(ids.length,budget);
      expect(ids.toSet().length,budget);
      expect(ids, isNot(contains(11)));
    }
    expect(app.autoNativeCandidates([2],[],5),[2]);
    expect(app.autoClearLead([91,90,80],4),isFalse);
    expect(app.autoClearLead([92,83,70],4),isTrue);
    expect(app.autoClearLead([58,42,12],4),isFalse);
  });
  test('Native colour quality complements existing four risk penalties',(){
    expect(app.autoVerifiedScore(80,[0,0,0,0]),80);
    expect(app.autoVerifiedScore(80,[0,0,0,0,100]),85);
    expect(app.autoVerifiedScore(80,[1,0,0,0,100]),77);
    expect(app.autoVerifiedScore(80,[0,0,0,0,double.nan]),80);
  });
  test('Physical feedback is bounded, reversible and directionally correct',(){
    final positive=app.frameCorrections('[{"rating":"Too dark"},{"rating":"Washed out"}]');
    final negative=app.frameCorrections('[{"rating":"Too bright"},{"rating":"Too saturated"}]');
    const recipe={'Brightness':12,'Saturation':120};
    expect(app.framePreferenceShift(positive,recipe,null),inInclusiveRange(.1,3));
    expect(app.framePreferenceShift(negative,recipe,null),inInclusiveRange(-3,-.1));
    expect(app.frameCorrections('invalid'),[0,0,0]);
    expect(app.frameCorrections('[]'),[0,0,0]);
    expect(app.framePreferenceShift(app.frameCorrections('[{"rating":"Too grainy"}]'),recipe,[0,0,.1,0,.9,0]),isPositive);
  });
}
