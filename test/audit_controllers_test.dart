// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/editor_history.dart';
import 'package:openreflection_flutter/editor_render_controller.dart';
import 'package:openreflection_flutter/project_save_controller.dart';
import 'package:openreflection_flutter/library_controller.dart';
import 'package:openreflection_flutter/phone_transfer_controller.dart';
import 'package:openreflection_flutter/desktop_wire_codec.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('audit.test');
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(channel,null));

  test('unchanged gesture restores displaced history and redo',(){
    final edits=EditorHistory();
    for(var i=0;i<30;i++){edits.remember({'n':i});}
    edits.future.add({'n':31});
    final entry=edits.begin({'n':30});
    edits.settle(entry,{'n':30});
    expect(edits.past.length,30);
    expect(edits.past.first['n'],0);
    expect(edits.step({'n':30},forward:true),{'n':31});
    expect(edits.step({'n':31},forward:false),{'n':30});
  });
  test('superseded draft widths coalesce while the first is in flight',()async{
    final controller=EditorRenderController(),gate=Completer<void>();
    final widths=<int>[];
    Future<void> draw(int w)async{widths.add(w);await gate.future;}
    final first=controller.draft(120,()=>true,draw);
    await controller.draft(240,()=>true,draw);
    await controller.draft(360,()=>true,draw);
    gate.complete();
    await first;
    expect(widths,[120,360]);
  });
  test('save failure leaves later writes runnable and duplicate saves cheap',()async{
    final saves=ProjectSaveController(),gate=Completer<void>();
    final log=<String>[];
    final first=saves.save('key','bad',()async=>null,(_)async{
      log.add('bad');await gate.future;throw StateError('failed');
    });
    final check=expectLater(first,throwsStateError);
    Future<bool> save()=>saves.save('key','good',()async=>null,(_)async{log.add('good');return true;});
    final second=save();
    gate.complete();await check;
    expect(await second,isTrue);
    expect(await save(),isTrue);
    expect(log,['bad','good']);
  });
  test('pending phone requests are handled only once',()async{
    messenger.setMockMethodCallHandler(channel,(call)async=>'id');
    final owner=PhoneTransferController(channel,acknowledge:false);
    final poller=owner.poller();
    int count=0;
    Future<void> open()async{count++;}
    await owner.present(()=>poller.check(()=>true,open));
    expect(count,0);
    await poller.check(()=>true,open);
    await poller.check(()=>true,open);
    expect(count,1);
  });
  test('initial Library data skips duplicate index lookup',()async{
    messenger.setMockMethodCallHandler(channel,(call)async{
      expect(call.method,'projects');return [];
    });
    final snapshot=await const LibraryController(channel).load('{"tags":{}}');
    expect(snapshot.projects,isEmpty);
    expect(snapshot.index['tags'],isEmpty);
  });
  test('wire codec preserves nested bytes and signed samples',(){
    final payload={'png':Uint8List.fromList([10,0,255]),'samples':Int32List.fromList([-1,12])};
    final decoded=DesktopWireCodec.decode(DesktopWireCodec.encode(payload)) as Map;
    expect(decoded['png'],isA<Uint8List>());
    expect(decoded['samples'],isA<Int32List>());
    expect(decoded,payload);
  });
}
