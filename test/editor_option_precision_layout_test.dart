// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (large,rtl) in [(false,false),(true,false),(true,true)]){
    testWidgets('Option precision headers adapt to available text space (large=$large,rtl=$rtl)',(tester)async{
      tester.view.physicalSize=large?const Size(320,780):const Size(390,844);
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=large?2:1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng();
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        switch(call.method){
          case 'catalog':return {'Profile':['Default','Anime'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default','Adaptive'],'Mono':['Profile default'],'Texture':['Off'],
            'Filter':['Natural'],'languageCode':rtl?'ar':'en','projectTags':'{}'};
          case 'settings':return {'hardware':'skipper','presets':'{}','proEdit':true,
            'appearance':large?'Light':'Dark'};
          case 'projects':case 'list':return [];
          case 'pick':return true;
          case 'source':return [77,800,1000,1];
          case 'render':last=Map.of(call.arguments as Map);return {'texture':33,'thumb':png};
          case 'draft':return {'texture':22};
          case 'snapshot':case 'optionPreview':return png;
          case 'smartImage':return [];
          case 'saveProject':return true;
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
      await tap(find.text(app.tr('Looks')));
      await tap(find.byTooltip(app.tr('Looks')+' options'));
      final control=find.byKey(const ValueKey('option-control-Brightness'));
      if(control.evaluate().isEmpty){
        final panel=find.byKey(const ValueKey('option-panel-Looks'));
        await tester.scrollUntilVisible(control,120,scrollable:find.descendant(of:panel,matching:find.byType(Scrollable)).first);
      }
      await tester.ensureVisible(control);await tester.pumpAndSettle();
      Finder label()=>find.descendant(of:control,matching:find.text(app.tr('Brightness')));
      Finder action(String name){
        final tooltip=app.tr('Brightness')+' · '+app.tr(name);
        return find.descendant(of:control,matching:name=='Enter value'?find.byTooltip(tooltip):
          find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==tooltip));
      }
      final number=action('Enter value'),reset=action('Reset'),help=action('Help');
      final slider=find.byKey(const ValueKey('option-slider-Brightness'));
      final title=tester.getRect(label()),entry=tester.getRect(number);
      debugPrint('Brightness label width ${title.width}, header width ${tester.getSize(control).width}, label y ${title.center.dy}, value y ${entry.center.dy}');
      expect(label(),findsOneWidget);
      for(final button in [number,reset,help]){
        expect(tester.getSize(button).width,greaterThanOrEqualTo(48));
        expect(tester.getSize(button).height,greaterThanOrEqualTo(48));
      }
      if(large){
        expect(title.bottom,lessThanOrEqualTo(entry.top+.1),reason:'Give enlarged labels their own readable line rather than breaking words beside the actions');
        expect(title.width,greaterThan(tester.getSize(control).width*.8));
      }else{
        expect(title.center.dy,closeTo(entry.center.dy,1),reason:'Keep ordinary text controls compact');
      }
      expect(tester.getRect(reset).center.dy,closeTo(entry.center.dy,1));
      expect(tester.getRect(help).center.dy,closeTo(entry.center.dy,1));
      expect(tester.getRect(slider).top,greaterThanOrEqualTo(entry.bottom-.1));
      expect(rtl?tester.getCenter(reset).dx<entry.center.dx:tester.getCenter(reset).dx>entry.center.dx,isTrue);
      await tap(number);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField),'12');
      await tester.tap(find.widgetWithText(FilledButton,app.tr('Apply')));await tester.pumpAndSettle();
      await tester.ensureVisible(control);await tester.pumpAndSettle();
      expect(tester.widget<Slider>(slider).value,12);
      expect(tester.getRect(number).width,closeTo(entry.width,.1));
      expect(tester.getRect(label()).width,closeTo(title.width,.1),reason:'The modification mark must not reflow the label');
      await tap(reset);
      expect(tester.widget<Slider>(slider).value,0);
      expect(last['Brightness'],0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
