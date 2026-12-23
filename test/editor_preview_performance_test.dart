import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async { await app.loadLanguagePacks(); });

  testWidgets('Display changes stay on the approved raster and ignore stale results', (tester) async {
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final refreshes=<Completer<Map<String,Object>>>[];
    final draftWidths=<int>[];
    final png=onePixelPng();
    final encoded=<int>[];
    int renders=0;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':return {'Profile':['Default'],'Color':['Off'],'defaultColor':0,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'presets':'{}','hardware':'skipper'};
        case 'projects':return [];
        case 'pick':return true;
        case 'source':return [11,900,1200,1];
        case 'draft':
          draftWidths.add(call.arguments['previewWidth'] as int);
          return {'texture':22,'width':300};
        case 'render':
          renders++;
          expect(call.arguments['deferThumbnail'],true);
          return {'texture':33,'thumbToken':renders,'width':1200};
        case 'refreshProof':
          final pending=Completer<Map<String,Object>>();
          refreshes.add(pending);return pending.future;
        case 'projectPreviewThumbnail':
          encoded.add(call.arguments as int);return png;
        case 'saveProject':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo'));await tester.pumpAndSettle();
    final dynamic editor=tester.state(find.byType(app.Studio));
    final before=renders;
    final paper=editor.values['paper'] as num;
    final light=editor.values['light'] as num;
    editor.change(<String,num>{'paper':1-paper});
    await tester.pump();
    editor.change(<String,num>{'light':(light+1)%4});
    await tester.pump();
    expect(refreshes.length,2);
    expect(renders,before);
    refreshes.last.complete({'texture':45,'thumbToken':100,'width':1200});
    await tester.pump();
    refreshes.first.complete({'texture':44,'thumbToken':99,'width':1200});
    await tester.pumpAndSettle();
    expect(editor.texture,45);
    expect(editor.ready,true);
    expect(renders,before);
    await tester.pump(const Duration(milliseconds:400));
    await tester.pumpAndSettle();
    expect(encoded,contains(100));
    expect(encoded,isNot(contains(99)));
    final draftCount=draftWidths.length;
    editor.beginDrag(true);
    await editor.draft(300);
    expect(draftWidths.length,draftCount);
    editor.render();
    await tester.pumpAndSettle();
    expect(renders,before+1);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
