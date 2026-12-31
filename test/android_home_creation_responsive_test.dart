// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixture=HomeRefinementFixture();
  for(final (viewport,scale,code,paired) in [
    (const Size(393,851),1.0,'en',true),
    (const Size(393,851),2.0,'en',false),
    (const Size(800,1024),2.0,'en',true),
    (const Size(800,1024),2.0,'ar',true),
  ]){
    testWidgets('Android Home creation choices at ${viewport.width} / $scale / $code',(tester)async{
      fixture.size(tester,viewport,scale:scale);
      fixture.mock(code:code,photoPickFailure:'cancel');
      app.main();
      await tester.pumpAndSettle();
      final photo=find.byKey(const ValueKey('home-choose-photo'));
      final collage=find.byKey(const ValueKey('home-create-collage'));
      final a=tester.getRect(photo),b=tester.getRect(collage);
      final direction=Directionality.of(tester.element(photo));
      expect(direction,code=='ar'?TextDirection.rtl:TextDirection.ltr);
      for(final rect in [a,b]){
        expect(rect.width,greaterThanOrEqualTo(48));
        expect(rect.height,greaterThanOrEqualTo(48));
        expect(rect.left,greaterThanOrEqualTo(0));
        expect(rect.right,lessThanOrEqualTo(viewport.width));
      }
      if(paired){
        expect(a.top,closeTo(b.top,.1));
        expect(a.bottom,closeTo(b.bottom,.1));
        if(code=='ar')expect(a.left,greaterThan(b.right));
        else expect(a.right,lessThan(b.left));
      }else{
        expect(a.bottom,lessThan(b.top));
        expect(a.width,closeTo(b.width,.1));
      }
      if(scale==1)expect(a.height,lessThanOrEqualTo(104),
        reason:'Keep S22 artwork visible in the normal Home layout');
      // Both existing creation actions remain reachable; a cancelled
      // single-photo import never enters the rendering or project path.
      await tester.ensureVisible(collage);
      await tester.pumpAndSettle();
      expect(collage.hitTestable(),findsOneWidget);
      await tester.ensureVisible(photo);
      await tester.pumpAndSettle();
      expect(photo.hitTestable(),findsOneWidget);
      await tester.tap(photo);
      await tester.pumpAndSettle();
      expect(fixture.calls.where((call)=>call.method=='pick'),hasLength(1));
      expect(fixture.calls.where((call)=>const {
        'source','render','saveProject','removeProject','remove'
      }.contains(call.method)),isEmpty);
      expect(find.byKey(const ValueKey('home-dashboard')),findsOneWidget);
      expect(tester.getSize(photo),a.size);
      expect(tester.getSize(collage),b.size);
      expect(tester.takeException(),isNull);
    });
  }
}
