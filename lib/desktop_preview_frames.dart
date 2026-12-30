// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';

/// Experimental mixed protocol reader. Legacy JSON remains readable, while
/// binary payloads are allocated exactly once and never alias a stream chunk.
class DesktopPreviewFrames {
  static const maxPayload=16*1024*1024;
  static const maxHeader=64*1024;
  static const maxLegacy=128*1024*1024;
  final _line=BytesBuilder(copy:true);
  Map<String,dynamic>? _header;
  Uint8List? _body;
  int _offset=0;
  int lastWireBytes=0, _headerBytes=0;

  Iterable<Map<String,dynamic>> add(List<int> chunk) sync*{
    var at=0;
    while(at<chunk.length){
      final body=_body;
      if(body!=null){
        final count=body.length-_offset<chunk.length-at?body.length-_offset:chunk.length-at;
        body.setRange(_offset,_offset+count,chunk,at);
        at+=count;_offset+=count;
        if(_offset==body.length){
          final data=_header!;
          (data['result'] as Map<String,dynamic>)['bytes']=body;
          _body=null;_header=null;_offset=0;
          lastWireBytes=_headerBytes+body.length;
          yield data;
        }
        continue;
      }
      final end=chunk.indexOf(10,at);
      final stop=end<0?chunk.length:end;
      if(_line.length+stop-at>maxLegacy)throw const FormatException('Desktop reply too large');
      if(stop>at){
        if(chunk is Uint8List)_line.add(Uint8List.sublistView(chunk,at,stop));
        else _line.add(chunk.sublist(at,stop));
      }
      at=stop+(end<0?0:1);
      if(end<0)continue;
      final bytes=_line.takeBytes();
      final raw=jsonDecode(utf8.decode(bytes));
      if(raw is! Map<String,dynamic>||raw['id'] is! int)throw const FormatException('Desktop reply header');
      if(!raw.containsKey('binaryPreview')){
        lastWireBytes=bytes.length+1;yield raw;continue;
      }
      final length=raw['binaryPreview'], result=raw['result'];
      if(bytes.length>maxHeader||length is! int||length<=0||length>maxPayload||
          result is! Map<String,dynamic>||result.containsKey('bytes')||raw.containsKey('error'))
        throw const FormatException('Desktop binary preview header');
      _header=raw;_headerBytes=bytes.length+1;
      _body=Uint8List(length);
    }
  }
  void finish(){
    if(_body!=null||_line.isNotEmpty)throw const FormatException('Truncated desktop reply');
  }
}
