// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show listEquals,mapEquals;

class ProjectSaveController {
  Timer? _timer;
  Future<void> _tail=Future.value();
  String? _key,_state;
  Uint8List? _thumbnail;
  final encodedEdits=Expando<({Map<String,num> copy,String json})>();
  String encodeEdit(Map<String,num> edit){
    final old=encodedEdits[edit];
    if(old!=null&&mapEquals(old.copy,edit))return old.json;
    final json=jsonEncode(edit);
    encodedEdits[edit]=(copy:{...edit},json:json);
    return json;
  }

  void cancel()=>_timer?.cancel();
  void debounce(void Function() flush){
    cancel();
    _timer=Timer(const Duration(milliseconds:320),flush);
  }
  void forget(){
    _key=null;_state=null;_thumbnail=null;
  }
  Future<bool> save(String key,String state,Future<Uint8List?> Function() thumbnail,
      Future<bool> Function(Uint8List?) write){
    final result=_tail.then((_)async{
      final thumb=await thumbnail();
      final same=_key==key;
      final changed=thumb!=null&&(!same||!listEquals(thumb,_thumbnail));
      if(same&&_state==state&&!changed)return true;
      if(!await write(changed?thumb:null))return false;
      if(!same)_thumbnail=null;
      _key=key;_state=state;
      if(changed)_thumbnail=thumb;
      return true;
    });
    // A failed write belongs to its caller and must not poison the queue.
    _tail=result.then<void>((_) {},onError:(Object _) {});
    return result;
  }
}
