// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });
  for(final (mode,reduced,animate) in [
    ('Full',false,true),('Full',true,false),('Adaptive',false,false),
  ]){
    testWidgets('Settings with accessible navigation and $mode, reduced=$reduced',(tester)async{
      tester.platformDispatcher.accessibilityFeaturesTestValue=FakeAccessibilityFeatures(
        accessibleNavigation:true,disableAnimations:reduced);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='settings')return {'hardware':'skipper','presets':'{}',
          'appearance':'Dark','animationMode':mode,'motionConstrained':false};
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        home:const app.Workspace(null,null)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('settings-category-appearance')));
      await tester.pump();
      final arrival=find.byKey(const ValueKey('settings-category-arrival'));
      expect(MediaQuery.accessibleNavigationOf(tester.element(arrival)),isTrue);
      expect(tester.widget<Opacity>(arrival).opacity,closeTo(animate ? 0.82 : 1.0,.01));
      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(arrival).opacity,1);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Startup animation toggle retains its saved choice independently of general motion', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    app.selectAppLanguage('en');
    final prefs = <String,dynamic>{
      'hardware':'skipper','presets':'{}','appearance':'Dark','animationMode':'Full',
      'renderBudget':'Performance',
    };
    final writes=<bool>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='settings')return Map.of(prefs);
      if(call.method=='setting'){
        final args=call.arguments as Map;
        expect(args['key'],'startupAnimation');
        prefs['startupAnimation']=args['value'];
        writes.add(args['value'] as bool);
        return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> open()async{
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        home:const app.Workspace(null,null,initialCategory:'editor')));
      await tester.pumpAndSettle();
    }
    final toggle=find.byKey(const ValueKey('settings-startup-animation'));
    Future<void> reveal()async{
      if(toggle.evaluate().isEmpty)await tester.scrollUntilVisible(toggle,220,scrollable:find.byType(Scrollable).first);
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
    }
    await open();await reveal();
    expect(tester.widget<SwitchListTile>(toggle).value,isTrue);
    await tester.tap(toggle);await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
    await tester.pumpWidget(const SizedBox());await tester.pump();
    await open();await reveal();
    expect(tester.widget<SwitchListTile>(toggle).value,isFalse);
    await tester.tap(toggle);await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value,isTrue);
    expect(writes,[false,true]);
    expect(prefs['animationMode'],'Full');
    expect(prefs['renderBudget'],'Performance');
    expect(tester.takeException(),isNull);
  });
  testWidgets('Animation preferences are persisted independently of rendering', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    app.selectAppLanguage('en');
    final prefs = <String, dynamic>{
      'hardware': 'skipper', 'presets': '{}', 'appearance': 'Dark',
      'renderBudget': 'Power saving', 'constrained': true,
      'motionConstrained': false, 'animationMode': 'Full',
    };
    final writes = <String>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge, (call) async {
      if (call.method == 'settings') return Map.of(prefs);
      if (call.method == 'setAnimationMode') {
        prefs['animationMode'] = call.arguments;
        writes.add(call.arguments as String);
        return true;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(app.bridge, null));
    await tester.pumpWidget(MaterialApp(theme: app.studioTheme(Brightness.dark),
      home: const app.Workspace(null, null)));
    await tester.pumpAndSettle();
    final arrival = find.byKey(const ValueKey('settings-category-arrival'));
    final appearance = find.byKey(const ValueKey('settings-category-appearance'));
    await tester.tap(appearance);
    await tester.pump();
    expect(tester.widget<Opacity>(arrival).opacity, closeTo(.82, .01),
      reason: 'Full motion is available even in Power saving.');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    final editor = find.byKey(const ValueKey('settings-category-editor'));
    await tester.ensureVisible(editor);
    await tester.tap(editor);
    await tester.pumpAndSettle();
    final off = find.byKey(const ValueKey('animation-mode-Off'));
    if (off.evaluate().isEmpty) {
      await tester.scrollUntilVisible(off, 220, scrollable: find.byType(Scrollable).first);
    }
    await tester.ensureVisible(off);
    await tester.pumpAndSettle();
    expect(tester.widget<RadioListTile<String>>(off).groupValue, 'Full');
    await tester.tap(off);
    await tester.pumpAndSettle();
    expect(tester.widget<RadioListTile<String>>(off).groupValue, 'Off');
    expect(prefs['renderBudget'], 'Power saving');
    expect(writes, ['Off']);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(appearance);
    await tester.pump();
    expect(tester.widget<Opacity>(arrival).opacity, 1,
      reason: 'Off disables decorative category motion.');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
