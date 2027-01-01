// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:ui' show PointerDeviceKind,SemanticsAction,SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/home_refinement_fixture.dart';

void main(){
  final f=HomeRefinementFixture();
  for(final (code,density,viewport,scale,ratio,via) in [
    ('en','Comfortable',const Size(840,700),1.0,1.25,'mouse'),
    ('en','Compact',const Size(680,740),1.0,2.0,'keyboard'),
    ('ar','Compact',const Size(760,840),2.0,1.25,'semantic'),
  ])testWidgets('Windows compact Home Library heading keeps its command target ($code/$density)',(tester)async{
    f.size(tester,viewport,scale:scale);
    tester.view.devicePixelRatio=ratio;tester.view.physicalSize=viewport*ratio;
    final calls=<String>[];
    f.messenger.setMockMethodCallHandler(app.bridge,(call)async{
      calls.add(call.method);
      switch(call.method){
        case 'desktopVisual':return jsonEncode({'style':'Shared','density':density});
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Standard'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],
          'Filter':['Natural'],'projectTags':'{}','languageCode':code};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':'Off'};
        case 'claimLaunchAnimation':return false;
        case 'projects':return [['a',1700000000000,f.png],['b',1699990000000,f.png]];
        case 'list':return ['first.e13','second.e13'];
        case 'thumb':return f.png;
        case 'libraryIndex':return '{"tags":{},"trash":[],"photos":[]}';
      }
      return null;
    });
    final semantics=tester.ensureSemantics();
    try{
      app.main();await tester.pumpAndSettle();
      final action=find.byKey(const ValueKey('home-library-heading-action'));
      final title=find.byKey(const ValueKey('home-library-heading'));
      final minimum=density=='Compact'?34.0:38.0;
      expect(find.byKey(const PageStorageKey('windows-home-actions')),findsNothing,
        reason:'Exercise the compact Home fallback, not the wide desktop rail');
      final dashboard=find.byKey(const ValueKey('home-dashboard'));
      Future<void> reveal(Finder item)async{
        if(item.evaluate().isEmpty)await tester.scrollUntilVisible(item,120,
          scrollable:find.descendant(of:dashboard,matching:find.byType(Scrollable)).first);
        await tester.ensureVisible(item);await tester.pumpAndSettle();
      }
      for(final shelf in ['home-recent','home-favourites','home-sent']){
        final tab=find.byKey(ValueKey(shelf));
        await reveal(tab);await tester.tap(tab);await tester.pumpAndSettle();
        await reveal(action);
        final rect=tester.getRect(action),text=tester.getRect(title);
        final tabRect=tester.getRect(tab);
        debugPrint('Compact Home $code/$density/$shelf target=$rect title=$text tab=$tabRect');
        expect(rect.height,greaterThanOrEqualTo(minimum));
        expect(rect.width,greaterThanOrEqualTo(minimum));
        expect(rect.bottom,lessThanOrEqualTo(tabRect.top+.01));
        expect(rect.contains(text.center),isTrue);
        expect((rect.center.dy-text.center.dy).abs(),lessThan(1));
        expect(action.hitTestable(),findsOneWidget);
        final data=tester.getSemantics(action).getSemanticsData();
        expect(data.label,contains(app.tr('Library')));
        expect(data.hasFlag(SemanticsFlag.isButton),isTrue);
        expect(data.hasFlag(SemanticsFlag.isEnabled),isTrue);
        expect(data.tooltip,contains(app.tr('Manage library')));
        expect(data.hasAction(SemanticsAction.tap),isTrue);
        expect(tester.takeException(),isNull);
      }
      calls.clear();
      if(via=='keyboard'){
        final focus=Focus.of(tester.element(title));
        focus.requestFocus();await tester.pumpAndSettle();
        expect(focus.hasPrimaryFocus,isTrue);
        expect(tester.getSemantics(action).getSemanticsData().hasFlag(SemanticsFlag.isFocused),isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      }else if(via=='semantic'){
        final node=tester.getSemantics(action);
        tester.binding.pipelineOwner.semanticsOwner!.performAction(node.id,SemanticsAction.tap);
      }else{
        final rect=tester.getRect(action);
        final gesture=await tester.startGesture(Offset(rect.center.dx,rect.bottom-2),kind:PointerDeviceKind.mouse);
        await gesture.up();
      }
      await tester.pumpAndSettle();
      expect(calls.where((m)=>m=='libraryIndex'),isNotEmpty);
      expect(dashboard,findsNothing);
      await tester.binding.handlePopRoute();await tester.pumpAndSettle();
      expect(dashboard,findsOneWidget);
      expect(calls.where((m)=>['pick','openProject','render','draft','saveProject','setHardware','libraryEdit'].contains(m)),isEmpty);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }finally{semantics.dispose();}
  },variant:TargetPlatformVariant.only(TargetPlatform.windows));
}
