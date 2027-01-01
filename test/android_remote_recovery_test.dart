// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/phone_transfer_controller.dart';
import 'package:openreflection_flutter/tap_pairing.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('A failed open can retry and only a confirmed arm consumes the request',()async{
    const channel=MethodChannel('test/remote-recovery');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final controller=PhoneTransferController(channel,acknowledge:true);
    final poller=controller.poller();
    final opened=<Object?>[];
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='tapPending')return 'request';
      expect(call.method,'tapOpened');
      opened.add(call.arguments);
      return true;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    await poller.check(()=>true,()async{throw PlatformException(code:'busy');});
    expect(opened,isEmpty);
    await poller.check(()=>true,controller.armed);
    await poller.check(()=>true,()async{fail('duplicate');});
    expect(opened,['request']);
  });
  test('Transfer states are independent of wording',(){
    expect(androidTapProgress({'phase':'upload','percent':28,'message':'Sender'}),
      (phase:TapPhase.sending,percent:28));
    expect(androidTapProgress({'phase':'accepted'}).phase,TapPhase.accepted);
    expect(androidTapProgress({'phase':'permission_denied'}).phase,TapPhase.failed);
    expect(androidTapProgress({'phase':'scan','busy':true}).phase,TapPhase.connecting);
  });
}
