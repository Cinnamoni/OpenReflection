import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  testWidgets('Quick Edit limits the picker and audition without changing the active profile; Pro restores all choices',(tester)async{
    tester.view.physicalSize=const Size(390,844);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    final previews=<int>[];
    var pro=false;
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {
          'optionShelf':jsonEncode({'stars/Profile':['Default','Skipper Balanced'],
            'recent/Profile':['Anime','Skipper Balanced']}),
          'Profile':['Default','Anime','Skipper Balanced','Skipper Ideal','Skipper Refined','People','Future Anime'],
          'Color':['Off','Skipper','Ideal','Skipper Refined'],'defaultColor':1,
          'Dither':['Profile default','Adaptive','Skipper Balanced'],
          'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'hardware':'skipper','presets':'{}','proEdit':pro,'defaultProfile':'Default'};
        case 'setting':if(call.arguments['key']=='proEdit')pro=call.arguments['value']==true;return true;
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'optionPreview':previews.add((call.arguments as Map)['Profile'] as int);return png;
        case 'snapshot':case 'inkProof':return png;
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33};
        case 'draft':return {'texture':22};
        case 'smartImage':return [];
        case 'optionShelf':return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    expect(last['Profile'],0);
    final before=Map.of(last);
    await tap(find.text('Profile'));
    await tap(find.byTooltip('Profile options'));
    await tap(find.byKey(const ValueKey('option-choice-Profile')));
    final list=find.byKey(const ValueKey('option-list'));
    Finder row(String name)=>find.descendant(of:list,matching:find.text(name));
    expect(row('Skipper Balanced'),findsOneWidget);
    expect(row('Skipper Quality'),findsOneWidget);
    expect(row('Classic'),findsNothing);
    expect(row('Skipper Legacy'),findsNothing);
    expect(row('Anime Classic'),findsNothing);
    await tester.enterText(find.byType(TextField),'Future Anime');await tester.pumpAndSettle();
    expect(row('Future Anime'),findsOneWidget,reason:'New profiles need no Quick Edit allowlist entry');
    await tester.enterText(find.byType(TextField),'Classic');await tester.pumpAndSettle();
    expect(find.text('No matching options'),findsOneWidget);
    await tap(find.byTooltip('Clear search'));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(ChoiceChip,'Favourites'));
    expect(row('Skipper Legacy'),findsNothing);
    expect(row('Classic'),findsNothing);
    await tap(find.widgetWithText(ChoiceChip,'Recent'));
    expect(row('Anime Classic'),findsNothing);
    final all=find.widgetWithText(ChoiceChip,'All');
    if(all.evaluate().isEmpty){
      final filters=find.byWidgetPredicate((w)=>w is ListView&&w.scrollDirection==Axis.horizontal);
      await tester.drag(filters,const Offset(250,0));await tester.pumpAndSettle();
    }
    await tap(all);
    await tap(find.byTooltip('Try options live'));
    final strip=find.byWidgetPredicate((w)=>w is ListView&&w.scrollDirection==Axis.horizontal);
    expect(find.descendant(of:strip,matching:find.text('Classic')),findsNothing);
    expect(find.descendant(of:strip,matching:find.text('Skipper Balanced')),findsOneWidget);
    expect(find.descendant(of:strip,matching:find.text('Skipper Quality')),findsOneWidget);
    await tap(find.byTooltip('Full catalogue'));
    expect(row('Skipper Legacy'),findsNothing);
    expect(row('Skipper Quality'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'Future Anime');await tester.pumpAndSettle();
    expect(row('Future Anime'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    await tap(find.text('Cancel'));
    expect(last,before);
    expect(previews,isNotEmpty);
    expect(previews.every((id)=>id==3||id==4||id==6),isTrue);
    await tap(find.byKey(const ValueKey('option-done')));
    await tap(find.byTooltip('Tools'));
    await tap(find.text('Switch to Pro Edit'));
    expect(pro,isTrue);
    expect(last,before);
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));
    await tap(find.byKey(const ValueKey('option-choice-Profile')));
    await tester.enterText(find.byType(TextField),'Skipper Legacy');await tester.pumpAndSettle();
    expect(row('Skipper Legacy'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'Anime');await tester.pumpAndSettle();
    await tap(row('Anime Classic'));
    expect(last['Profile'],1);
    expect(tester.takeException(),isNull);
  });
}
