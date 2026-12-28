// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  Future<void> open(WidgetTester tester,String guide,{String code='en',bool large=false,bool reduced=false,bool accessible=false})async{
    fixture.viewport(tester,large?const Size(320,780):const Size(390,844),scale:large?2:1);
    app.selectAppLanguage(code);addTearDown(()=>app.selectAppLanguage('en'));
    fixture.mockSettings(appearance:large?'Light':'Dark');
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(
      disableAnimations:reduced,accessibleNavigation:accessible);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(large?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await fixture.visibleTap(tester,find.byKey(ValueKey('help-guide-$guide')));
  }
  for(final (code,large) in [('en',false),('ar',true)])
  testWidgets('First Help slide keeps the primary action and viewport stationary while paging ($code)',(tester)async{
    await open(tester,'first',code:code,large:large);
    final pager=find.byKey(const ValueKey('help-scenes-first'));
    final controller=tester.widget<PageView>(pager).controller!;
    final next=find.byKey(const ValueKey('help-next-slide'));
    final before=tester.getRect(next),view=tester.getRect(pager);
    final disabled=find.byKey(const ValueKey('help-previous-disabled'));
    expect(tester.widget<IconButton>(disabled).onPressed,isNull);
    Finder dot(int i)=>find.byKey(ValueKey('help-dot-$i'));
    double width(int i)=>tester.getSize(dot(i)).width-8;
    final count=tester.widget<PageView>(pager).childrenDelegate.estimatedChildCount!;
    double span()=> (tester.getRect(dot(count-1)).center.dx-tester.getRect(dot(0)).center.dx).abs()
      +(tester.getSize(dot(count-1)).width+tester.getSize(dot(0)).width)/2;
    final extent=span();
    expect(width(0),22);expect(width(1),8);
    final gesture=await tester.startGesture(tester.getCenter(pager));
    final direction=controller.position.axisDirection==AxisDirection.left?1.0:-1.0;
    await gesture.moveBy(Offset(direction*30,0));await tester.pump();
    await gesture.moveBy(Offset(direction*70,0));await tester.pump();
    print('HELP swipe $code axis=${controller.position.axisDirection} page=${controller.page}');
    expect(controller.page,inExclusiveRange(0,1));
    expect(width(0),inExclusiveRange(8,22));expect(width(1),inExclusiveRange(8,22));
    expect(span(),closeTo(extent,.01));
    await gesture.cancel();await tester.pumpAndSettle();
    controller.jumpToPage(0);await tester.pumpAndSettle();
    await tester.tap(next);await tester.pump();await tester.pump(const Duration(milliseconds:70));
    expect(controller.page,inExclusiveRange(0,1));
    final mid=tester.getRect(next);
    expect(width(0),inExclusiveRange(8,22));expect(width(1),inExclusiveRange(8,22));
    expect(span(),closeTo(extent,.01));
    await tester.pumpAndSettle();
    print('HELP $code first=$before mid=$mid next=${tester.getRect(next)} view=$view -> ${tester.getRect(pager)}');
    expect(tester.getRect(next),before);
    expect(tester.getRect(pager),view);
    expect(mid,before);
    await tester.tap(find.byKey(const ValueKey('help-previous-slide')));await tester.pumpAndSettle();
    expect(controller.page,0);expect(tester.getRect(next),before);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Long translated last Help action does not resize the artwork viewport',(tester)async{
    await open(tester,'transfer',code:'fr',large:true);
    final pager=find.byKey(const ValueKey('help-scenes-transfer')),pages=tester.widget<PageView>(pager);
    final count=pages.childrenDelegate.estimatedChildCount!;
    pages.controller!.jumpToPage(count-2);await tester.pumpAndSettle();
    final next=find.byKey(const ValueKey('help-next-slide'));
    final before=tester.getRect(next),view=tester.getRect(pager);
    await tester.tap(next);await tester.pumpAndSettle();
    final done=find.byKey(const ValueKey('help-contents'));
    print('HELP French final button=$before -> ${tester.getRect(done)} view=$view -> ${tester.getRect(pager)}');
    expect(tester.getRect(done),before);
    expect(tester.getRect(pager),view);
    expect(done.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  for(final (reduced,accessible) in [(true,false),(false,true)])
  testWidgets('Help Next advances without decorative motion when accessibility requests it (reduced=$reduced,accessible=$accessible)',(tester)async{
    await open(tester,'first',reduced:reduced,accessible:accessible);
    final pager=find.byKey(const ValueKey('help-scenes-first'));
    final controller=tester.widget<PageView>(pager).controller!;
    await tester.tap(find.byKey(const ValueKey('help-next-slide')));await tester.pump();
    print('HELP accessibility reduced=$reduced accessible=$accessible page=${controller.page}');
    expect(controller.page,1);
    expect(find.byKey(const ValueKey('help-previous-slide')).hitTestable(),findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
  });
}
