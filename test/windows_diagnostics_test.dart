// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'package:openreflection_flutter/desktop_bridge.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Desktop diagnostic events are bounded and omit private paths',(){
    final log=DesktopDiagnosticLog();
    addTearDown(log.dispose);
    for(var i=0;i<200;i++)log.record('render',Duration(milliseconds:i),true);
    expect(log.value.length,DesktopDiagnosticLog.capacity);
    expect(log.value.first.elapsed.inMilliseconds,199);
    log.record(r'C:\Users\private\photo.png',Duration.zero,false);
    expect(log.value.first.method,'request');
    expect(log.report,contains('Error'));
    expect(log.report,isNot(contains('private')));
    log.clear();expect(log.value,isEmpty);
  });
  testWidgets('Desktop diagnostics updates and clears locally',(tester)async{
    final log=DesktopDiagnosticLog();
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:app.DesktopDiagnosticsDialog(log:log))));
    await tester.pumpAndSettle();
    expect(find.text('No diagnostic events'),findsOneWidget);
    log.record('render',const Duration(milliseconds:45),true);
    await tester.pumpAndSettle();
    expect(find.text('render'),findsOneWidget);
    expect(find.text('45 ms'),findsOneWidget);
    await tester.tap(find.text('Clear'));await tester.pumpAndSettle();
    expect(find.text('No diagnostic events'),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    log.dispose();
    expect(tester.takeException(),isNull);
  });
  for(final size in [const Size(480,320),const Size(320,240)]){
    testWidgets('Desktop diagnostics remains usable at ${size.width}x${size.height} with 200% text',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=size;tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final log=DesktopDiagnosticLog();
      log.record('render',const Duration(milliseconds:45),true);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      String? copied;
      messenger.setMockMethodCallHandler(SystemChannels.platform,(call)async{
        if(call.method=='Clipboard.setData')copied=call.arguments['text'] as String;
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(SystemChannels.platform,null));
      await tester.pumpWidget(MaterialApp(
        theme:app.studioTheme(size.width==480?Brightness.dark:Brightness.light),
        builder:(context,child)=>MediaQuery(
        data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(2)),child:child!),
        home:Scaffold(body:Builder(builder:(ctx)=>TextButton(
          onPressed:()=>showDialog<void>(context:ctx,builder:(_)=>app.DesktopDiagnosticsDialog(log:log)),
          child:const Text('Diagnostics'))))));
      await tester.tap(find.text('Diagnostics'));await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
      expect(find.text('render').hitTestable(),findsOneWidget);
      expect(find.text('45 ms · OK'),findsOneWidget);
      for(final action in ['Close','Clear','Copy'])expect(find.byTooltip(action).hitTestable(),findsOneWidget);
      await tester.tap(find.byTooltip('Copy'));await tester.pumpAndSettle();
      expect(copied,log.report);
      await tester.tap(find.byTooltip('Clear'));await tester.pumpAndSettle();
      expect(log.value,isEmpty);
      expect(find.text('No diagnostic events'),findsOneWidget);
      expect(tester.takeException(),isNull);
      await tester.tap(find.byTooltip('Close'));await tester.pumpAndSettle();
      expect(find.byType(app.DesktopDiagnosticsDialog),findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());log.dispose();
      debugDefaultTargetPlatformOverride=null;
    });
  }

}
