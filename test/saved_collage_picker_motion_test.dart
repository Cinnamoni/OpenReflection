// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/collage_store.dart';
import 'package:openreflection_flutter/main.dart' as app;

// Use an in-memory catalogue, never the user's application data directory.
class _MemoryCollages extends CollageStore {
  _MemoryCollages():super(Directory.systemTemp);
  final rows=[('1735700000000000','Museum study'),('1735700000000001','Gallery draft')];
  final removed=<String>[];
  @override Future<List<(String,String)>> list()async=>List.of(rows);
  @override Future<void> remove(String key)async{
    removed.add(key);rows.removeWhere((r)=>r.$1==key);
  }
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(app.loadLanguagePacks);
  for(final (desktop,reduced,conserve) in [
    (false,false,false),(true,false,false),(true,true,false),(false,false,true)
  ])testWidgets('Saved collages wait for chooser and delete dialog exit ($desktop,$reduced,$conserve)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=desktop?const Size(980,680):const Size(390,844);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(disableAnimations:reduced);
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final store=_MemoryCollages();
    String? chosen;
    bool returned=false;
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),home:Scaffold(body:Builder(
      builder:(context)=>TextButton(onPressed:()async{
        chosen=await app.showSavedCollages(context,conserveMotion:conserve,store:store);
        returned=true;
      },child:const Text('Open picker'))))));
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f);await tester.pumpAndSettle();
      expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
    }
    final picker=find.widgetWithText(AlertDialog,app.tr('Saved collages'));
    final confirm=find.byWidgetPredicate((w)=>w is AlertDialog&&w.title is Text&&
      (w.title as Text).data==app.tr('Delete'));
    final draft=find.widgetWithText(ListTile,'Gallery draft');
    final animated=!reduced&&!conserve;
    void duration(ModalRoute<dynamic> route){
      if(animated)expect(route.transitionDuration,greaterThan(Duration.zero));
      else expect(route.transitionDuration,Duration.zero);
    }
    await tap(find.text('Open picker'));
    expect(picker,findsOneWidget);
    final pickerRoute=ModalRoute.of(tester.element(picker))!;
    duration(pickerRoute);
    final delete=find.descendant(of:draft,matching:find.byTooltip(app.tr('Delete')));
    await tap(delete);expect(confirm,findsOneWidget);
    duration(ModalRoute.of(tester.element(confirm))!);
    await tap(find.descendant(of:confirm,matching:find.widgetWithText(TextButton,app.tr('Cancel'))));
    expect(store.removed,isEmpty);expect(draft,findsOneWidget);
    await tap(delete);
    final confirmRoute=ModalRoute.of(tester.element(confirm))!;
    bool confirmClosed=false;confirmRoute.completed.then((_)=>confirmClosed=true);
    await tester.tap(find.descendant(of:confirm,matching:find.widgetWithText(FilledButton,app.tr('Delete'))));
    await tester.pump();
    for(int i=0;i<40&&!confirmClosed;i++){
      expect(store.removed,isEmpty,reason:'Do not change the list during confirmation exit');
      await tester.pump(const Duration(milliseconds:10));
    }
    expect(confirmClosed,isTrue);await tester.pumpAndSettle();
    expect(store.removed,['1735700000000001']);expect(draft,findsNothing);
    bool pickerClosed=false;pickerRoute.completed.then((_)=>pickerClosed=true);
    await tester.tap(find.widgetWithText(ListTile,'Museum study'));await tester.pump();
    for(int i=0;i<40&&!pickerClosed;i++){
      expect(returned,isFalse,reason:'Do not restore artwork behind the exiting picker');
      await tester.pump(const Duration(milliseconds:10));
    }
    expect(pickerClosed,isTrue);await tester.pumpAndSettle();
    expect(returned,isTrue);expect(chosen,'1735700000000000');
    expect(picker,findsNothing);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;
  });
  for(final language in ['en','ar'])
    testWidgets('Windows saved collage picker wraps names and keeps Open reachable ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(980,680);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store=_MemoryCollages();
      const id='1735700000000000';
      const name='Museum study — a carefully arranged collection of portraits, landscapes and family photographs';
      store.rows[0]=(id,name);
      String? chosen;
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
        builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()async{
          chosen=await app.showSavedCollages(context,conserveMotion:true,store:store);
        },child:const Text('Open picker'))))));
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f);await tester.pumpAndSettle();
        expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
      }
      await tap(find.text('Open picker'));
      final row=find.byKey(const ValueKey('windows-collage-row-$id'));
      final stamp=find.byKey(const ValueKey('windows-collage-date-$id'));
      final commands=find.byKey(const ValueKey('windows-collage-commands-$id'));
      final open=find.byKey(const ValueKey('windows-collage-open-$id'));
      final delete=find.descendant(of:row,matching:find.byTooltip(app.tr('Delete')));
      expect(find.byType(app.DesktopFormDialog),findsOneWidget);
      expect(find.descendant(of:row,matching:find.text(name)),findsOneWidget);
      expect(tester.widget<Text>(stamp).textDirection,TextDirection.ltr);
      final a=tester.getRect(stamp),b=tester.getRect(commands);
      expect(language=='ar'?a.left-b.right:b.left-a.right,greaterThanOrEqualTo(0));
      expect(open.hitTestable(),findsOneWidget);
      await tap(delete);
      final confirm=find.byWidgetPredicate((w)=>w is AlertDialog&&w.title is Text&&
        (w.title as Text).data==app.tr('Delete'));
      expect(confirm,findsOneWidget);
      await tap(find.descendant(of:confirm,matching:find.widgetWithText(TextButton,app.tr('Cancel'))));
      expect(store.removed,isEmpty);expect(chosen,isNull);
      tester.view.physicalSize=const Size(500,420);tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      expect(tester.getRect(commands).top-tester.getRect(stamp).bottom,closeTo(8,1));
      expect(tester.takeException(),isNull);
      await tap(open);
      expect(chosen,id);expect(store.removed,isEmpty);
      expect(find.byType(app.DesktopFormDialog),findsNothing);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });

}
