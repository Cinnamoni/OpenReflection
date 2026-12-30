// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  for(final (desktop,lang) in [(false,'en'),(false,'nb'),(true,'en')]){
    testWidgets('NFC tap vibration is stored on Android only ($desktop,$lang)',(tester)async{
      debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      app.selectAppLanguage(lang);
      addTearDown(()=>app.selectAppLanguage('en'));
      tester.view.devicePixelRatio=1;
      tester.view.physicalSize=desktop?const Size(1280,900):const Size(360,740);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final writes=<Map>[];
      String? strength;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        if(call.method=='settings')return {'hardware':'skipper','presets':'{}',
          'appearance':'Dark','animationMode':'Off','androidQuiet':true,
          if(strength!=null)'nfcTapVibration':strength};
        if(call.method=='setting'){
          final change=Map.of(call.arguments as Map);writes.add(change);
          strength=change['value'] as String;return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      Future<void> open()async{
        await tester.pumpWidget(MaterialApp(theme:app.studioTheme(Brightness.dark),
          home:const app.Workspace(null,null,initialCategory:'frame')));
        await tester.pumpAndSettle();
      }
      final row=find.byKey(const ValueKey('nfc-vibration-setting'));
      Finder level(String id)=>find.byKey(ValueKey('nfc-vibration-$id'));
      Future<void> choose(String selected,String next)async{
        await tester.ensureVisible(row);await tester.pumpAndSettle();
        expect(row.hitTestable(),findsOneWidget);
        await tester.tap(row);await tester.pumpAndSettle();
        expect(tester.widget<RadioListTile<String>>(level(selected)).groupValue,selected);
        await tester.ensureVisible(level(next));await tester.pumpAndSettle();
        await tester.tap(level(next));await tester.pumpAndSettle();
        expect(find.byType(AlertDialog),findsNothing);
      }
      await open();
      if(desktop){
        expect(row,findsNothing);
        expect(writes,isEmpty);
      }else{
        await choose('medium','strong');
        expect(writes,[{'key':'nfcTapVibration','value':'strong'}]);
        expect(tester.widget<ListTile>(row).subtitle, isA<Text>());
        expect((tester.widget<ListTile>(row).subtitle as Text).data,app.tr('Strong vibration'));
        await tester.pumpWidget(const SizedBox.shrink());await tester.pumpAndSettle();
        await open();
        await choose('strong','gentle');
        await choose('gentle','off');
        expect(writes,[{'key':'nfcTapVibration','value':'strong'},
          {'key':'nfcTapVibration','value':'gentle'},{'key':'nfcTapVibration','value':'off'}]);
        expect((tester.widget<ListTile>(row).subtitle as Text).data,app.tr('Off'));
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
