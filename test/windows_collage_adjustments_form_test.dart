// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  Finder by(String key)=>find.byKey(ValueKey(key));
  for(final (lang,ratio,mode,density) in [
    ('en',1.25,'Full','Comfortable'),('ar',2.0,'Off','Compact'),
  ])testWidgets('Windows collage adjustments retain draft values and explicit Apply ($lang)',(tester)async{
    debugDefaultTargetPlatformOverride=TargetPlatform.windows;
    app.selectAppLanguage(lang);
    addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
    tester.view.devicePixelRatio=ratio;
    tester.view.physicalSize=const Size(1280,900)*ratio;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final png=onePixelPng();
    int keeps=0,crops=0,designs=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      switch(call.method){
        case 'claimLaunchAnimation':return false;
        case 'catalog':return {'Profile':['Default'],'Color':['Off','Skipper'],'defaultColor':1,
          'Dither':['Profile default'],'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],'languageCode':lang};
        case 'settings':return {'presets':'{}','hardware':'skipper','languageCode':lang,'appearance':'Light','animationMode':mode};
        case 'desktopVisual':return '{"style":"Shared","density":"$density"}';
        case 'projects':case 'list':return [];
        case 'photos':return [for(int id=1;id<=3;id++){'id':id,'w':1200,'h':1600,'png':png}];
        case 'collageKeep':keeps++;return true;
        case 'collageCrop':crops++;return png;
        case 'design':designs++;return true;
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> waitFor(bool Function() condition)async{
      for(int i=0;i<150&&!condition();i++){
        await tester.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:15)));
        await tester.pump(const Duration(milliseconds:16));
      }
      expect(condition(),isTrue);await tester.pumpAndSettle();
    }
    Future<void> tap(Finder target)async{
      await tester.ensureVisible(target.last);await tester.pumpAndSettle();
      expect(target.last.hitTestable(),findsOneWidget);
      await tester.tap(target.last);await tester.pumpAndSettle();
    }
    await tester.runAsync(()async{app.main();});await tester.pump();
    final home=by('home-create-collage');
    await waitFor(()=>home.hitTestable().evaluate().isNotEmpty);
    await tap(home);
    final choose=find.text(app.tr('Choose 2–12 photos'));
    if(choose.evaluate().isNotEmpty){await tester.tap(choose);}
    else{
      await tap(find.byType(PopupMenuButton<String>));
      await tester.tap(find.text(app.tr('Replace all photos')));
    }
    await tester.pump();
    await waitFor(()=>keeps>0&&find.text(app.tr('Open in editor')).evaluate().isNotEmpty);
    final board=by('collage-board'),form=by('windows-form-dialog');
    final counts=(keeps,crops,designs);
    Future<void> open()async{
      await tap(find.byTooltip(app.tr('Tools')));
      final option=find.text(app.tr('Adjustments'));
      final popup=ModalRoute.of(tester.element(option))!;
      bool closed=false;popup.completed.then((_)=>closed=true);
      await tester.tap(option);await tester.pump();
      if(!closed)expect(form,findsNothing,reason:'The menu must depart before the form opens');
      await tester.pumpAndSettle();
      expect(closed,isTrue);expect(form,findsOneWidget);
    }
    Finder slider(String key)=>by('windows-collage-adjust-slider-$key');
    double value(String key)=>tester.widget<Slider>(slider(key)).value;
    final keys=['Brightness','Contrast','Saturation'];
    final cancel=by('windows-collage-adjust-cancel'),apply=by('windows-collage-adjust-apply');
    await open();
    expect(Directionality.of(tester.element(form)),lang=='ar'?TextDirection.rtl:TextDirection.ltr);
    final ruler=tester.getRect(slider('Brightness'));
    for(final key in keys){
      expect(value(key),0);
      final label=tester.getRect(by('windows-collage-adjust-label-$key'));
      final number=tester.getRect(by('windows-collage-adjust-value-$key'));
      expect(lang=='ar'?label.left-number.right:number.left-label.right,greaterThanOrEqualTo(8));
      expect(tester.getRect(slider(key)).width,ruler.width);
    }
    expect(tester.widget<TextButton>(cancel).autofocus,isTrue);
    Future<double> changeBrightness()async{
      await tester.ensureVisible(slider('Brightness'));await tester.pumpAndSettle();
      final rect=tester.getRect(slider('Brightness'));
      await tester.tapAt(Offset(rect.left+rect.width*(lang=='ar'?0.25:0.75),rect.center.dy));
      await tester.pumpAndSettle();
      expect(value('Brightness'),greaterThan(0));return value('Brightness');
    }
    final pending=await changeBrightness();
    tester.platformDispatcher.textScaleFactorTestValue=2;
    tester.view.physicalSize=const Size(460,340)*ratio;await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    for(final key in keys){
      await tester.ensureVisible(slider(key));await tester.pumpAndSettle();
      expect(slider(key).hitTestable(),findsOneWidget);
      expect(value(key),key=='Brightness'?pending:0);
    }
    await tester.ensureVisible(apply);await tester.pumpAndSettle();
    expect(apply.hitTestable(),findsOneWidget);
    await tap(cancel);
    expect(form,findsNothing);expect((keeps,crops,designs),counts);
    expect(by('windows-collage-short-workspace'),findsOneWidget);
    final openEditor=find.text(app.tr('Open in editor'));
    await tester.ensureVisible(openEditor);await tester.pumpAndSettle();
    expect(openEditor.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    tester.platformDispatcher.textScaleFactorTestValue=1;
    tester.view.physicalSize=const Size(1280,900)*ratio;await tester.pumpAndSettle();
    await open();expect(value('Brightness'),0);
    final changed=await changeBrightness();
    await tap(apply);expect(form,findsNothing);expect(board,findsOneWidget);
    await open();expect(value('Brightness'),closeTo(changed,.0001));
    await tap(by('windows-collage-adjust-reset'));expect(value('Brightness'),0);
    await tap(cancel);
    await open();expect(value('Brightness'),closeTo(changed,.0001));
    await tap(cancel);
    expect((keeps,crops,designs),counts);expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
  });
}
