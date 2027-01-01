// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show SemanticsAction, SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (viewport,scale,language,cutout,name) in [
    (const Size(393,851),1.0,'en',false,'Soft evening light with cool blue shadows and delicate detail'),
    (const Size(320,780),2.0,'ar',true,'إضاءة المساء الهادئة مع درجات ألوان زرقاء ناعمة وتفاصيل دقيقة'),
  ])testWidgets('Android Home favourite look names remain readable ($language)',(tester)async{
    f.size(tester,viewport,scale:scale);
    final padding=cutout?const FakeViewPadding(left:18,top:32,right:10,bottom:24):const FakeViewPadding();
    tester.view.padding=padding;tester.view.viewPadding=padding;
    addTearDown(tester.view.resetPadding);addTearDown(tester.view.resetViewPadding);
    final calls=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
          'Filter':['Natural'],'projectTags':'{}','languageCode':language};
        case 'settings':return {'presets':jsonEncode({'Dawn':{'Color':1},name:{'Color':1}}),
          'hardware':'skipper','animationMode':'Off'};
        case 'claimLaunchAnimation':return false;
        case 'projects':return [['a',1700000000000,f.png],['b',1699990000000,f.png]];
        case 'list':return [];
        case 'pick':return false;
      }
      return null;
    });
    final semantics=tester.ensureSemantics();
    try{
      app.main();await tester.pumpAndSettle();
      final dashboard=find.byKey(const ValueKey('home-dashboard'));
      final vertical=find.descendant(of:dashboard,matching:find.byType(Scrollable)).first;
      Future<void> reveal(Finder target)async{
        if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,120,scrollable:vertical);
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
      }
      final short=find.widgetWithText(ActionChip,'Dawn'),long=find.widgetWithText(ActionChip,name);
      await reveal(short);
      final shortBounds=tester.getRect(short);
      print('Short saved look geometry $language: ${shortBounds.size}');
      // These are the original chip dimensions on the pinned Ahem widget
      // runner, captured before correcting the long name. Short labels
      // must retain their compact touch-first layout.
      expect(shortBounds.width,closeTo(language=='ar'?154.4:97.3,.2));
      expect(shortBounds.height,language=='ar'?64:48);
      await reveal(long);
      final bounds=tester.getRect(long),label=find.descendant(of:long,matching:find.text(name));
      final paragraph=tester.renderObject<RenderParagraph>(label);
      final labelBounds=tester.getRect(label);
      print('Long saved look geometry $language: chip=${bounds.size}, label=${labelBounds.size}');
      expect(bounds.height,greaterThanOrEqualTo(48));
      expect(bounds.width,greaterThanOrEqualTo(48));
      expect(bounds.left,greaterThanOrEqualTo(padding.left));
      expect(bounds.right,lessThanOrEqualTo(viewport.width-padding.right));
      expect(Directionality.of(tester.element(label)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
      // A selection covering a whole wrapped line may include non-painted
      // trailing whitespace beyond its edge. Inspect each non-whitespace
      // character instead; the chip default can clip actual glyphs even
      // when didExceedMaxLines is false.
      final boxes=RegExp(r'\S',unicode:true).allMatches(name).expand((match)=>
        paragraph.getBoxesForSelection(TextSelection(baseOffset:match.start,extentOffset:match.end))).toList();
      expect(boxes,isNotEmpty);
      for(final box in boxes){
        expect(box.left,greaterThanOrEqualTo(-.5));
        expect(box.right,lessThanOrEqualTo(labelBounds.width+.5));
        expect(box.top,greaterThanOrEqualTo(-.5));
        expect(box.bottom,lessThanOrEqualTo(labelBounds.height+.5));
      }
      expect(boxes.map((box)=>box.top).toSet().length,greaterThan(1));
      expect(paragraph.didExceedMaxLines,isFalse);
      expect(labelBounds.height,greaterThan(tester.getSize(find.descendant(of:short,matching:find.text('Dawn'))).height));
      expect(tester.getRect(short).overlaps(bounds),isFalse);
      final node=tester.getSemantics(long),data=node.getSemanticsData();
      expect(data.label,name);
      expect(data.hasFlag(SemanticsFlag.isButton),isTrue);
      expect(data.hasAction(SemanticsAction.tap),isTrue);
      calls.clear();
      tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(calls.where((m)=>m=='pick'),hasLength(1));
      expect(calls.where((m)=>['render','draft','saveProject','openProject','projectTags','libraryEdit'].contains(m)),isEmpty);
      expect(dashboard,findsOneWidget);
      expect(tester.takeException(),isNull);
    }finally{semantics.dispose();}
  },variant:TargetPlatformVariant.only(TargetPlatform.android));
}
