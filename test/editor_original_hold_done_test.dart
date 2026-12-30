// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
  for(final back in [false,true])testWidgets('${back?'Back':'Done'} always shows the approved proof even while Hold for original is held',(tester)async{
    tester.view.physicalSize=const Size(360,740);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    int renders=0;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'draft':return {'texture':22};
        case 'render':renders++;return {'texture':33,'thumb':png};
        case 'saveProject':return true;
        case 'snapshot':return png;
      }
      return null;
    });
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-choose-photo')));await tester.pumpAndSettle();
    final before=renders;
    final hold=await tester.startGesture(tester.getCenter(find.byTooltip('Hold for original')),pointer:5);
    await tester.pumpAndSettle();
    expect(find.text('Original'),findsOneWidget);
    if(back){await tester.binding.handlePopRoute();}
    else{await tester.tap(find.widgetWithText(TextButton,'Done'),pointer:6);}
    await tester.pumpAndSettle();
    expect(find.text('Send photo'),findsOneWidget);
    expect(find.text('Original'),findsNothing,reason:'Ready must display the approved final proof, not the original');
    expect(find.byWidgetPredicate((w)=>w is Texture&&w.textureId==77),findsNothing);
    final edit=find.widgetWithText(TextButton,'Edit');
    await tester.ensureVisible(edit);await tester.pumpAndSettle();
    expect(edit.hitTestable(),findsOneWidget);
    await tester.tap(edit,pointer:8);await tester.pumpAndSettle();
    expect(find.byTooltip('Undo'),findsOneWidget);
    expect(find.text('Original'),findsNothing,reason:'Re-entering Edit must not restore the interrupted hold');
    await hold.up();await tester.pumpAndSettle();
    expect(find.text('Original'),findsNothing);
    final accessible=find.byKey(const ValueKey('android-original-action'));
    tester.widget<Semantics>(accessible).properties.onTap!();
    await tester.pump();
    expect(find.text('Original'),findsOneWidget);
    await tester.pump(const Duration(seconds:3));
    expect(find.text('Original'),findsNothing);
    final interrupted=await tester.startGesture(tester.getCenter(accessible),pointer:9);
    await tester.pumpAndSettle();
    expect(find.text('Original'),findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(find.text('Original'),findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await interrupted.cancel();await tester.pumpAndSettle();
    expect(find.text('Original'),findsNothing);
    final next=await tester.startGesture(tester.getCenter(find.byTooltip('Hold for original')),pointer:7);
    await tester.pumpAndSettle();
    expect(find.text('Original'),findsOneWidget);
    await next.up();await tester.pumpAndSettle();
    expect(find.text('Original'),findsNothing);
    expect(renders,before);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
