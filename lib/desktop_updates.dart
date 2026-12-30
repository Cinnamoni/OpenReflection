// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter/foundation.dart' show visibleForTesting, ChangeNotifier;

/// Only the official stable release naming scheme is accepted. Numeric minor
/// versions are two digits in tags; the Windows binary has a trailing .0.
class WindowsReleaseVersion implements Comparable<WindowsReleaseVersion> {
  final int major, minor;
  const WindowsReleaseVersion(this.major,this.minor);
  static WindowsReleaseVersion? parse(String value,{bool tag=false}){
    final pattern=tag?r'^v([1-9][0-9]{0,6})\.([0-9]{2})$':
      r'^([1-9][0-9]{0,6})\.([0-9]{1,2})(?:\.0)?$';
    final match=RegExp(pattern).firstMatch(value);
    return match==null||match.end!=value.length?null:
      WindowsReleaseVersion(int.parse(match[1]!),int.parse(match[2]!));
  }
  @override int compareTo(WindowsReleaseVersion other)=>major==other.major?
    minor.compareTo(other.minor):major.compareTo(other.major);
  @override String toString()=>'$major.${minor.toString().padLeft(2,'0')}';
}

enum WindowsUpdateStatus { available, current, unavailable, failed, invalid, unknownVersion }

class WindowsStableRelease {
  final WindowsReleaseVersion version;
  final List<String> assets;
  final String? digest;
  final int bytes;
  final int? installerId;
  const WindowsStableRelease(this.version,this.assets,{this.digest,this.bytes=0,this.installerId});
  String get url=>'https://github.com/Cinnamoni/OpenReflection/releases/tag/v$version';
  String assetUrl(String name)=>
    'https://github.com/Cinnamoni/OpenReflection/releases/download/v$version/$name';
  bool get installer=>assets.any((name)=>name.endsWith('-Setup.exe'));
  bool get portable=>assets.any((name)=>name.endsWith('.zip'));

  // A release containing only Android, source, CI artefacts, malformed
  // metadata or links outside the exact official repository is not eligible.
  static WindowsStableRelease? parse(Object? raw){
    if(raw is! Map||raw['draft'] is! bool||raw['prerelease'] is! bool||
        raw['tag_name'] is! String||raw['assets'] is! List)throw const FormatException('release metadata');
    if(raw['draft']==true||raw['prerelease']==true)return null;
    final version=WindowsReleaseVersion.parse(raw['tag_name'] as String,tag:true);
    if(version==null)return null;
    final prefix='OpenReflection-$version-Windows-x64';
    final allowed={'$prefix.zip','$prefix-Setup.exe'};
    final names=<String>{};
    String? digest;
    int bytes=0;
    int? installerId;
    final release=WindowsStableRelease(version,const []);
    if(raw['html_url']!=release.url)throw const FormatException('release URL');
    for(final asset in raw['assets'] as List){
      if(asset is! Map||asset['name'] is! String)throw const FormatException('asset metadata');
      final name=asset['name'] as String;
      if(!allowed.contains(name))continue;
      if(asset['state']!='uploaded'||asset['size'] is! int||(asset['size'] as int)<=0||
          asset['browser_download_url']!=release.assetUrl(name))throw const FormatException('asset URL or state');
      if(!names.add(name))throw const FormatException('duplicate asset');
      if(name.endsWith('-Setup.exe')){
        final id=asset['id'];
        if(id is int&&id>0)installerId=id;
        final hash=asset['digest'];
        if(hash is String&&RegExp(r'^sha256:[0-9a-f]{64}$').hasMatch(hash)&&
            hash.length==71&&(asset['size'] as int)<=256*1024*1024){
          digest=hash.substring(7);
          bytes=asset['size'] as int;
        }
      }
    }
    return names.isEmpty?null:WindowsStableRelease(version,List.unmodifiable(names.toList()..sort()),digest:digest,bytes:bytes,installerId:installerId);
  }
}
class WindowsUpdateResult {
  final WindowsUpdateStatus status;
  final WindowsStableRelease? release;
  const WindowsUpdateResult(this.status,[this.release]);
}
class WindowsUpdateResponse {
  final int status;
  final String body;
  const WindowsUpdateResponse(this.status,this.body);
}

class WindowsReleaseAccess {
  static const _channel=MethodChannel('org.openreflection/file_dialog');
  static bool valid(String value)=>value.length>=30&&value.length<=255&&
      RegExp(r'^github_pat_[a-zA-Z0-9_]+$').hasMatch(value);
  static Future<bool> saved()async=>
      await _channel.invokeMethod<bool>('hasWindowsReleaseAccess')==true;
  static Future<bool> save(String value)async=>valid(value)&&
      await _channel.invokeMethod<bool>('saveWindowsReleaseAccess',value)==true;
  static Future<bool> remove()async=>
      await _channel.invokeMethod<bool>('removeWindowsReleaseAccess')==true;

  static Future<String?> _read()async{
    if(!Platform.isWindows)return null;
    try{
      final value=await _channel.invokeMethod<String>('readWindowsReleaseAccess');
      if(value!=null&&!valid(value))throw PlatformException(code:'credential');
      return value;
    }on MissingPluginException{return null;}
  }

  // Construct both URLs locally. Neither the metadata nor Location headers
  // can choose where a bearer credential is sent.
  static Uri asset(int? id){
    if(id==null||id<=0)throw const FormatException('missing release asset id');
    return Uri.https('api.github.com','/repos/Cinnamoni/OpenReflection/releases/assets/$id');
  }
  static Map<String,String> headers(Uri uri,String? token,{int? assetId}){
    final api=assetId==null?Uri.parse(WindowsUpdateService.endpoint):asset(assetId);
    if(uri!=api)throw const FormatException('unexpected update API URL');
    if(token!=null&&!valid(token))throw const FormatException('invalid access');
    return {
      HttpHeaders.acceptHeader:assetId==null?'application/vnd.github+json':'application/octet-stream',
      if(token!=null)HttpHeaders.authorizationHeader:'Bearer $token',
    };
  }
}

class WindowsUpdateService {
  static const releasePage='https://github.com/Cinnamoni/OpenReflection/releases/latest';
  static const endpoint='https://api.github.com/repos/Cinnamoni/OpenReflection/releases?per_page=100';
  static const currentVersion=String.fromEnvironment('OPENREFLECTION_WINDOWS_VERSION');
  static const _channel=MethodChannel('org.openreflection/file_dialog');
  final Future<WindowsUpdateResponse> Function()? request;
  final String installed;
  const WindowsUpdateService({this.request,this.installed=currentVersion});
  @visibleForTesting
  static WindowsUpdateService? debugOverride;
  static WindowsUpdateService forPage(){
    WindowsUpdateService service=const WindowsUpdateService();
    assert((){service=debugOverride??service;return true;}());
    return service;
  }
  // A configured credential is used only for this fixed API request.
  static Future<WindowsUpdateResponse> _request() async {
    final client=HttpClient()..connectionTimeout=const Duration(seconds:12);
    try{
      return await (()async{
        final token=await WindowsReleaseAccess._read();
        final uri=Uri.parse(endpoint);
        final request=await client.getUrl(uri);
        request.followRedirects=false;
        WindowsReleaseAccess.headers(uri,token).forEach((key,value)=>request.headers.set(key,value));
        request.headers.set(HttpHeaders.userAgentHeader,'OpenReflection-Windows');
        final response=await request.close();
        if(response.statusCode!=200)return WindowsUpdateResponse(response.statusCode,'');
        final bytes=<int>[];
        await for(final chunk in response){
          if(bytes.length+chunk.length>2*1024*1024)throw const FormatException('release list too large');
          bytes.addAll(chunk);
        }
        return WindowsUpdateResponse(response.statusCode,utf8.decode(bytes));
      })().timeout(const Duration(seconds:20));
    }finally{client.close(force:true);}
  }
  Future<WindowsUpdateResult> check()async{
    try{
      final response=await (request??_request)();
      if(const [401,403,404,429].contains(response.status))
        return const WindowsUpdateResult(WindowsUpdateStatus.unavailable);
      if(response.status!=200)return const WindowsUpdateResult(WindowsUpdateStatus.failed);
      final raw=jsonDecode(response.body);
      if(raw is! List)throw const FormatException('release list');
      WindowsStableRelease? best;
      for(final item in raw){
        final release=WindowsStableRelease.parse(item);
        if(release!=null&&(best==null||release.version.compareTo(best.version)>0))best=release;
      }
      if(best==null)return const WindowsUpdateResult(WindowsUpdateStatus.unavailable);
      final version=WindowsReleaseVersion.parse(installed);
      if(version==null)return WindowsUpdateResult(WindowsUpdateStatus.unknownVersion,best);
      return WindowsUpdateResult(best.version.compareTo(version)>0?
        WindowsUpdateStatus.available:WindowsUpdateStatus.current,best);
    }on FormatException{
      return const WindowsUpdateResult(WindowsUpdateStatus.invalid);
    }catch(_){
      return const WindowsUpdateResult(WindowsUpdateStatus.failed);
    }
  }
  // Native side independently restricts this to the fixed official release
  // page or numeric versioned stable-release page, never an arbitrary URL.
  static Future<bool> openRelease([WindowsStableRelease? release])async{
    try{return await _channel.invokeMethod<bool>('openStableWindowsRelease',release?.url??releasePage)==true;}
    catch(_){return false;}
  }
}

class WindowsAutomaticUpdates extends ChangeNotifier {
  static final instance=WindowsAutomaticUpdates();
  static const _channel=MethodChannel('org.openreflection/file_dialog');
  static const _day=Duration(days:1);
  final WindowsUpdateService service;
  WindowsAutomaticUpdates({this.service=const WindowsUpdateService()});
  Directory? _root;
  bool get supported=>_root!=null;
  bool enabled=false,busy=false,saving=false,failed=false;
  double? progress;
  String? pending;
  WindowsUpdateResult? result;
  HttpClient? _client;
  Timer? _timer;
  Future<void>? _initializing;
  int _epoch=0;
  bool _retryAfterBusy=false;
  File _file(String name)=>File('${_root!.path}${Platform.pathSeparator}$name');
  Future<void> start()=>_initializing??=_start();
  Future<void> _start()async{
    try{
      final info=await _channel.invokeListMethod<String>('windowsUpdateInstall');
      if(info==null||info.length!=2||info[1].isEmpty||
          WindowsReleaseVersion.parse(service.installed)?.toString()!=info[0])return;
      _root=await Directory(info[1]).create(recursive:true);
      enabled=!await _file('disabled').exists();
      notifyListeners();
      if(enabled)unawaited(check());
      _timer=Timer.periodic(const Duration(hours:1),(_)=>unawaited(check()));
    }catch(_){/* Portable copies and older runners keep manual checks. */}
  }

  Future<void> setEnabled(bool value)async{
    if(!supported||saving)return;
    saving=true;
    _retryAfterBusy=false;
    failed=false;
    _epoch++;
    _client?.close(force:true);
    notifyListeners();
    try{
      final flag=_file('disabled');
      if(!value){
        // Persist the opt-out before clearing this session's queue: another
        // installed session may be closing with its own pending digest.
        await flag.writeAsString('off',flush:true);
        enabled=false;
        pending=null;
        if(await _channel.invokeMethod<bool>('scheduleWindowsUpdate','')!=true)throw StateError('cancel');
      }else if(await flag.exists()){
        await flag.delete();
      }
      enabled=value;
    }catch(_){failed=true;}
    finally{saving=false;notifyListeners();}
    if(enabled&&!failed){
      // A cancelled metadata request may still be finishing. Resume once
      // it releases the single-flight guard rather than losing this check.
      if(busy){_retryAfterBusy=true;}
      else{unawaited(check(force:true));}
    }
  }

  Future<void> check({bool force=false})async{
    if(!supported||!enabled||busy||saving||pending!=null)return;
    final ticket=_epoch;
    busy=true;
    try{
      final stamp=_file('last-check');
      final now=DateTime.now();
      if(!force&&await stamp.exists()){
        final age=now.difference(await stamp.lastModified());
        if(!age.isNegative&&age<_day)return;
      }
      if(ticket!=_epoch)return;
      failed=false;
      notifyListeners();
      final reply=await service.check();
      if(ticket!=_epoch)return;
      result=reply;
      if(reply.status==WindowsUpdateStatus.current){
        await stamp.writeAsString('current');
        await _clean();
        return;
      }
      if(reply.status!=WindowsUpdateStatus.available)return;
      final release=reply.release!;
      final digest=release.digest;
      if(digest==null){failed=true;return;}
      final target=_file('$digest.exe');
      progress=0;
      notifyListeners();
      if(!await matches(target,release)){
        if(ticket!=_epoch)return;
        await _download(release,target,ticket);
      }
      if(ticket!=_epoch)return;
      if(await _channel.invokeMethod<bool>('scheduleWindowsUpdate',digest)!=true)throw StateError('schedule');
      if(ticket==_epoch)pending=release.version.toString();
    }catch(_){if(ticket==_epoch)failed=true;}
    finally{
      busy=false;
      progress=null;
      final retry=_retryAfterBusy;
      _retryAfterBusy=false;
      notifyListeners();
      if(retry&&enabled&&!saving&&!failed)unawaited(check(force:true));
    }
  }

  Future<void> _clean()async{
    await for(final entry in _root!.list(followLinks:false)){
      if(entry is File&&RegExp(r'^[0-9a-f]{64}\.exe$').hasMatch(entry.uri.pathSegments.last)){
        try{await entry.delete();}on FileSystemException{/* Installer still running. */}
      }
    }
  }

  static Future<bool> matches(File file,WindowsStableRelease release)async=>
      release.digest!=null&&await file.exists()&&await file.length()==release.bytes&&
      (await sha256.bind(file.openRead()).first).toString()==release.digest;

  static bool allowedRedirect(Uri uri)=>uri.scheme=='https'&&uri.port==443&&
      uri.userInfo.isEmpty&&!uri.hasFragment&&
      const {'release-assets.githubusercontent.com','objects.githubusercontent.com'}.contains(uri.host);

  Future<void> _download(WindowsStableRelease release,File target,int ticket)async{
    final client=HttpClient()..connectionTimeout=const Duration(seconds:15)..autoUncompress=false;
    _client=client;
    final deadline=Timer(const Duration(minutes:10),()=>client.close(force:true));
    final partial=File('${target.path}.$pid.part');
    try{
      final token=await WindowsReleaseAccess._read();
      var uri=token==null
          ?Uri.parse(release.assetUrl(release.assets.singleWhere((s)=>s.endsWith('-Setup.exe'))))
          :WindowsReleaseAccess.asset(release.installerId);
      for(var hop=0;hop<=3;hop++){
        if(ticket!=_epoch)return;
        final request=await client.getUrl(uri);
        request.followRedirects=false;
        if(hop==0&&token!=null){
          WindowsReleaseAccess.headers(uri,token,assetId:release.installerId)
              .forEach((key,value)=>request.headers.set(key,value));
        }
        request.headers.set(HttpHeaders.userAgentHeader,'OpenReflection-Windows');
        final response=await request.close();
        if(response.isRedirect){
          uri=uri.resolve(response.headers.value(HttpHeaders.locationHeader)??'');
          if(!allowedRedirect(uri))throw const FormatException('redirect');
          await response.listen(null).cancel();
          continue;
        }
        if(response.statusCode!=200||(response.contentLength>=0&&response.contentLength!=release.bytes)){
          throw const FormatException('installer response');
        }
        var received=0;
        final sink=partial.openWrite();
        try{
          await sink.addStream(response.timeout(const Duration(seconds:40)).map((chunk){
            received+=chunk.length;
            if(ticket!=_epoch||received>release.bytes)throw const FormatException('installer size');
            final fraction=received/release.bytes;
            if(fraction-(progress??0)>=.01){progress=fraction;notifyListeners();}
            return chunk;
          }));
        }finally{await sink.close();}
        if(!await matches(partial,release))throw const FormatException('installer hash');
        if(ticket==_epoch)await partial.rename(target.path);
        return;
      }
      throw const FormatException('redirect limit');
    }finally{
      deadline.cancel();
      client.close(force:true);
      _client=null;
      if(await partial.exists())await partial.delete();
    }
  }
  @override void dispose(){
    _epoch++;
    _retryAfterBusy=false;
    _timer?.cancel();
    _client?.close(force:true);
    super.dispose();
  }
}
