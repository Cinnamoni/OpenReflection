// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final language in ['en','ar'])
    testWidgets('Windows colour comparison selectors reflow without requesting new proofs ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(language);addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.physicalSize=const Size(1440,900);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const names=['Off','Skipper','Paperlesspaper DKE 13.3','Enhanced Official'];
      final proofs=<Map>[],calls=<String>[];
      int? selected;
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        if(call.method=='inkProof'){
          proofs.add(Map.of(call.arguments as Map));
          return {'texture':call.arguments['proofSlot']=='a'?91:92};
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
        builder:(_,child)=>Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,child:child!),
        home:Builder(builder:(context)=>Scaffold(body:Center(child:TextButton(onPressed:()async{
          selected=await Navigator.of(context).push<int>(MaterialPageRoute(builder:(_)=>app.ColourComparison(
            names:names,settings:app.editorDefaults(1),conserveMotion:true)));
        },child:const Text('Open comparison')))))));
      await tester.tap(find.text('Open comparison'));await tester.pumpAndSettle();
      final a=find.byKey(const ValueKey('colour-a')),b=find.byKey(const ValueKey('colour-b'));
      final artwork=find.byWidgetPredicate((w)=>w is Texture&&w.textureId==92);
      final viewport=find.ancestor(of:artwork,matching:find.byWidgetPredicate(
        (w)=>w is GestureDetector&&w.onScaleStart!=null)).first;
      expect(proofs,hasLength(2));
      bool row()=> (tester.getRect(a).center.dy-tester.getRect(b).center.dy).abs()<1;
      expect(row(),isTrue);
      final before=List.of(calls);
      tester.view.physicalSize=const Size(720,640);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      await tester.pumpAndSettle();
      expect(row(),isFalse);
      expect(tester.getRect(a).bottom,lessThan(tester.getRect(b).top));
      expect(tester.getRect(a).width,greaterThan(650));
      expect(tester.getRect(a).width,tester.getRect(b).width);
      expect(Directionality.of(tester.element(a)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
      expect(tester.getRect(viewport).height,greaterThan(100));
      expect(calls,before);
      final geometry=tester.getRect(viewport);
      for(final (field,id,slot) in [(a,2,'a'),(b,3,'b')]){
        await tester.ensureVisible(field);await tester.pumpAndSettle();
        expect(field.hitTestable(),findsOneWidget);
        final menu=tester.widget<DropdownMenu<int>>(field);
        menu.onSelected!(id);await tester.pumpAndSettle();
        expect(proofs.last['Color'],id);expect(proofs.last['proofSlot'],slot);
        // The measured header is based on all choices, not the selected name.
        expect(tester.getRect(viewport),geometry);
        expect(tester.takeException(),isNull);
      }
      final changed=List.of(calls);
      tester.view.physicalSize=const Size(1440,900);
      tester.platformDispatcher.textScaleFactorTestValue=1;
      await tester.pumpAndSettle();
      expect(row(),isTrue);
      expect(tester.widget<DropdownMenu<int>>(a).initialSelection,2);
      expect(tester.widget<DropdownMenu<int>>(b).initialSelection,3);
      expect(calls,changed);
      expect(calls.where((c)=>['saveProject','render','draft'].contains(c)),isEmpty);
      final use=find.widgetWithText(FilledButton,app.tr('Use B'));
      await tester.ensureVisible(use);await tester.pumpAndSettle();
      await tester.tap(use);await tester.pumpAndSettle();
      expect(selected,3);expect(proofs,hasLength(4));
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
