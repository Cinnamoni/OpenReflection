// SPDX-License-Identifier: GPL-3.0-only
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Desktop divider hover keeps hit bounds and continuous edits freeze panel movement',(tester)async{
    tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    var layout=const app.DesktopWorkspaceLayout();
    bool editing=false;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(builder:(_,setState){
      update=setState;
      return app.DesktopWorkspaceShell(layout:layout,navigation:const SizedBox(),inspector:const SizedBox(),
        canvas:const SizedBox(),filmstrip:const SizedBox(),status:const SizedBox(),continuousEdit:editing,
        onLayoutChanged:(next)=>setState(()=>layout=next),onLayoutSettled:(){});
    }))));
    final divider=find.byKey(const ValueKey('windows-navigation-divider'));
    final mark=find.byKey(const ValueKey('windows-divider-highlight-true'));
    final initial=tester.getRect(divider);
    final mouse=await tester.createGesture(kind:PointerDeviceKind.mouse);
    await mouse.addPointer(location:tester.getCenter(divider));await tester.pump();
    await tester.pump(const Duration(milliseconds:60));
    expect(tester.getRect(divider),initial);
    expect(tester.getSize(mark).width,inInclusiveRange(1,3));
    await tester.pumpAndSettle();
    expect(tester.getSize(mark).width,3);
    await mouse.removePointer();
    await tester.tap(find.byKey(const ValueKey('windows-toggle-navigation')));
    await tester.pump();await tester.pump(const Duration(milliseconds:40));
    update(()=>editing=true);await tester.pump();
    final canvas=find.byKey(const ValueKey('windows-canvas-pane'));
    final frozen=tester.getRect(canvas);
    await tester.pump(const Duration(milliseconds:400));
    expect(tester.getRect(canvas),frozen);
    update(()=>editing=false);await tester.pumpAndSettle();
    expect(tester.getRect(canvas).width,greaterThanOrEqualTo(frozen.width));
  });
}
