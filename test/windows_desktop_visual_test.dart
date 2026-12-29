// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  test('desktop presentation preferences are bounded and resolve system brightness',(){
    final prefs=app.DesktopVisualSettings.fromJson({'style':'Fluent System','density':'Compact','systemAccent':true});
    expect(prefs.brightness(Brightness.dark,Brightness.light),Brightness.light);
    expect(prefs.brightness(Brightness.light,Brightness.dark),Brightness.dark);
    expect(app.DesktopVisualSettings.fromJson(prefs.toJson()).toJson(),prefs.toJson());
    expect(app.DesktopVisualSettings.fromJson({'style':'unsupported','density':1}).toJson(),
      const app.DesktopVisualSettings().toJson());
    expect(prefs.copyWith(style:'Fluent Dark').brightness(Brightness.light,Brightness.light),Brightness.dark);
    expect(prefs.copyWith(style:'Fluent Light').brightness(Brightness.dark,Brightness.dark),Brightness.light);
  });
  test('system accent remains readable on selected desktop button text',(){
    for(final light in [false,true]){
      final text=(light?Colors.white:Colors.black).computeLuminance();
      for(final input in [Colors.black,Colors.white,Colors.red,Colors.green,Colors.blue,Colors.yellow]){
        final output=app.desktopAccessibleAccent(input,light?Brightness.light:Brightness.dark).computeLuminance();
        final ratio=light?(text+.05)/(output+.05):(output+.05)/(text+.05);
        expect(ratio,greaterThanOrEqualTo(4.5));
      }
    }
  });
  for(final desktop in [true,false])testWidgets('desktop visual preference is isolated from Android ($desktop)',(tester)async{
    debugDefaultTargetPlatformOverride=desktop?TargetPlatform.windows:TargetPlatform.android;
    addTearDown(()=>debugDefaultTargetPlatformOverride=null);
    tester.view.physicalSize=const Size(1280,800);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    var reads=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':'en'};
        case 'settings':return {'presets':'{}','hardware':'skipper','appearance':'Dark','animationMode':'Off'};
        case 'projects':case 'list':return [];
        case 'desktopVisual':reads++;return jsonEncode({'style':'Fluent Light','density':'Compact','systemAccent':false});
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    app.main();await tester.pumpAndSettle();
    final theme=Theme.of(tester.element(find.byKey(const ValueKey('home-choose-photo'))));
    expect(reads,desktop?1:0);
    expect(theme.brightness,desktop?Brightness.light:Brightness.dark);
    expect(theme.colorScheme.primary,desktop?const Color(0xff005fb8):app.accent);
    expect(theme.visualDensity.vertical,desktop?-1:0);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;
  });
}
