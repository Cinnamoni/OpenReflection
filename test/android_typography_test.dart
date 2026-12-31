// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;
import 'support/android_typography.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{
    await app.loadLanguagePacks();
    await loadAndroidTypography();
  });
  tearDown(()=>app.selectAppLanguage('en'));
  testWidgets('Roboto has proportional advances',(tester)async{
    double measure(String text){
      final painter=TextPainter(text:TextSpan(text:text,
        style:const TextStyle(fontFamily:'Roboto',fontSize:16)),textDirection:TextDirection.ltr)..layout();
      final width=painter.width;
      painter.dispose();
      return width;
    }
    expect(measure('WWW'),greaterThan(measure('iii')*1.5));
  });
  for(final code in ['en','nb','de','ar']){
    testWidgets('Android wrapping at double scale ($code)',(tester)async{
      app.selectAppLanguage(code=='de'?'en':code);
      if(code!='de')expect(app.appLanguageCode.value,code);
      final label=code=='de'?'Anpassungen zurücksetzen':app.tr('Reset adjustments');
      final theme=app.studioTheme(Brightness.dark);
      await tester.pumpWidget(MaterialApp(theme:theme,home:Scaffold(body:Builder(
        builder:(ctx)=>MediaQuery(data:MediaQuery.of(ctx).copyWith(textScaler:TextScaler.linear(2)),
          child:Directionality(textDirection:code=='ar'?TextDirection.rtl:TextDirection.ltr,
            child:SizedBox(width:288,child:OutlinedButton(onPressed:(){},
              child:Text(label,textAlign:TextAlign.center,style:const TextStyle(fontFamily:'Roboto'))))))))));
      final action=tester.getRect(find.byType(OutlinedButton));
      final text=tester.getRect(find.text(label));
      expect(action.height,greaterThanOrEqualTo(48));
      expect(text.intersect(action),text);
      expect((text.center.dx-action.center.dx).abs(),lessThan(1));
      expect(tester.takeException(),isNull);
    },variant:TargetPlatformVariant.only(TargetPlatform.android));
  }
}
