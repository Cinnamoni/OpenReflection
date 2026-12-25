// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  for(final reply in ['bytes','empty','exception'])
  testWidgets('Leaving Lab discards a test sheet reply during route exit (reply=$reply)',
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

    await tester.tap(sheet);await tester.pumpAndSettle();
    expect(sheets,1);
    // Navigate back, but keep the route's exit animation alive. A reply
    // during that interval must not open Review or report an obsolete error.
    await tester.binding.handlePopRoute();await tester.pump();
    if(reply=='exception'){pending.completeError(PlatformException(code:'obsolete-sheet'));}
    else{pending.complete(reply=='bytes'?png:null);}
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar,'Lab'),findsNothing);
    expect(find.byKey(const ValueKey('transfer-primary')),findsNothing);
    expect(find.text('Preview unavailable'),findsNothing);
    expect(find.textContaining('obsolete-sheet'),findsNothing);
    expect(find.byTooltip('Tools'),findsOneWidget);
    // Reopening the Lab and making a new sheet should still work.
    await tap(find.byTooltip('Tools'));await tap(find.text('Lab'));
    await tap(sheet);expect(sheets,2);
    expect(find.byKey(const ValueKey('transfer-primary')),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
