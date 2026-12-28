import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('Lab test sheet is single-flight, reports missing preview, and retries',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final pending=Completer<Uint8List?>();
    int sheets=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return {'optionShelf':'{}',
          'Profile':['Default','Anime','Manga','People'],'defaultColor':1,
          'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive',
            'Adaptive ordered','No Dithering'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'setting':return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':case 'inkProof':return png;
        case 'labSheet':
          sheets++;
          return sheets==1?pending.future:png;
        case 'render':case 'draft':
          return {'texture':1200,'width':1200,'resize':'cached',
            'prepared':true,'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();

    Future<void> tap(Finder finder)async{
      await tester.ensureVisible(finder.last);await tester.pumpAndSettle();
      await tester.tap(finder.last);await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Switch to Pro Edit'));
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Lab'));
    expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
    final sheet=find.widgetWithText(TextButton,'Test sheet');
    expect(tester.widget<TextButton>(sheet).onPressed,isNotNull);

    // The two taps occur before the next frame updates the button. The
    // method itself must reject a second native request.
    await tester.tap(sheet);
    await tester.tap(sheet);
    await tester.pumpAndSettle();
    expect(sheets,1);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Preparing…')).onPressed,isNull);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Use A')).onPressed,isNull);
    for(final dropdown in tester.widgetList<DropdownButton<int>>(find.byType(DropdownButton<int>))){
      expect(dropdown.onChanged,isNull);
    }
    expect(find.byKey(const ValueKey('transfer-primary')),findsNothing);

    // Native may return no bytes instead of throwing. Do not silently
    // fail or leave the controls locked; the next tap must retry.
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Preview unavailable'),findsOneWidget);
    expect(tester.widget<TextButton>(sheet).onPressed,isNotNull);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton,'Use A')).onPressed,isNotNull);
    await tap(sheet);
    expect(sheets,2);
    expect(find.byKey(const ValueKey('transfer-primary')),findsOneWidget);
    expect(find.widgetWithText(AppBar,'A · B / C · D'),findsOneWidget);
    expect(find.text('Final render ready'),findsOneWidget);
    expect(find.text('Final frame preview'),findsOneWidget);
    expect(find.ancestor(of:find.text('Send to Skipper'),matching:find.byWidgetPredicate((w)=>w is FilledButton)),findsOneWidget);
    expect(find.byTooltip('Share image'),findsOneWidget);
    expect(find.byKey(const ValueKey('sheet-crop-chrome')),findsNothing);
    expect(find.widgetWithText(FilledButton,'Build sheet'),findsNothing);
    await tester.pageBack();await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar,'Lab'),findsOneWidget);
    expect(tester.widget<TextButton>(sheet).onPressed,isNotNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
