import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/collage_store.dart';

void main() {
  test('immutable image keys skip re-encoding and restore from one manifest',()async{
    final root=await Directory.systemTemp.createTemp('collage-reuse');
    addTearDown(()=>root.delete(recursive:true));
    final store=CollageStore(root);
    final keys=List<String?>.filled(2,null);
    final id=await store.save({'name':'First'},2,(i)async=>Uint8List.fromList([i+1]),
        remember:(i,key){keys[i]=key;});
    await store.save({'name':'Next'},2,(i)async=>throw StateError('unexpected decode'),
        replace:id,known:keys);
    final doc=await store.read(id);
    expect(await store.image(id,1,manifest:doc),[2]);
    await store.remove(id);
  });
  test('shared photos survive replacement, failed writes and deletion',()async{
    final root=await Directory.systemTemp.createTemp('shared-collages');
    addTearDown(()=>root.delete(recursive:true));
    final store=CollageStore(root);
    Future<Uint8List> input(int index)async=>Uint8List.fromList([index,42]);
    final one=await store.save({'name':'one'},2,input);
    final two=await store.save({'name':'two'},2,input);
    final pool=Directory('${root.path}/images');
    expect(await pool.list().length,2);
    await expectLater(store.save({'name':'changed'},2,(i)async{
      if(i==1)throw const FormatException();
      return Uint8List.fromList([10]);
    },replace:one),throwsFormatException);
    expect((await store.read(one))['name'],'one');
    expect(await store.save({'name':'edited'},2,input,replace:one),one);
    await store.remove(one);
    expect(await store.image(two,1),[1,42]);
    await store.remove(two);
    expect(await pool.list().length,0);
  });
  test('incomplete saves stay hidden and a new session reads the full board',
      () async {
    final root = await Directory.systemTemp.createTemp('board-test');
    addTearDown(() => root.delete(recursive: true));
    final first = CollageStore(root);
    await expectLater(
        first.save({'name': 'broken'}, 2, (i) async {
          if (i == 1) throw const FormatException();
          return Uint8List.fromList([1]);
        }),
        throwsFormatException);
    expect(await first.list(), isEmpty);
    final key = await first.save({'name': 'Summer', 'landscape': true}, 2,
        (i) async => Uint8List.fromList([i, 12]));
    final next = CollageStore(root);
    expect(await next.list(), [(key, 'Summer')]);
    expect((await next.read(key))['landscape'], isTrue);
    expect(await next.image(key, 1), [1, 12]);
    await expectLater(next.read('../bad'), throwsFormatException);
    await next.remove(key);
    expect(await first.list(), isEmpty);
  });
}
