// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  testWidgets('Independent proof selectors retain other settings and apply only the chosen table',(tester)async{
    final calls=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='inkProof'){
        final args=call.arguments as Map;calls.add(Map.of(args));
        return {'texture':args['proofSlot']=='a'?91:92};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    final settings={...app.editorDefaults(1),'Brightness':8,'Dither':2};
    int? chosen;
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(body:TextButton(
      onPressed:()async{chosen=await Navigator.push<int>(context,MaterialPageRoute(builder:(_)=>
        app.ColourComparison(names:const ['Off','Standard','Cel Colour','Skipper',''],settings:settings)));},
      child:const Text('Open comparison'))))));
    await tester.tap(find.text('Open comparison'));await tester.pumpAndSettle();
    expect(calls.map((m)=>m['Color']),[1,2]);
    await tester.tap(find.byKey(const ValueKey('colour-a')));await tester.pumpAndSettle();
    await tester.tap(find.text('Skipper Calibrated').hitTestable().last);await tester.pumpAndSettle();
    expect(calls.last['Color'],3);
    expect(calls.last['proofSlot'],'a');
    expect(calls.every((m)=>m['Brightness']==8&&m['Dither']==2),isTrue);
    await tester.tap(find.text('Use A'));await tester.pumpAndSettle();
    expect(chosen,3);expect(settings['Color'],1);expect(tester.takeException(),isNull);
  });

  testWidgets('Shadow cutoff updates a temporary proof without applying edits',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<Map>[];
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='shadowProof'){
        calls.add(Map.of(call.arguments as Map));return {'texture':93};
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    final settings=app.editorDefaults(1);
    await tester.pumpWidget(MaterialApp(home:app.ShadowInspector(settings:settings)));
    await tester.pumpAndSettle();
    expect(calls.last['Shadow cutoff'],64);
    await tester.drag(find.byType(Slider),const Offset(40,0));await tester.pumpAndSettle();
    expect(calls.last['Shadow cutoff'],greaterThan(64));
    expect(settings['Shadow cutoff'],64);
    expect(tester.takeException(),isNull);
  });
}
