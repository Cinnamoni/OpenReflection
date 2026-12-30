// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(()async{await app.loadLanguagePacks();});
  tearDown(()=>app.selectAppLanguage('en'));
  test('Pending Windows installer guidance is available in all shipped languages',(){
    const warning='Close all OpenReflection windows. Wait for Setup to finish before reopening.';
    for(final code in ['en','ar','es','fr','hi','ja','nb','vi','zh']){
      app.selectAppLanguage(code);
      expect(app.currentLanguage.strings.containsKey(warning),isTrue,reason:code);
      final actual=app.tr(warning);
      expect(actual.trim(),isNotEmpty,reason:code);
      if(code!='en')expect(actual,isNot(warning),reason:code);
    }
  });
}
