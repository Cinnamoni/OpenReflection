// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final code in ['en','ar'])testWidgets('Android saved comparison controls state and name ($code)',(tester)async{
    f.size(tester,const Size(393,851));
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final semantics=tester.ensureSemantics();
    try{
    final proofs=<String>[],edits=<String>[],calls=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
          'projectTags':'{}','languageCode':code};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark','animationMode':'Off'};
        case 'projects':return [for(int i=0;i<2;i++)[['a','b'][i],1700000000000-i*10000,f.png,100,1]];
        case 'libraryIndex':return jsonEncode({'tags':{'a':{'name':'Study a'},'b':{'name':'Study b'}},'photos':[],'trash':[]});
        case 'list':return [];
        case 'libraryEdit':final id=call.arguments as String;edits.add(id);
          return jsonEncode({...app.editorDefaults(1),'Brightness':id=='a'?0:5});
        case 'libraryProof':proofs.add(call.arguments['id'] as String);return f.png;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(app.tr('Manage library')));await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('record-project/a')));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('record-project/b')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,app.tr('Actions')));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile,app.tr('Compare')));await tester.pumpAndSettle();
    expect(proofs,['a','b']);expect(edits,['a','b']);
    final stable=List<String>.of(calls);
    Finder command(String label)=>find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==app.tr(label));
    final reset=command('Reset zoom');
    final toSplit=command('Split comparison');
    expect(reset,findsOneWidget,reason:'The Android reset icon must have an actual translated accessible name.');
    expect(toSplit,findsOneWidget,reason:'The mode action names its destination, not the already-open Compare screen.');
    expect(tester.getSize(reset),const Size(48,48));
    expect(tester.getSize(toSplit),const Size(48,48));
    final initial=List<Rect>.generate(2,(i)=>tester.getRect(find.byType(InteractiveViewer).at(i)));
    final views=find.byType(InteractiveViewer);
    expect(views,findsNWidgets(2));
    final transform=tester.widget<InteractiveViewer>(views.first).transformationController!;
    expect(tester.widget<InteractiveViewer>(views.last).transformationController,same(transform));
    transform.value=Matrix4.identity()..scale(2.0);
    await tester.pump();
    await tester.tap(reset);await tester.pumpAndSettle();
    expect(transform.value.isIdentity(),isTrue);
    expect(List<Rect>.generate(2,(i)=>tester.getRect(views.at(i))),initial);
    const inset=FakeViewPadding(left:18,top:32,right:10,bottom:24);
    tester.view.physicalSize=const Size(320,780);
    tester.view.padding=inset;tester.view.viewPadding=inset;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    for(final button in [reset,toSplit]){
      final rect=tester.getRect(button);
      expect(button.hitTestable(),findsOneWidget);
      expect(rect.width,greaterThanOrEqualTo(48));
      expect(rect.height,greaterThanOrEqualTo(48));
      expect(rect.left,greaterThanOrEqualTo(inset.left));
      expect(rect.right,lessThanOrEqualTo(320-inset.right));
      expect(rect.top,greaterThanOrEqualTo(inset.top));
      final data=tester.getSemantics(button).getSemanticsData();
      expect(data.tooltip,tester.widget<IconButton>(button).tooltip);
    }
    expect(Directionality.of(tester.element(toSplit)),code=='ar'?TextDirection.rtl:TextDirection.ltr);
    await tester.tap(toSplit);await tester.pumpAndSettle();
    expect(command('Side by side'),findsOneWidget);
    expect(toSplit,findsNothing);
    final a=find.widgetWithText(TextButton,'A'),b=find.widgetWithText(TextButton,'B');
    final slider=find.byType(Slider);
    expect(slider.hitTestable(),findsOneWidget);
    final dividerSemantics=tester.getSemantics(find.byKey(const ValueKey('android-library-split-divider'))).getSemanticsData();
    expect(dividerSemantics.label,contains(app.tr('Split comparison')));
    expect(dividerSemantics.hasAction(ui.SemanticsAction.increase),isTrue);
    expect(dividerSemantics.hasAction(ui.SemanticsAction.decrease),isTrue);
    final aNode=find.byKey(const ValueKey('android-library-split-choice-0'));
    final bNode=find.byKey(const ValueKey('android-library-split-choice-1'));
    bool selected(Finder f)=>tester.getSemantics(f).getSemanticsData().hasFlag(ui.SemanticsFlag.isSelected);
    for(final (node,letter) in [(aNode,'A'),(bNode,'B')]){
      final data=tester.getSemantics(node).getSemanticsData();
      expect(data.label,letter);
      expect(data.hasAction(ui.SemanticsAction.tap),isTrue);
      expect(data.hasFlag(ui.SemanticsFlag.isButton),isTrue);
    }
    expect(selected(aNode),isTrue);expect(selected(bNode),isFalse);
    BorderSide outline(Finder control)=>tester.widget<TextButton>(control).style!.side!.resolve({})!;
    expect(outline(a).width,2);expect(outline(a).color,isNot(Colors.transparent));
    expect(outline(b).width,2);expect(outline(b).color,Colors.transparent);
    final aRect=tester.getRect(a),bRect=tester.getRect(b),dividerRect=tester.getRect(slider);
    for(final rect in [aRect,bRect]){
      expect(rect.width,greaterThanOrEqualTo(48));expect(rect.height,greaterThanOrEqualTo(48));
      expect(rect.overlaps(dividerRect),isFalse);
    }
    tester.binding.pipelineOwner.semanticsOwner!.performAction(tester.getSemantics(bNode).id,ui.SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(selected(aNode),isFalse);expect(selected(bNode),isTrue);
    expect(outline(a).color,Colors.transparent);expect(outline(b).color,isNot(Colors.transparent));
    expect(tester.getRect(a),aRect);expect(tester.getRect(b),bRect);
    expect(find.widgetWithText(FilledButton,'${app.tr("Send")} B').hitTestable(),findsOneWidget);
    await tester.tapAt(tester.getRect(slider).centerRight-const Offset(24,0));await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value,isNot(.5));
    transform.value=Matrix4.identity()..scale(2.0);
    await tester.pump();
    await tester.tap(command('Side by side'));await tester.pumpAndSettle();
    expect(transform.value.isIdentity(),isTrue);
    expect(toSplit,findsOneWidget);
    expect(find.widgetWithText(ChoiceChip,'B'),findsOneWidget);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip,'B')).selected,isTrue);
    expect(calls,stable,reason:'Inspection-only actions must not fetch proofs again, render, write or send.');
    expect(tester.takeException(),isNull);
    print('Saved compare $code reset=${tester.getRect(reset)} mode=${tester.getRect(toSplit)} A=$aRect B=$bRect');
    await tester.pumpWidget(const SizedBox.shrink());
    }finally{semantics.dispose();}
  });
}
