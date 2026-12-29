// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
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
}
