// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'package:flutter/services.dart';

/// Each polling surface remembers the last handled request. The dialog
/// reservation is shared so that two surfaces never arm the same transfer.
class PhoneTransferController {
  final MethodChannel channel;
  final bool acknowledge;
  PhoneTransferController(this.channel,{required this.acknowledge});
  bool _open=false;
  String? _opening;
  bool _armed=false;
  Future<void> armed()async{
    final request=_opening;
    if(!acknowledge||request==null||_armed)return;
    _armed=true;
    try{await channel.invokeMethod<bool>('tapOpened',request);}
    on PlatformException{/* Keep the local reservation. */}
    on MissingPluginException{/* Older Android host. */}
  }
  Future<void> present(Future<void> Function() show)async{
    if(_open)return;
    _open=true;
    try{await show();}finally{_open=false;}
  }
  Future<void> stop()async{
    try{await channel.invokeMethod<bool>('tapStop');}catch(_){/* Already disconnected. */}
  }
  PhoneRequestPoller poller()=>PhoneRequestPoller._(this);
}

class PhoneRequestPoller {
  final PhoneTransferController owner;
  PhoneRequestPoller._(this.owner);
  String? _last;
  bool _checking=false;
  Future<void> check(bool Function() available,Future<void> Function() open,{bool inDialog=false})async{
    bool eligible()=> (!owner._open||inDialog)&&available();
    if(_checking||!eligible())return;
    _checking=true;
    try{
      final request=await owner.channel.invokeMethod<String>('tapPending');
      if(request==null||request.isEmpty||request==_last||!eligible())return;
      if(owner._opening!=null)return;
      owner._opening=request;
      owner._armed=false;
      try{
        await open();
        if(!owner.acknowledge||owner._armed)_last=request;
      }finally{owner._opening=null;}
    }on PlatformException{/* Retry on the next poll. */}
    on MissingPluginException{/* Manual operation on older hosts. */}
    finally{_checking=false;}
  }
}
