import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {await app.loadLanguagePacks();});

  testWidgets('All editor catalogue searches retain keyboard focus and apply matching options',
      (tester) async {
    tester.view.physicalSize=const Size(360,740);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    final png=onePixelPng();
    Map last={};
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call) async {
      switch(call.method){
        case 'catalog':
          return {'optionShelf':'{}','Profile':['Default','Anime','Manga','People','Nature'],
            'defaultColor':0,'Color':['Off','Skipper','Cel Colour'],
            'Dither':['Profile default','Atkinson','Adaptive','Adaptive ordered'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural']};
        case 'settings':return {'proEdit':true,'presets':'{}','hardware':'skipper'};
        case 'projects':case 'list':return [];
        case 'pick':return true;
        case 'source':return [77,800,1000];
        case 'optionPreview':case 'snapshot':return png;
        case 'render':case 'draft':
          last=Map.of(call.arguments as Map);
          return {'texture':1200,'width':1200,'resize':'cached','prepared':true,
            'processing':10,'display':1};
        case 'smartImage':return [];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }
    await tap(find.text('Choose photo'));
    await tap(find.text('Looks'));
    await tap(find.byTooltip('Looks options'));

    for(final entry in [
      (group:'Looks',key:'Profile',query:'ANIME',alias:'anime classic',label:'Anime Classic',id:1),
      (group:'Color',key:'Color',query:'CEL COLOUR',alias:'illustration vivid',label:'Illustration Vivid',id:2),
      (group:'Dither',key:'Dither',query:'ADAPTIVE REGIONAL',alias:'regional diffusion',label:'Regional Diffusion',id:2),
    ]){
      await tap(find.byKey(ValueKey('option-tab-${entry.group}')));
      await tap(find.byKey(ValueKey('option-choice-${entry.key}')));
      // Search from an empty collection as well as from All. On a phone
      // the collection chips disappear while the software keyboard is open.
      await tap(find.widgetWithText(ChoiceChip,'Favourites'));
      final field=find.byType(TextField);
      expect(field,findsOneWidget);
      await tester.tap(field);
      await tester.pump();
      final editable=find.byType(EditableText);
      final before=tester.state<EditableTextState>(editable);
      expect(before.widget.focusNode.hasFocus,isTrue);
      // Simulate the real Android IME resize, not enterText() after resize
      // (which would silently refocus a newly created TextField).
      tester.view.viewInsets=const FakeViewPadding(bottom:320);
      await tester.pumpAndSettle();
      expect(tester.state<EditableTextState>(editable),same(before));
      expect(before.widget.focusNode.hasFocus,isTrue);
      expect(find.widgetWithText(ChoiceChip,'Favourites'),findsNothing);

      tester.testTextInput.enterText('no such option');
      await tester.pumpAndSettle();
      expect(find.text('No matching options'),findsOneWidget);
      expect(before.widget.focusNode.hasFocus,isTrue);
      await tap(find.byTooltip('Clear search'));
      expect(tester.widget<TextField>(field).controller!.text,isEmpty);
      expect(before.widget.focusNode.hasFocus,isTrue);
      tester.testTextInput.enterText(entry.query);
      await tester.pumpAndSettle();
      expect(find.text(entry.label).hitTestable(),findsOneWidget);
      expect(find.text('No matching options'),findsNothing);
      tester.testTextInput.enterText(entry.alias);
      await tester.pumpAndSettle();
      expect(find.text(entry.label).hitTestable(),findsOneWidget);
      expect(before.widget.focusNode.hasFocus,isTrue);

      await tester.tap(find.text(entry.label).hitTestable());
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(last[entry.key],entry.id,reason:'Selected ${entry.key} preserves the native catalogue ID');
      expect(tester.takeException(),isNull);
    }
    await tester.tap(find.byKey(const ValueKey('option-done')));
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
