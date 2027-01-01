// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/image_fixture.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  Finder by(String key)=>find.byKey(ValueKey(key));
  for(final (language,ratio,density) in [('en',1.25,'Comfortable'),('ar',2.0,'Compact')])
    testWidgets('Windows rendering report aligns and reflows pigment figures ($language)',(tester)async{
      debugDefaultTargetPlatformOverride=TargetPlatform.windows;
      app.selectAppLanguage(language);
      addTearDown((){debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');});
      tester.view.devicePixelRatio=ratio;
      tester.view.physicalSize=const Size(1440,960)*ratio;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final png=onePixelPng();
      const names=['Black','White','Yellow','Red','Blue','Green'];
      const counts=[400000,300000,500000,200000,300000,220000];
      final report={'image':png,'accuracy':png,'crop':png,'bands':[60000,30000,18000,12000],
        'counts':counts,'outside':10000,'black':100,'white':100,'changes':20000,'error':.123};
      final calls=<MethodCall>[];
      int reports=0;
      Map last={};
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(app.bridge,(call)async{
        calls.add(call);
        switch(call.method){
          case 'claimLaunchAnimation':return false;
          case 'catalog':return {'optionShelf':'{}','advanced':true,'Profile':['Default','Anime','Manga','People'],
            'defaultColor':1,'Color':['Off','Skipper'],'Dither':['Profile default','Adaptive'],
            'Mono':['Profile default'],'Texture':['Off'],'Filter':['Natural'],
            'languageCode':language,'projectTags':'{}'};
          case 'settings':return {'presets':'{}','hardware':'skipper','proEdit':true,'advanced':true,
            'animationMode':'Off','languageCode':language};
          case 'desktopVisual':return '{"style":"Shared","density":"$density"}';
          case 'projects':case 'list':return [];
          case 'pick':case 'saveProject':return true;
          case 'source':return [77,800,1000,1];
          case 'snapshot':case 'optionPreview':return png;
          case 'renderReport':reports++;return report;
          case 'render':last=Map.of(call.arguments as Map);return {'texture':1200,'thumb':png};
          case 'draft':return {'texture':300};
          case 'smartImage':return [];
        }
        return null;
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
      Future<void> tap(Finder target)async{
        await tester.ensureVisible(target);await tester.pumpAndSettle();
        expect(target.hitTestable(),findsOneWidget);
        await tester.tap(target);await tester.pumpAndSettle();
      }
      app.main();await tester.pumpAndSettle();
      await tap(by('home-choose-photo'));
      final original=Map.of(last);
      int editCalls()=>calls.where((c)=>const ['render','draft','saveProject'].contains(c.method)).length;
      final before=editCalls();
      Future<void> openReport()async{
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        final search=find.descendant(of:find.byType(app.DesktopCommandPalette),matching:find.byType(TextField));
        await tester.enterText(search,app.tr('Report'));await tester.pumpAndSettle();
        await tap(by('windows-palette-tool-Report'));
      }
      await openReport();
      expect(reports,1);
      final pigments=by('windows-report-pigments'),close=by('windows-render-report-close');
      expect(pigments,findsOneWidget);
      await tester.ensureVisible(pigments);await tester.pumpAndSettle();
      final ruler=tester.getRect(by('windows-report-pigment-bar-0'));
      for(int i=0;i<names.length;i++){
        final row=by('windows-report-pigment-row-$i'),label=by('windows-report-pigment-label-$i');
        final value=by('windows-report-pigment-value-$i'),bar=by('windows-report-pigment-bar-$i');
        expect(tester.widget<Text>(label).data,app.tr(names[i]));
        expect(tester.widget<Text>(value).data,'${(counts[i]/19200).toStringAsFixed(1)}%');
        expect(tester.widget<LinearProgressIndicator>(bar).value,counts[i]/1920000);
        final l=tester.getRect(label),v=tester.getRect(value),b=tester.getRect(bar);
        expect(b.left,closeTo(ruler.left,.1));expect(b.width,closeTo(ruler.width,.1));
        expect(language=='ar'?l.left-b.right:b.left-l.right,greaterThanOrEqualTo(8));
        expect(language=='ar'?b.left-v.right:v.left-b.right,greaterThanOrEqualTo(8));
        expect(tester.getRect(row).contains(v.center),isTrue);
      }
      expect(Directionality.of(tester.element(pigments)),language=='ar'?TextDirection.rtl:TextDirection.ltr);
      tester.platformDispatcher.textScaleFactorTestValue=2;
      tester.view.physicalSize=const Size(460,350)*ratio;
      await tester.pumpAndSettle();
      for(int i=0;i<names.length;i++){
        final row=by('windows-report-pigment-row-$i'),label=by('windows-report-pigment-label-$i');
        final value=by('windows-report-pigment-value-$i'),bar=by('windows-report-pigment-bar-$i');
        await tester.ensureVisible(row);await tester.pumpAndSettle();
        final r=tester.getRect(row),l=tester.getRect(label),v=tester.getRect(value),b=tester.getRect(bar);
        expect(b.top,greaterThanOrEqualTo(l.bottom+4));
        expect(b.top,greaterThanOrEqualTo(v.bottom+4));
        expect(r.contains(l.center)&&r.contains(v.center),isTrue);
        expect(b.width,closeTo(r.width,.1));
        expect(tester.widget<LinearProgressIndicator>(bar).value,counts[i]/1920000);
      }
      expect(reports,1);expect(editCalls(),before);expect(last,original);
      expect(tester.takeException(),isNull);
      await tap(close);
      expect(pigments,findsNothing);expect(reports,1);
      expect(editCalls(),before);expect(last,original);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride=null;app.selectAppLanguage('en');
    });
}
