// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final lang in ['en','ar'])testWidgets(
      'Long Windows shortcut names remain readable and cancellable at 200% ($lang)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    addTearDown(()=>app.selectAppLanguage('en'));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize=const Size(1280,800);
    tester.view.devicePixelRatio=1;
    var writes=0,picks=0,renders=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],
          'defaultColor':1,'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':lang,'projectTags':'{}'};
        case 'settings':return {'presets':'{}','hardware':'skipper','animationMode':lang=='en'?'Full':'Off'};
        case 'projects':case 'list':return [];
        case 'desktopShortcuts':return '{"phoneTap":"Alt+P"}';
        case 'saveDesktopShortcuts':writes++;return true;
        case 'pick':picks++;return false;
        case 'render':case 'draft':renders++;return null;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    final command=find.byKey(const ValueKey('windows-shortcut-command'));
    final save=find.byKey(const ValueKey('windows-shortcut-save'));
    final cancel=find.byKey(const ValueKey('windows-shortcut-cancel'));
    final label=app.tr('Send to Skipper via phone NFC');
    Future<void> open()async{
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField),app.tr('Keyboard shortcuts'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile,app.tr('Keyboard shortcuts')));
      await tester.pumpAndSettle();
      expect(command,findsOneWidget);
      expect(ModalRoute.of(tester.element(command))!.transitionDuration,
        lang=='en'?greaterThan(Duration.zero):Duration.zero);
    }
    await open();
    final defaultChord=find.descendant(of:find.byKey(const ValueKey('windows-shortcut-default')),
      matching:find.text(app.tr('Ctrl+O')));
    expect(defaultChord,findsOneWidget);
    expect(tester.widget<Text>(defaultChord).textDirection,TextDirection.ltr);
    expect(find.descendant(of:command,matching:find.byWidgetPredicate((w)=>
      w is Tooltip&&w.message==app.tr('Choose photo'))),findsOneWidget);
    await tester.tap(command);await tester.pumpAndSettle();
    final choice=find.text(label).last;
    await tester.scrollUntilVisible(choice,160,scrollable:find.byType(Scrollable).last);
    await tester.ensureVisible(choice);await tester.pumpAndSettle();
    expect(choice.hitTestable(),findsOneWidget);
    await tester.tap(choice);await tester.pumpAndSettle();
    final modifier=find.byKey(const ValueKey('windows-shortcut-modifier-phoneTap-Alt'));
    final keyField=find.byKey(const ValueKey('windows-shortcut-key-phoneTap-P'));
    expect(modifier,findsOneWidget);expect(keyField,findsOneWidget);
    final ratio=lang=='ar'?2.0:1.25;
    tester.view.devicePixelRatio=ratio;
    tester.view.physicalSize=const Size(440,310)*ratio;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    await tester.ensureVisible(command);await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(command)),lang=='ar'?TextDirection.rtl:TextDirection.ltr);
    final selected=find.descendant(of:command,matching:find.text(label));
    expect(selected,findsOneWidget);
    void readable(Finder target){
      final paragraph=tester.renderObject<RenderParagraph>(target);
      expect(paragraph.didExceedMaxLines,isFalse,reason:'The chosen command must be readable in full');
      final last=paragraph.getBoxesForSelection(TextSelection(baseOffset:label.length-1,extentOffset:label.length));
      expect(last,isNotEmpty,reason:'The final glyph of the command is not ellipsised');
      expect(last.every((box)=>box.bottom<=paragraph.size.height+.5),isTrue,
        reason:'The final glyph is inside the painted paragraph, not clipped by a dense field');
    }
    readable(selected);
    await tester.tap(command);await tester.pumpAndSettle();
    // The dropdown's scrolling route is separate from the form. Its
    // variable-height menu may need to reveal the selected command.
    final popup=find.byType(Scrollable).last;
    final menuLabel=find.descendant(of:popup,matching:find.text(label));
    await tester.scrollUntilVisible(menuLabel,100,scrollable:popup,maxScrolls:50);
    await tester.ensureVisible(menuLabel);await tester.pumpAndSettle();
    expect(menuLabel.hitTestable(),findsOneWidget);
    readable(menuLabel);
    final menuItem=find.ancestor(of:menuLabel,matching:find.byType(DropdownMenuItem<String>));
    expect(menuItem,findsOneWidget);
    expect(tester.getRect(menuItem).height,greaterThanOrEqualTo(48));
    expect(tester.getRect(menuItem).height,greaterThanOrEqualTo(tester.getRect(menuLabel).height+8));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    expect(command,findsOneWidget); // only the dropdown is dismissed
    expect(modifier,findsOneWidget);expect(keyField,findsOneWidget);
    await tester.ensureVisible(cancel);await tester.pumpAndSettle();
    expect(cancel.hitTestable(),findsOneWidget);
    await tester.ensureVisible(save);await tester.pumpAndSettle();
    expect(save.hitTestable(),findsOneWidget);
    expect(tester.getRect(save).bottom,lessThanOrEqualTo(310));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);await tester.pumpAndSettle();
    expect(command,findsNothing);
    expect(writes,0);expect(picks,0);expect(renders,0);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
