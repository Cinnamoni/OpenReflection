// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final fixture=HelpFixture();
  Future<void> open(WidgetTester tester, Size size, {double scale=1,bool reduced=false})async{
    fixture.viewport(tester,const Size(390,844));
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await fixture.openSettings(tester);
    await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await fixture.visibleTap(tester,find.text('Getting started'));
    tester.view.physicalSize=size;
    tester.platformDispatcher.textScaleFactorTestValue=scale;
    await tester.pumpAndSettle();
  }
  for(final (size,scale) in [(const Size(640,360),1.0),(const Size(640,360),2.0),(const Size(390,844),1.0)])
  testWidgets('Original tour keeps the illustration and heading visible ($size, scale=$scale)',(tester)async{
    await open(tester,size,scale:scale);
    final pager=find.descendant(of:find.byType(app.WelcomeTour),matching:find.byType(PageView));
    final icon=find.byIcon(Icons.add_photo_alternate_outlined),heading=find.text('Choose photo');
    final body=find.text('Choose one picture from your phone. You can try edits without changing the original.');
    final view=tester.getRect(pager);
    print('TOUR $size $scale view=$view icon=${tester.getRect(icon)} heading=${tester.getRect(heading)} body=${tester.getRect(body)}');
    expect(view.contains(tester.getRect(icon).center),isTrue);
    expect(view.contains(tester.getRect(heading).topCenter),isTrue);
    if(scale==1)expect(tester.getRect(body).bottom,lessThanOrEqualTo(view.bottom+.1));
    if(scale>1){
      await tester.dragFrom(Offset(tester.getRect(body).center.dx,view.bottom-18),const Offset(0,-600));
      await tester.pumpAndSettle();
    }else{await tester.ensureVisible(body);await tester.pumpAndSettle();}
    final end=tester.getRect(body).bottomCenter;
    expect(end.dy,inInclusiveRange(view.top,view.bottom+.1));
    if(scale==1)expect(body.hitTestable(),findsOneWidget);
    expect(find.text('Next').hitTestable(),findsOneWidget);
    expect(find.text('Skip').hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Reduced motion advances directly to the next original slide',(tester)async{
    await open(tester,const Size(390,844),reduced:true);
    final pager=find.descendant(of:find.byType(app.WelcomeTour),matching:find.byType(PageView));
    final controller=tester.widget<PageView>(pager).controller!;
    await tester.tap(find.text('Next'));await tester.pump();
    print('TOUR reduced page=${controller.page}');
    expect(controller.page,1);
    expect(tester.getSize(find.byKey(const ValueKey('tour-dot-1'))).width,30);
    expect(find.text('Frame your photo').hitTestable(),findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
  });
  testWidgets('Page indicator follows real swipes with a fixed total width',(tester)async{
    await open(tester,const Size(390,844));
    final pager=find.descendant(of:find.byType(app.WelcomeTour),matching:find.byType(PageView));
    final controller=tester.widget<PageView>(pager).controller!;
    Finder dot(int i)=>find.byKey(ValueKey('tour-dot-$i'));
    double width(int i)=>tester.getSize(dot(i)).width-8;
    double extent()=>tester.getRect(dot(4)).right-tester.getRect(dot(0)).left;
    final start=extent();
    expect(width(0),22);expect(width(1),8);
    final gesture=await tester.startGesture(tester.getCenter(pager));
    await gesture.moveBy(const Offset(-130,0));await tester.pump();
    expect(controller.page,inExclusiveRange(0,1));
    expect(width(0),inExclusiveRange(8,22));
    expect(width(1),inExclusiveRange(8,22));
    expect(extent(),closeTo(start,.01));
    await gesture.up();await tester.pumpAndSettle();
    final before=controller.page!.round();
    expect(width(before),22);
    await tester.tap(find.text('Next'));await tester.pump();
    await tester.pump(const Duration(milliseconds:50));
    expect(controller.page,inExclusiveRange(before,before+1));
    expect(width(before),inExclusiveRange(8,22));
    expect(width(before+1),inExclusiveRange(8,22));
    expect(extent(),closeTo(start,.01));
    await tester.pumpAndSettle();
    expect(controller.page,before+1);
    expect(width(before+1),22);
    expect(tester.takeException(),isNull);
  });

  testWidgets('Landscape tour keeps translated controls readable in Light and RTL',(tester)async{
    fixture.viewport(tester,const Size(390,844));
    app.selectAppLanguage('ar');addTearDown(()=>app.selectAppLanguage('en'));
    fixture.mockSettings(appearance:'Light');
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      builder:(_,child)=>Directionality(textDirection:TextDirection.rtl,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await fixture.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    await fixture.visibleTap(tester,find.text(app.tr('Getting started')));
    tester.view.physicalSize=const Size(640,360);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    final heading=find.text(app.tr('Choose photo'));
    final icon=find.byIcon(Icons.add_photo_alternate_outlined);
    expect(tester.getRect(icon).left,greaterThan(tester.getRect(heading).right));
    final next=find.text(app.tr('Next')),skip=find.text(app.tr('Skip'));
    expect(next.hitTestable(),findsOneWidget);expect(skip.hitTestable(),findsOneWidget);
    await tester.tap(next);await tester.pumpAndSettle();
    expect(find.text(app.tr('Frame your photo')).hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  for(final language in ['en','ar'])
  testWidgets('Windows welcome tour uses desktop width and bounded actions ($language)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    fixture.viewport(tester,const Size(1280,800));
    app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.WelcomeTour()));
    await tester.pumpAndSettle();
    final heading=find.text(app.tr('Choose photo')),icon=find.byIcon(Icons.add_photo_alternate_outlined);
    final next=find.widgetWithText(FilledButton,app.tr('Next'));
    final skip=find.text(app.tr('Skip'));
    final art=tester.getRect(icon),copy=tester.getRect(heading);
    expect(language=='ar'?art.left-copy.right:copy.left-art.right,greaterThan(0));
    expect(tester.getRect(next).width,lessThan(640));
    expect(tester.getRect(next).height,greaterThanOrEqualTo(34));
    tester.view.physicalSize=const Size(640,360);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(next.hitTestable(),findsOneWidget);expect(skip.hitTestable(),findsOneWidget);
    expect(tester.getRect(next).bottom,lessThanOrEqualTo(360));
    await tester.tap(next);await tester.pumpAndSettle();
    expect(find.text(app.tr('Frame your photo')).hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
