// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/main.dart' as app;

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Only foreground, distinct Windows sends trigger the NFC popup',()async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final requests=app.PhoneTapRequests();
    String? pending;
    var opens=0, polls=0;
    var available=true;
    messenger.setMockMethodCallHandler(app.bridge,(call)async{
      expect(call.method,'tapPending');
      polls++;
      return pending;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(app.bridge,null));
    Future<void> check()=>requests.check(()=>available,()async{opens++;});
    await check();
    expect(opens,0);
    pending='first';
    available=false;
    await check();
    expect(polls,1);
    available=true;
    await Future.wait([check(),check()]);
    expect(opens,1);
    await check();
    expect(opens,1);
    pending='second';
    await check();
    expect(opens,2);
  });
}
