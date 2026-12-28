// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final code in ['en','nb'])
  testWidgets('Profile search prefers the exact current name over a selected former alias ($code)',(tester)async{
    tester.view.physicalSize=const Size(390,844);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final png=onePixelPng();
    Map last={};
    final writes=<Map>[];
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'catalog':return {'optionShelf':jsonEncode({'stars/Profile':['Skipper Balanced']}),
          'Profile':['Default','Skipper Balanced','Skipper Refined','Skipper Ideal'],
          'Color':['Off','Skipper','Skipper Refined','Ideal'],'defaultColor':1,
          'Dither':['Profile default','Skipper Balanced'],'Mono':['Profile default'],
          'Texture':['Off'],'Filter':['Natural'],'languageCode':code};
        case 'settings':return {'proEdit':true,'hardware':'skipper','presets':'{}','defaultProfile':'Skipper Balanced'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000,1];
        case 'render':last=Map.of(call.arguments as Map);return {'texture':33};
        case 'draft':return {'texture':22};
        case 'snapshot':case 'optionPreview':return png;
        case 'smartImage':return [];
        case 'optionShelf':writes.add(jsonDecode(call.arguments as String) as Map);return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    addTearDown(()=>app.selectAppLanguage('en'));
    app.main();await tester.pumpAndSettle();
    expect(app.currentLanguage.code,code);
    Future<void> tap(Finder f)async{
      await tester.ensureVisible(f.last);await tester.pumpAndSettle();
      expect(f.last.hitTestable(),findsOneWidget);
      await tester.tap(f.last);await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('home-choose-photo')));
    expect(last['Profile'],1,reason:'Existing selected Legacy retains its original ID');
    final before=Map.of(last);
    await tap(find.text(app.tr('Looks')));
    await tap(find.byTooltip('${app.tr('Looks')} options'));
    await tap(find.byKey(const ValueKey('option-choice-Profile')));
    final field=find.byKey(const ValueKey('option-search'));
    final textField=find.descendant(of:field,matching:find.byType(TextField));
    final list=find.byKey(const ValueKey('option-list'));
    Finder row(String label)=>find.descendant(of:list,matching:find.text(label));
    final legacy=app.catalogDisplayName('Profile','Skipper Balanced');
    final balanced=app.catalogDisplayName('Profile','Skipper Refined');
    final legacyRow=row(legacy),balancedRow=row(balanced);
    Future<void> query(String text)async{
      await tester.enterText(textField,text);await tester.pumpAndSettle();
    }
    bool legacyFirst()=>tester.getTopLeft(legacyRow).dy<tester.getTopLeft(balancedRow).dy;
    // Empty and partial queries retain the normal selected-first ordering.
    expect(legacyRow,findsOneWidget);expect(balancedRow,findsOneWidget);
    expect(legacyFirst(),isTrue);
    await query('Skipper');expect(legacyFirst(),isTrue);
    await query('  SKIPPER   BALANCED  ');
    expect(legacyRow,findsOneWidget);expect(balancedRow,findsOneWidget);
    print('Exact current English label, legacy first=${legacyFirst()} ($code)');
    expect(legacyFirst(),isFalse,reason:'Exact current label must precede the former alias');
    await query(balanced);
    expect(balancedRow,findsOneWidget);
    if(code=='en')expect(legacyFirst(),isFalse);
    await query('Skipper Refined');
    expect(balancedRow,findsOneWidget,reason:'Old name remains searchable');
    expect(legacyRow,findsNothing);
    await query('Skipper Balanced');
    // Filters still control eligibility. Searching does not star/unstar or
    // force an exact row into a collection it does not belong to.
    await tap(find.widgetWithText(ChoiceChip,app.tr('Favourites')));
    expect(legacyRow,findsOneWidget);expect(balancedRow,findsNothing);
    final all=find.widgetWithText(ChoiceChip,app.tr('All'));
    if(all.evaluate().isEmpty){
      final filters=find.byWidgetPredicate((w)=>w is ListView&&w.scrollDirection==Axis.horizontal);
      await tester.drag(filters,const Offset(250,0));await tester.pumpAndSettle();
    }
    await tap(all);
    expect(legacyFirst(),isFalse);expect(writes,isEmpty);expect(last,before);
    // Clearing returns the original ordering and exact search applies the
    // stable Refined ID under the new Balanced label.
    await tap(find.byTooltip(app.tr('Clear search')));
    expect(legacyFirst(),isTrue);
    await query('Skipper Balanced');
    await tap(balancedRow);
    expect(last['Profile'],2);
    expect(last['fill'],before['fill']);
    expect(writes,isNotEmpty);
    expect((writes.last['stars/Profile'] as List),['Skipper Balanced']);
    expect((writes.last['recent/Profile'] as List).first,'Skipper Refined');
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
