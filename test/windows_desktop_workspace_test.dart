// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('Windows workspace bounds and invalid preference recovery',(){
    final layout=app.DesktopWorkspaceLayout.fromJson({
      'navigationWidth':999,'inspectorWidth':-2,'navigationVisible':false,
      'inspectorVisible':1,'filmstripVisible':false,
    });
    expect(layout.navigationWidth,260);
    expect(layout.inspectorWidth,320);
    expect(layout.navigationVisible,false);
    expect(layout.inspectorVisible,true);
    expect(layout.filmstripVisible,false);
    expect(app.DesktopWorkspaceLayout.fromJson(layout.toJson()).toJson(),layout.toJson());
    expect(app.DesktopWorkspaceLayout.fromJson(null).toJson(),
      const app.DesktopWorkspaceLayout().toJson());
    expect(app.DesktopWorkspaceLayout.fits(const Size(959,720),16),false);
    expect(app.DesktopWorkspaceLayout.fits(const Size(1280,419),16),false);
    expect(app.DesktopWorkspaceLayout.fits(const Size(1280,720),24),false);
    expect(app.DesktopWorkspaceLayout.fits(const Size(960,420),16),true);
    final wide=layout.copyWith(navigationVisible:true,inspectorWidth:480);
    final stopwatch=Stopwatch()..start();
    for(var i=0;i<1000;i++){
      for(final width in [960.0,1080.0,1280.0,1440.0,1920.0,2560.0,3840.0]){
        final g=wide.geometry(width);
        expect(g.centre,greaterThanOrEqualTo(360));
        expect(g.navigation+g.inspector+g.centre+16,closeTo(width,0.01));
      }
    }
    stopwatch.stop();
    // Diagnostic only: VM speed is not a correctness criterion.
    // ignore: avoid_print
    print('Windows workspace 7000 geometry checks: ${stopwatch.elapsedMicroseconds} us');
  });
  testWidgets('desktop panels resize and collapse without removing the canvas',(tester)async{
    tester.view.physicalSize=const Size(1280,720);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var layout=const app.DesktopWorkspaceLayout();
    var saves=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(
      builder:(context,setState)=>app.DesktopWorkspaceShell(
        layout:layout,navigation:const Text('Nav slot'),inspector:const Text('Inspector slot'),
        canvas:const Text('Canvas slot'),filmstrip:const Text('Filmstrip slot'),status:const Text('Status slot'),
        onLayoutChanged:(next)=>setState(()=>layout=next),onLayoutSettled:()=>saves++,
      )))));
    expect(find.text('Nav slot'),findsOneWidget);
    expect(find.text('Inspector slot'),findsOneWidget);
    final divider=find.byKey(const ValueKey('windows-navigation-divider'));
    await tester.drag(divider,const Offset(55,0));
    await tester.pumpAndSettle();
    expect(layout.navigationWidth,greaterThan(190));
    expect(saves,1);
    await tester.tap(find.byKey(const ValueKey('windows-toggle-inspector')));
    await tester.pumpAndSettle();
    expect(layout.inspectorVisible,false);
    expect(find.text('Inspector slot'),findsNothing);
    await tester.tap(find.byKey(const ValueKey('windows-toggle-navigation')));
    await tester.pumpAndSettle();
    expect(find.text('Nav slot'),findsNothing);
    expect(find.text('Canvas slot'),findsOneWidget);
    expect(find.text('Filmstrip slot'),findsOneWidget);
    expect(saves,3);
    expect(tester.takeException(),isNull);
  });
}
