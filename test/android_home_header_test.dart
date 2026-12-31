// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final fixtures=HomeRefinementFixture();
  for(final (viewport,scale,language,cutout) in [
    (const Size(393,851),1.0,'en',false),
    (const Size(360,780),2.0,'en',true),
    (const Size(320,780),2.0,'ar',true),
  ]){
    testWidgets('Android Home title and commands fit $viewport / $scale / $language',(tester)async{
      fixtures.size(tester,viewport,scale:scale);
      final padding=cutout?const FakeViewPadding(left:18,top:32,right:10,bottom:24):const FakeViewPadding();
      tester.view.padding=padding;
      tester.view.viewPadding=padding;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      fixtures.mock(code:language,count:20);
      app.main();
      await tester.pumpAndSettle();

      final title=find.text('OpenReflection');
      final paragraph=tester.renderObject<RenderParagraph>(title);
      expect(paragraph.textScaler.scale(20),closeTo(20*scale,.01),
        reason:'Do not let AppBar clamp Home accessibility text to 134%.');
      final bounds=tester.getRect(title);
      final boxes=paragraph.getBoxesForSelection(const TextSelection(baseOffset:0,extentOffset:14));
      expect(boxes,isNotEmpty);
      for(final box in boxes){
        expect(box.left,greaterThanOrEqualTo(-.5));
        expect(box.right,lessThanOrEqualTo(bounds.width+.5));
        expect(box.top,greaterThanOrEqualTo(-.5));
        expect(box.bottom,lessThanOrEqualTo(bounds.height+.5));
      }
      expect(paragraph.didExceedMaxLines,isFalse);
      final bar=tester.getRect(find.byType(AppBar).first);
      if(scale==1){
        expect(bar.height,kToolbarHeight,reason:'Normal S22 Home artwork starts at the same height.');
      }else{
        expect(bar.height,greaterThan(kToolbarHeight+padding.top));
      }

      final actions=[
        find.byWidgetPredicate((widget)=>widget is IconButton&&widget.tooltip==app.tr('Settings')),
        find.byKey(const ValueKey('home-windows-nfc')),
        find.byKey(const ValueKey('home-language')),
      ];
      for(final action in actions){
        expect(action.hitTestable(),findsOneWidget);
        final rect=tester.getRect(action);
        expect(rect.width,greaterThanOrEqualTo(48));
        expect(rect.height,greaterThanOrEqualTo(48));
        expect(rect.left,greaterThanOrEqualTo(padding.left));
        expect(rect.right,lessThanOrEqualTo(viewport.width-padding.right));
        expect(rect.top,greaterThanOrEqualTo(padding.top));
        expect(rect.bottom,lessThanOrEqualTo(bar.bottom));
        expect(rect.overlaps(bounds),isFalse);
      }
      expect(bounds.top,greaterThanOrEqualTo(padding.top));
      expect(bounds.bottom,lessThanOrEqualTo(bar.bottom));
      expect(bounds.left,greaterThanOrEqualTo(padding.left));
      expect(bounds.right,lessThanOrEqualTo(viewport.width-padding.right));
      expect(tester.getTopLeft(find.byKey(const ValueKey('home-dashboard'))).dy,
        greaterThanOrEqualTo(bar.bottom));
      expect(tester.getRect(find.byKey(const ValueKey('home-dashboard'))).bottom,
        lessThanOrEqualTo(viewport.height-padding.bottom));
      await tester.longPress(title);
      await tester.pumpAndSettle();
      expect(find.text(app.tr('Preview timing')),findsOneWidget);
      expect(fixtures.calls.where((call)=>['pick','render','draft','saveProject','openProject'].contains(call.method)),isEmpty);
      expect(tester.takeException(),isNull);
    });
  }
}
