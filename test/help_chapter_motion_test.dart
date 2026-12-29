// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/help_fixture.dart';

void main(){
  final f=HelpFixture();
  for(final (mode,constrained,reduced,accessible,code,large) in [
    ('Full',false,false,false,'en',false),('Full',false,false,false,'ar',true),
    ('Full',false,true,false,'en',false),('Off',false,false,false,'en',false),
    ('Minimal',false,false,false,'en',false),('Adaptive',false,false,false,'en',false),
    ('Adaptive',true,false,false,'en',false),(null,false,false,true,'en',false),
    ('Full',false,false,false,'fr',true),
  ])testWidgets('Help chapters change directionally with one new guide and stable controls ($mode,$constrained,$reduced,$accessible,$code)',(tester)async{
    f.viewport(tester,large?const Size(320,780):const Size(390,844),scale:large?2:1);
    app.selectAppLanguage(code);app.appearance.value=large?'Light':'Dark';
    addTearDown(()=>app.selectAppLanguage('en'));
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced,accessibleNavigation:accessible);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    f.calls.clear();
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      f.calls.add(call);
      if(call.method=='settings')return {'hardware':'skipper','presets':'{}','appearance':large?'Light':'Dark',
        if(mode!=null)'animationMode':mode,if(constrained)'motionConstrained':true};
      if(call.method=='catalog')return {'Profile':['Default'],'Color':['Off','Skipper'],'Dither':['Profile default'],
        'Texture':['Off'],'Filter':['Natural'],'defaultColor':1};
      if(call.method=='setting')return true;
      return null;
    });
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(large?Brightness.light:Brightness.dark),
      builder:(_,child)=>Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
      home:const app.Workspace(null,null)));
    await tester.pumpAndSettle();
    await f.visibleTap(tester,find.byKey(const ValueKey('settings-category-help')));
    final beforeCalls=f.calls.length;
    // Begin with the penultimate chapter, then advance to the final chapter:
    // the button needs to reserve the largest translated final label.
    await f.visibleTap(tester,find.byKey(const ValueKey('help-guide-frame')));
    Finder pager(String id)=>find.byKey(ValueKey('help-scenes-$id'));
    final old=pager('frame'),newPage=pager('transfer');
    final read=find.byKey(const ValueKey('help-read-steps'));
    final next=find.byKey(const ValueKey('help-next-slide'));
    final previous=find.byKey(const ValueKey('help-previous-guide'));
    final startRect=tester.getRect(old),nextRect=tester.getRect(next),readRect=tester.getRect(read);
    final sign=code=='ar'?-1.0:1.0;
    final animate=!reduced&&!accessible&&(mode=='Full'||mode=='Adaptive'&&!constrained);
    expect(tester.getRect(old),startRect,reason:'No chapter motion on initial open');
    final oldController=tester.widget<PageView>(old).controller!;
    oldController.jumpToPage(tester.widget<PageView>(old).childrenDelegate.estimatedChildCount!-1);
    await tester.pumpAndSettle();
    final nextGuide=find.byKey(const ValueKey('help-next-guide'));
    expect(tester.getRect(nextGuide),nextRect);
    Future<void> capture(String phase)async{
      final dir=Platform.environment['OPENREFLECTION_HELP_CHAPTER_CAPTURE'];
      if(dir==null||mode!='Full'||reduced||!['en','ar'].contains(code))return;
      await tester.runAsync(()async{
        final layer=tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        final image=await layer.toImage(Offset.zero&tester.view.physicalSize);
        try{await File('$dir/$code-$phase.png').writeAsBytes((await image.toByteData(format:ui.ImageByteFormat.png))!.buffer.asUint8List());}
        finally{image.dispose();}
      });
    }
    await capture('old');
    await tester.tap(nextGuide);await tester.pump();
    expect(old,findsNothing);expect(newPage,findsOneWidget);
    expect(find.byKey(const ValueKey('help-title-transfer')),findsOneWidget);
    expect(find.byKey(const ValueKey('help-title-frame')),findsNothing);
    final first=tester.getRect(newPage);
    print('CHAPTER $code $mode first=$first old=$startRect');
    expect(first.left-startRect.left,animate?closeTo(sign*12,.1):0);
    expect(first.size,startRect.size);expect(tester.getRect(next),nextRect);expect(tester.getRect(read),readRect);
    expect(next.hitTestable(),findsOneWidget);expect(previous.hitTestable(),findsOneWidget);
    await capture('start');
    await tester.pump(const Duration(milliseconds:45));
    final mid=tester.getRect(newPage);
    if(animate)expect((mid.left-startRect.left)*sign,inExclusiveRange(0,12));
    else expect(mid.left,startRect.left);
    expect(tester.getRect(next),nextRect);expect(tester.getRect(read),readRect);
    await capture('middle');
    // Pointer input interrupts rather than moving the content under a finger.
    final touch=await tester.startGesture(tester.getCenter(newPage));await tester.pump();
    expect(tester.getRect(newPage),startRect);await touch.cancel();await tester.pumpAndSettle();
    await capture('settled');
    await tester.tap(previous);await tester.pump();
    expect(old,findsOneWidget);expect(newPage,findsNothing);
    expect(tester.getRect(old).left-startRect.left,animate?closeTo(-sign*12,.1):0);
    expect(tester.getRect(next),nextRect);expect(tester.getRect(read),readRect);
    // An immediate page request settles the chapter arrival before the
    // existing continuous PageView motion starts.
    await tester.tap(next);await tester.pump();
    expect(tester.getRect(old),startRect);
    await tester.pumpAndSettle();
    final controller=tester.widget<PageView>(old).controller!;
    expect(controller.page,1);
    await f.visibleTap(tester,find.byKey(const ValueKey('help-previous-slide')));
    expect(controller.page,0);
    await f.visibleTap(tester,read);
    expect(find.byKey(const ValueKey('help-document-scroll')),findsOneWidget);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(tester.getRect(old),startRect);expect(controller.page,0);
    expect(f.calls.length,beforeCalls);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
