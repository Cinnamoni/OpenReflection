import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  testWidgets('Accepted edit can be kept once and saved without photo geometry',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int pins=0;
    Map? bank;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      if(call.method=='presets'){
        bank=jsonDecode(call.arguments as String);
        return true;
      }
      return {'busy':false,'accepted':true,'percent':100,'text':'Your frame is refreshing.','log':''};
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    await tester.pumpWidget(MaterialApp(home:app.Review(onePixelPng(),'Review photo',
      hardware:'skipper',extra:false,completionSummary:'Gallery · Adaptive',
      onFavorite:()async{pins++;},
      onSaveProfile:(ctx)=>app.saveLook(ctx,{},{
        'Profile':2,'Dither':3,'Brightness':4,'rotation':90,'zoom':2,'@count':1
      },title:'Save as Profile'))));
    expect(find.text('Add to Favorites'),findsNothing);
    await tester.tap(find.byKey(const ValueKey('transfer-primary')));
    await tester.pumpAndSettle();
    expect(find.text('Gallery · Adaptive'),findsOneWidget);
    await tester.ensureVisible(find.text('Add to Favorites'));
    await tester.tap(find.text('Add to Favorites'));
    await tester.pumpAndSettle();
    expect(pins,1);
    expect(find.text('Added to Favorites'),findsOneWidget);
    await tester.ensureVisible(find.text('Save as Profile'));
    await tester.tap(find.text('Save as Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Warm');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(bank,{'Warm':{'Profile':2,'Dither':3,'Brightness':4}});
    expect(find.text('Profile saved'),findsOneWidget);
    expect(find.text('Done'),findsOneWidget);
  });
}
