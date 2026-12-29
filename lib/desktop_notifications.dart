// SPDX-License-Identifier: GPL-3.0-only
import 'desktop_bridge.dart';

enum DesktopNotificationStatus {disabled,ready,blocked,unavailable,foreground,submitted,failed}

/// Windows-only opt-in. Native Windows checks real foreground ownership,
/// shortcut identity and OS/user policy immediately before a toast request.
class DesktopNotifications {
  static bool _enabled=false;
  static int _ticket=0;
  static bool get enabled=>_enabled;
  static const languages={'en','nb','es','fr','hi','ja','vi','zh','ar'};
  static Future<void> restore(Future<bool?> Function() read)async{
    final ticket=++_ticket;_enabled=false;
    try{
      final stored=await read();
      if(ticket==_ticket)_enabled=stored==true;
    }catch(_){/* Fail closed. */}
  }
  static Future<bool> save(bool enabled,Future<bool?> Function(bool) persist)async{
    final ticket=++_ticket;
    // Opt out immediately for this session, even if durable storage fails.
    if(!enabled)_enabled=false;
    final acknowledged=await persist(enabled)==true;
    if(ticket==_ticket)_enabled=acknowledged&&enabled;
    return acknowledged;
  }
  static DesktopNotificationStatus parse(String? value)=>switch(value){
    'ready'=>DesktopNotificationStatus.ready,
    'blocked'=>DesktopNotificationStatus.blocked,
    'foreground'=>DesktopNotificationStatus.foreground,
    'submitted'=>DesktopNotificationStatus.submitted,
    'failed'=>DesktopNotificationStatus.failed,
    _=>DesktopNotificationStatus.unavailable,
  };
  static Future<DesktopNotificationStatus> capability()async{
    try{return parse(await WindowsFileActions.picker.invokeMethod<String>('nativeNotificationCapability'));}
    catch(_){return DesktopNotificationStatus.unavailable;}
  }
  static Future<DesktopNotificationStatus> exportCompleted(String code)async{
    if(!_enabled)return DesktopNotificationStatus.disabled;
    try{return parse(await WindowsFileActions.picker.invokeMethod<String>('notifyExportComplete',
      languages.contains(code)?code:'en'));}
    catch(_){return DesktopNotificationStatus.failed;}
  }
  /// Batch completion carries only a whitelisted locale and error flag.
  /// The native service reuses the same identity and foreground/policy checks.
  static Future<DesktopNotificationStatus> batchCompleted(String code,{required bool hadErrors})async{
    if(!_enabled)return DesktopNotificationStatus.disabled;
    try{return parse(await WindowsFileActions.picker.invokeMethod<String>('notifyBatchComplete',{
      'language':languages.contains(code)?code:'en','hadErrors':hadErrors,
    }));}
    catch(_){return DesktopNotificationStatus.failed;}
  }
  static bool needsLocalNotice(DesktopNotificationStatus result)=>result!=DesktopNotificationStatus.submitted;
}
