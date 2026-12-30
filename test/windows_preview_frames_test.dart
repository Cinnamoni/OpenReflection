// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/desktop_preview_frames.dart';
List<int> header(Object? length,{int id=1})=>utf8.encode(jsonEncode({'id':id,'binaryPreview':length,'result':{'width':1200}})+'\n');
void main(){
  test('Mixed frame stream preserves ownership, IDs and exact arbitrary bytes',(){
    final payload=Uint8List.fromList(List.generate(80003,(i)=>i%256));
    final stream=[...header(payload.length),...payload,
      ...utf8.encode('{"id":2,"result":{"ok":true}}\r\n'),
      ...header(3,id:3),0,10,255];
    for(final size in [1,29,4096,stream.length]){
      final codec=DesktopPreviewFrames(),results=<Map<String,dynamic>>[];
      for(int offset=0;offset<stream.length;offset+=size){
        final end=offset+size<stream.length?offset+size:stream.length;
        final chunk=Uint8List.fromList(stream.sublist(offset,end));
        results.addAll(codec.add(chunk));chunk.fillRange(0,chunk.length,0);
      }
      codec.finish();
      expect(results.map((r)=>r['id']),[1,2,3]);
      expect(results[0]['result']['bytes'],payload);
      expect(results[1]['result']['ok'],true);
      expect(results[2]['result']['bytes'],[0,10,255]);
      expect(identical(results[0]['result']['bytes'],results[2]['result']['bytes']),false);
    }
  });
  test('Malformed length and truncated response fail closed without yielding',(){
    for(final invalid in [null,0,-1,1.5,'3',DesktopPreviewFrames.maxPayload+1]){
      final decoder=DesktopPreviewFrames();
      expect(()=>decoder.add(header(invalid)).toList(),throwsFormatException);
    }
    final decoder=DesktopPreviewFrames();
    expect(decoder.add([...header(4),0,255]).toList(),isEmpty);
    expect(decoder.finish,throwsFormatException);
  });
}
