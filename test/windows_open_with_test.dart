// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_bridge.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  const photo=r'C:\Photos\Fjell 写真.JPG';
  test('Explorer launch accepts exactly one absolute supported photo, not flags or multiple files',(){
    expect(WindowsFileActions.launchPhotoPath([photo]),photo);
    expect(WindowsFileActions.launchPhotoPath([r'\\server\share\a.png']),r'\\server\share\a.png');
    expect(WindowsFileActions.launchPhotoPath([r'C:/Photos/Fjell 写真.JPG']),r'C:/Photos/Fjell 写真.JPG');
    for(final args in <List<String>>[
      [],[photo,photo],['relative.jpg'],['--photo.jpg'],['https://example.com/a.jpg'],
      [r'C:\Photos\preset.orlook'],[r'\\.\C:\a.png'],[r'\\?\C:\a.png'],
      [r'C:\Photos\bad.png'+'\u0000'],
      [r'C:\Photos\host.jpg:stream.png'],[r'\\server\share\host:stream.jpg'],
      [r'C:\Photos\bad?.png'],[r'C:\Photos\*.png'],[r'C:\Photos\bad|name.png'],
      [r'C:\Photos\bad<name>.png'],[r'C:\Photos\bad"name.png'],
      ['C:\\Photos\\bad\nname.png'],[r'C:\Photos\.png'],
    ]){
      expect(WindowsFileActions.launchPhotoPath(args),isNull,reason:args.toString());
    }
  });
  for(final mode in ['valid','invalid','stream','multiple','android','decode-failure']){
    testWidgets('Open With startup respects shared guarded import ($mode)',(tester)async{
      debugDefaultTargetPlatformOverride=mode=='android'?TargetPlatform.android:TargetPlatform.windows;
      addTearDown(()=>debugDefaultTargetPlatformOverride=null);
      tester.view.physicalSize=const Size(1280,800);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final png=onePixelPng(),calls=<String>[],opened=<List>[];
      final settings=Completer<Map>();
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call.method);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
            'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':'en','projectTags':'{}'};
          case 'settings':return settings.future;
          case 'projects':case 'list':return [];
          case 'pickPaths':opened.add(call.arguments as List);return mode=='decode-failure'?null:true;
          case 'source':return [-1,800,1000,1,png];
          case 'snapshot':return png;
          case 'draft':return {'bytes':png};
          case 'render':return {'bytes':png,'thumb':png};
          case 'saveProject':return true;
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      final arguments=mode=='invalid'?[r'C:\Photos\look.txt']:mode=='stream'?[r'C:\Photos\host.jpg:stream.png']:mode=='multiple'?[photo,photo]:[photo];
      app.main(arguments);await tester.pump();await tester.pump(const Duration(milliseconds:100));
      expect(calls,contains('settings'));
      expect(opened,isEmpty,reason:'Do not import before catalogue and settings');
      expect(find.byKey(const ValueKey('home-dashboard')),findsNothing);
      settings.complete({'presets':'{}','hardware':'skipper','animationMode':'Off'});
      await tester.pumpAndSettle();
      final attempted=mode=='valid'||mode=='decode-failure';
      expect(opened,attempted?[[photo]]:isEmpty,reason:'Bridge calls: $calls');
      expect(calls.where((c)=>c=='pick'),isEmpty,reason:'No native chooser');
      if(mode=='valid'){
        expect(calls,contains('source'));
        await tester.pump(const Duration(milliseconds:400));
        await tester.pumpAndSettle();
        expect(calls,contains('render'));
      }else{
        expect(calls.where((c)=>['source','render','draft'].contains(c)),isEmpty);
      }
      // Returning to the foreground must not import the entrypoint again.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(opened.length,attempted?1:0);
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;
    });
  }
}
