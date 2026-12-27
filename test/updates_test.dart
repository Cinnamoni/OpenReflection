// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  const primary=ValueKey('updates-primary');
  const secondary=ValueKey('updates-check');

  testWidgets('Update settings checks, downloads and installs only on explicit action',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bool automatic=true;
    String phase='idle';
    bool available=false;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async{
      calls.add(call.method);
      if(call.method=='automatic')automatic=call.arguments as bool;
      if(call.method=='check')available=true;
      if(call.method=='download')phase='ready';
      return {'automatic':automatic,'installed':'2.09','phase':phase,'supported':true,
        if(available)...{'version':'2.10','size':10485760,'notes':'Test release','downloaded':phase=='ready'?10485760:0}};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
    await tester.pumpWidget(const MaterialApp(home:app.SoftwareUpdates()));
    await tester.pumpAndSettle();
    expect(find.text('2.09'),findsOneWidget);
    await tester.tap(find.byType(Switch));await tester.pumpAndSettle();
    expect(automatic,false);
    await tester.tap(find.text('Check for updates'));await tester.pumpAndSettle();
    expect(find.text('Test release'),findsOneWidget);
    expect(calls,contains('check'));
    expect(calls, isNot(contains('download')));
    await tester.tap(find.text('Download update'));await tester.pumpAndSettle();
    expect(find.text('Update verified and ready to install.'),findsOneWidget);
    expect(calls,isNot(contains('install')));
    await tester.tap(find.text('Install update'));await tester.pumpAndSettle();
    expect(calls.where((x)=>x=='install').length,1);
  });

  testWidgets('Update actions stay aligned and usable on a narrow screen with large text',(tester)async{
    tester.view.physicalSize=const Size(320,568);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    final phases=['idle','downloading','ready'];
    var state=0;
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async{
      calls.add(call.method);
      return {'automatic':true,'installed':'2.62','version':'2.63','supported':true,
        'size':10485760,'downloaded':state==2?10485760:5242880,'phase':phases[state],
        'notes':List.filled(10,'A long release note for a small display.').join('\n')};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
      builder:(context,child)=>MediaQuery(
        data:MediaQuery.of(context).copyWith(textScaler:const TextScaler.linear(2)),
        child:child!),home:const app.SoftwareUpdates()));
    await tester.pumpAndSettle();

    final check=find.byKey(secondary),main=find.byKey(primary);
    final checkRect=tester.getRect(check),mainRect=tester.getRect(main);
    expect(find.text('Check for updates'),findsOneWidget);
    expect(tester.widget(check),isA<OutlinedButton>());
    expect(tester.widget(main),isA<FilledButton>());
    expect(checkRect.left,mainRect.left);
    expect(checkRect.right,mainRect.right);
    expect(checkRect.height,greaterThanOrEqualTo(48));
    expect(mainRect.height,greaterThanOrEqualTo(48));
    expect(mainRect.top-checkRect.bottom,greaterThanOrEqualTo(8));
    expect(tester.takeException(),isNull);

    await tester.tap(check);await tester.pumpAndSettle();
    expect(calls.where((x)=>x=='check').length,1);
    state=1;
    await tester.tap(main);await tester.pump();
    expect(tester.widget<OutlinedButton>(check).onPressed,isNull);
    expect(tester.widget<FilledButton>(main).onPressed,isNull);
    state=2;
    await tester.pump(const Duration(milliseconds:350));
    await tester.pumpAndSettle();
    expect(find.text('Install update'),findsOneWidget);
    expect(tester.widget<FilledButton>(main).onPressed,isNotNull);
    expect(calls.where((x)=>x=='download').length,1);
    expect(calls,isNot(contains('install')));
    expect(tester.takeException(),isNull);
  });
  testWidgets('Short release notes align with other update cards',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async=>{'automatic':true,
      'installed':'3.35','version':'3.36','size':10485760,'downloaded':0,
      'phase':'idle','supported':true,'notes':'Fixes.'});
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
    await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
      home:const app.SoftwareUpdates()));
    await tester.pumpAndSettle();
    final status=tester.getRect(find.text('Update available'));
    await tester.scrollUntilVisible(find.byType(SelectableText),120,scrollable:find.byType(Scrollable).first);
    final notes=tester.getRect(find.byType(SelectableText));
    expect(notes.left,closeTo(status.left,.01));
    expect(notes.right,closeTo(status.right,.01));
  });

  for(final reduced in [false,true]){
    testWidgets('Download progress follows acknowledged bytes without jumping or delaying readiness: reduced=$reduced',(tester)async{
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const size=10485760;
      var received=size~/5;
      var phase='downloading';
      messenger.setMockMethodCallHandler(app.updateBridge,(call)async=>{'automatic':true,
        'installed':'3.35','version':'3.36','size':size,'downloaded':received,
        'phase':phase,'supported':true,'notes':'Test release'});
      addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.light),
        builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(
          disableAnimations:reduced),child:child!),home:const app.SoftwareUpdates()));
      await tester.pump();
      final bar=find.byType(LinearProgressIndicator);
      double value()=>tester.widget<LinearProgressIndicator>(bar).value!;
      expect(value(),closeTo(.2,.001));
      received=size*6~/10;
      await tester.pump(const Duration(milliseconds:350));await tester.pump();
      expect(find.text('6.0 MB / 10.0 MB'),findsOneWidget);
      expect(tester.widget<LinearProgressIndicator>(bar).semanticsValue,'60%');
      if(reduced){
        expect(value(),closeTo(.6,.001));
      }else{
        expect(value(),closeTo(.2,.001));
        await tester.pump(const Duration(milliseconds:70));
        expect(value(),greaterThan(.2));expect(value(),lessThan(.6));
        await tester.pump(const Duration(milliseconds:180));
        expect(value(),closeTo(.6,.001));
      }
      // A restart is a real status regression, never animate through bytes
      // that are no longer present.
      received=size~/10;
      await tester.pump(const Duration(milliseconds:350));await tester.pump();
      expect(value(),closeTo(.1,.001));
      expect(tester.widget<LinearProgressIndicator>(bar).semanticsValue,'10%');
      received=size;phase='ready';
      await tester.pump(const Duration(milliseconds:350));await tester.pump();
      expect(find.text('Update verified and ready to install.'),findsOneWidget);
      expect(find.text('Install update'),findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(primary)).onPressed,isNotNull);
      expect(bar,findsNothing);
      expect(tester.takeException(),isNull);
    });
  }

  testWidgets('A private or inaccessible release does not report up to date or allow stale downloads',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async{
      calls.add(call.method);
      return {'automatic':true,'installed':'2.73','phase':'error','error':'releaseUnavailable',
        'lastChecked':123456,'version':'2.74','size':1000000,'notes':'Stale cached release'};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
    await tester.pumpWidget(const MaterialApp(home:app.SoftwareUpdates()));
    await tester.pumpAndSettle();
    expect(find.textContaining('GitHub releases are inaccessible'),findsOneWidget);
    expect(find.text('You are up to date'),findsNothing);
    expect(find.text('Download update'),findsNothing);
    expect(find.text('Stale cached release'),findsNothing);
    await tester.tap(find.byKey(primary));await tester.pumpAndSettle();
    expect(calls,contains('check'));
    expect(calls,isNot(contains('download')));
  });

  testWidgets('Private access token is entered masked and checked explicitly without displaying token',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final credential='github_pat_'+List.filled(60,'a').join();
    bool connected=false;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(app.updateBridge,(call)async{
      calls.add(call.method);
      if(call.method=='credentials'){
        connected=call.arguments!=null;
        if(connected)expect(call.arguments,credential);
      }
      return {'automatic':true,'installed':'2.73','phase':'idle','authenticated':connected};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.updateBridge,null));
    await tester.pumpWidget(const MaterialApp(home:app.SoftwareUpdates()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Set up private release access'));
    await tester.tap(find.text('Set up private release access'));await tester.pumpAndSettle();
    final field=find.byKey(const ValueKey('updates-credential-input'));
    expect(tester.widget<TextField>(field).obscureText,isTrue);
    await tester.enterText(field,credential);
    await tester.tap(find.text('Save'));await tester.pumpAndSettle();
    expect(connected,isTrue);expect(calls,containsAllInOrder(['credentials','check']));
    expect(find.text(credential),findsNothing);
    final remove=find.text('Remove GitHub access');
    await tester.ensureVisible(remove);await tester.tap(remove);await tester.pumpAndSettle();
    expect(connected,isFalse);expect(tester.takeException(),isNull);
  });

}
