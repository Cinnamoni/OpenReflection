// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Palette ranks, deduplicates and navigates enabled results lazily',(tester)async{
    String? choice;
    void unused()=>fail('Dialog must return the ID to the live registry');
    final commands=[
      app.DesktopCommand('other','File','Reopen',run:unused),
      const app.DesktopCommand('disabled','File','Open folder'),
      app.DesktopCommand('photo','File','Open photo',run:unused,
        shortcut:const SingleActivator(LogicalKeyboardKey.keyO,control:true)),
      app.DesktopCommand('open','File','Open',run:unused),
      for(int i=0;i<12;i++)app.DesktopCommand('inactive$i','View','Unavailable $i'),
      for(int i=0;i<1000;i++)app.DesktopCommand('item$i','View','Item $i',run:unused),
    ];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(context)=>
      TextButton(onPressed:()async{
        choice=await showDialog<String>(context:context,builder:(_)=>app.DesktopCommandPalette(
          commands:commands,favourites:const ['other'],recent:const ['other','photo']));
      },child:const Text('Palette'))))));
    await tester.tap(find.text('Palette'));await tester.pumpAndSettle();
    final field=find.byType(TextField);
    expect(find.text('Reopen'),findsOneWidget);
    expect(find.byKey(const ValueKey('windows-recent-command-photo')),findsOneWidget);
    final favourite=find.byKey(const ValueKey('windows-favourite-palette-other'));
    expect(tester.getSize(favourite).height,inInclusiveRange(48,58));
    expect(find.descendant(of:favourite,matching:find.byTooltip('Reopen')),findsOneWidget);
    final list=find.byKey(const ValueKey('windows-palette-results'));
    expect(tester.getRect(list).top,greaterThan(tester.getRect(field).bottom));
    final count=find.byType(ListTile).evaluate().length;
    debugPrint('Windows palette mounted $count of ${commands.length} commands');
    expect(count,lessThan(20));
    Future<void> search(String text)async{
      await tester.enterText(field,text);await tester.pumpAndSettle();
    }
    Future<void> press(LogicalKeyboardKey key)async{
      await tester.sendKeyEvent(key);await tester.pumpAndSettle();
    }
    await search('ctrl+o');
    expect(find.text('Ctrl+O'),findsOneWidget);
    expect(find.byTooltip('Ctrl+O'),findsOneWidget);
    expect(find.byType(ListTile),findsOneWidget);
    await search('absent query');
    expect(find.text('No matching options'),findsOneWidget);
    await press(LogicalKeyboardKey.enter);expect(choice,isNull);
    await tester.tap(find.byTooltip('Clear search'));await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).focusNode!.hasFocus,isTrue);
    await press(LogicalKeyboardKey.pageDown);
    final selected=tester.widgetList<ListTile>(find.byType(ListTile)).singleWhere((tile)=>tile.selected);
    expect(selected.enabled,isTrue);
    expect(selected.key,const ValueKey('windows-palette-item0'));
    await press(LogicalKeyboardKey.pageUp);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'Open')).selected,isTrue);
    await press(LogicalKeyboardKey.pageUp);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'Reopen')).selected,isTrue);
    await press(LogicalKeyboardKey.arrowUp);
    expect(find.text('Item 999').hitTestable(),findsOneWidget);
    await search('open');
    expect(tester.widget<ListTile>(find.byType(ListTile).first).selected,isTrue);
    expect(tester.getTopLeft(find.text('Open')).dy,lessThan(tester.getTopLeft(find.text('Open photo')).dy));
    await press(LogicalKeyboardKey.arrowDown);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile,'Open photo')).selected,isTrue);
    await press(LogicalKeyboardKey.enter);
    expect(choice,'photo');
  });

  for(final direction in TextDirection.values){
    testWidgets('Palette keeps search and commands usable in a short window with large text ($direction)',(tester)async{
      tester.view.physicalSize=const Size(480,320);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? choice;
      await tester.pumpWidget(MaterialApp(builder:(context,child)=>MediaQuery(
        data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(2)),
        child:Directionality(textDirection:direction,child:child!)),
        home:Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()async{
          choice=await showDialog<String>(context:context,builder:(_)=>app.DesktopCommandPalette(
            commands:[app.DesktopCommand('open','File','Open photo',run:()=>fail('Return the ID')),
              app.DesktopCommand('save','File','Save photo',run:()=>fail('Return the ID'))],
            favourites:const [],recent:const []));
        },child:const Text('Palette'))))));
      await tester.tap(find.text('Palette'));await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      expect(find.byType(TextField).hitTestable(),findsOneWidget);
      expect(find.text('Open photo').hitTestable(),findsOneWidget);
      expect(tester.getSize(find.byKey(const ValueKey('windows-palette-open'))).height,greaterThanOrEqualTo(90));
      expect(find.byTooltip('Cancel').hitTestable(),findsOneWidget);
      await tester.enterText(find.byType(TextField),'save');await tester.pumpAndSettle();
      expect(find.text('Save photo').hitTestable(),findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(choice,'save');
      expect(tester.takeException(),isNull);
    });
  }

  for(final direction in TextDirection.values){
    testWidgets('Magnified palette labels and shortcuts use the full row width ($direction)',(tester)async{
      tester.view.physicalSize=const Size(900,640);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      String? choice;
      const name='Compare current proof';
      await tester.pumpWidget(MaterialApp(builder:(_,child)=>Directionality(
        textDirection:direction,child:child!),
        home:Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()async{
          choice=await showDialog<String>(context:context,builder:(_)=>app.DesktopCommandPalette(
            commands:[
              app.DesktopCommand('compare','View',name,run:()=>fail('Return the ID'),
                shortcut:const SingleActivator(LogicalKeyboardKey.keyO,control:true,shift:true)),
              app.DesktopCommand('save','File','Save photo',run:()=>fail('Return the ID')),
            ],favourites:const [],recent:const []));
        },child:const Text('Palette'))))));
      await tester.tap(find.text('Palette'));await tester.pumpAndSettle();
      final row=find.byKey(const ValueKey('windows-palette-compare'));
      final title=find.descendant(of:row,matching:find.text(name));
      expect(tester.widget<Text>(title).maxLines,1);
      expect(find.descendant(of:row,matching:find.byType(FittedBox)),findsOneWidget);
      tester.view.physicalSize=const Size(480,320);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      final detail=find.descendant(of:row,matching:find.text('View · Ctrl+Shift+O'));
      expect(tester.widget<Text>(title).maxLines,2);
      expect(tester.widget<Text>(detail).maxLines,2);
      expect(find.descendant(of:row,matching:find.byType(FittedBox)),findsNothing);
      expect(tester.getSize(title).width,greaterThan(300));
      expect(tester.getSize(detail).width,greaterThan(300));
      expect(tester.getRect(row).contains(tester.getRect(detail).center),isTrue);
      expect(tester.takeException(),isNull);
      await tester.enterText(find.byType(TextField),'ctrl+shift+o');await tester.pumpAndSettle();
      expect(tester.widget<ListTile>(row).selected,isTrue);
      expect(find.byKey(const ValueKey('windows-palette-save')),findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);await tester.pumpAndSettle();
      expect(choice,'compare');
      expect(tester.takeException(),isNull);
    },variant:TargetPlatformVariant.only(TargetPlatform.windows));
  }

  for(final direction in TextDirection.values){
    testWidgets('Vertical wheel browses overflowing tabs without activating in $direction',(tester)async{
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:Directionality(textDirection:direction,
        child:SizedBox(width:420,height:40,child:app.DesktopProjectTabs(
          ids:List.generate(20,(i)=>'id$i'),active:'id0',title:(id)=>id,
          closeLabel:'Close tab',select:(_)=>fail('selection'),close:(_)=>fail('close')))))));
      await tester.pumpAndSettle();
      final first=find.byKey(const ValueKey('windows-edit-tab-id0'));
      final position=tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      final point=tester.getCenter(first);
      Future<void> wheel(double y)async{
        await tester.sendEventToBinding(PointerScrollEvent(position:point,kind:PointerDeviceKind.mouse,
          scrollDelta:Offset(0,y)));
        await tester.pumpAndSettle();
      }
      await wheel(100);expect(position.pixels,100);
      await wheel(-200);expect(position.pixels,0);
    });
  }
}
