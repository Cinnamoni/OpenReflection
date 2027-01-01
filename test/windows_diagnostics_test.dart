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
    log.stderrChunk('IOException: private phone.key'.codeUnits);
    log.sample({'queueMs':18,'heapMiB':123,'cacheHits':2,'cacheReads':3});
    expect(log.exportReport,contains('rendererIO'));
    expect(log.exportReport,isNot(contains('private')));
    expect(log.exportReport,contains('2 / 3'));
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
  testWidgets('Wide diagnostics rows align timing and status without changing their report',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1100,760);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final log=DesktopDiagnosticLog();
    log.record('render',const Duration(milliseconds:45),true);
    log.record('desktopOutputProof',const Duration(milliseconds:1304),false);
    final report=log.report;
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:Scaffold(body:Builder(builder:(ctx)=>TextButton(
        onPressed:()=>showDialog<void>(context:ctx,builder:(_)=>app.DesktopDiagnosticsDialog(log:log)),
        child:const Text('Diagnostics'))))));
    await tester.tap(find.text('Diagnostics'));await tester.pumpAndSettle();
    Finder row(int index)=>find.byKey(ValueKey('windows-diagnostic-row-$index'));
    expect(row(0),findsOneWidget);expect(row(1),findsOneWidget);
    final duration0=find.text('1304 ms'),duration1=find.text('45 ms');
    final error=find.text('Error'),ok=find.text('OK');
    expect(tester.getTopRight(duration0).dx,closeTo(tester.getTopRight(duration1).dx,1));
    expect(tester.getTopRight(error).dx,closeTo(tester.getTopRight(ok).dx,1));
    expect(tester.getTopLeft(duration0).dy,closeTo(tester.getTopLeft(find.text('desktopOutputProof')).dy,1));
    // Longer method names may wrap: measure the ordinary short row,
    // while retaining the complete method name in the first row.
    expect(tester.getSize(row(1)).height,lessThan(48));
    expect(tester.widget<Text>(find.text('desktopOutputProof')).maxLines,isNull);
    // At a narrow, tall presentation and enlarged type, rows stack rather
    // than constraining the timing or localized status to a narrow column.
    tester.view.physicalSize=const Size(460,840);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(find.text('1304 ms · Error'),findsOneWidget);
    expect(find.text('45 ms · OK'),findsOneWidget);
    expect(tester.getTopLeft(find.text('1304 ms · Error')).dy,
      greaterThan(tester.getBottomLeft(find.text('desktopOutputProof')).dy));
    expect(log.report,report);
    expect(tester.takeException(),isNull);
    await tester.tap(find.text('Close'));await tester.pumpAndSettle();
    expect(find.byType(app.DesktopDiagnosticsDialog),findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());log.dispose();
    debugDefaultTargetPlatformOverride=null;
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
