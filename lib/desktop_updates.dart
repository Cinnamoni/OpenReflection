// SPDX-License-Identifier: GPL-3.0-only
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

/// Only the official stable release naming scheme is accepted. Numeric minor
/// versions are two digits in tags; the Windows binary has a trailing .0.
class WindowsReleaseVersion implements Comparable<WindowsReleaseVersion> {
  final int major, minor;
  const WindowsReleaseVersion(this.major,this.minor);
  static WindowsReleaseVersion? parse(String value,{bool tag=false}){
    final pattern=tag?r'^v([1-9][0-9]{0,6})\.([0-9]{2})$':
      r'^([1-9][0-9]{0,6})\.([0-9]{1,2})(?:\.0)?;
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
  const WindowsStableRelease(this.version,this.assets);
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
    final release=WindowsStableRelease(version,const []);
    if(raw['html_url']!=release.url)throw const FormatException('release URL');
    for(final asset in raw['assets'] as List){
      if(asset is! Map||asset['name'] is! String)throw const FormatException('asset metadata');
      final name=asset['name'] as String;
      if(!allowed.contains(name))continue;
      if(asset['state']!='uploaded'||asset['size'] is! int||(asset['size'] as int)<=0||
          asset['browser_download_url']!=release.assetUrl(name))throw const FormatException('asset URL or state');
      names.add(name);
    }
    return names.isEmpty?null:WindowsStableRelease(version,List.unmodifiable(names.toList()..sort()));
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
  // The production transport is unauthenticated and contains no image,
  // project, device identifier, credentials or custom telemetry.
  static Future<WindowsUpdateResponse> _request() async {
    final client=HttpClient()..connectionTimeout=const Duration(seconds:12);
    try{
      return await (()async{
        final request=await client.getUrl(Uri.parse(endpoint));
        request.followRedirects=false;
        request.headers.set(HttpHeaders.acceptHeader,'application/vnd.github+json');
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
;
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
  const WindowsStableRelease(this.version,this.assets);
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
    final release=WindowsStableRelease(version,const []);
    if(raw['html_url']!=release.url)throw const FormatException('release URL');
    for(final asset in raw['assets'] as List){
      if(asset is! Map||asset['name'] is! String)throw const FormatException('asset metadata');
      final name=asset['name'] as String;
      if(!allowed.contains(name))continue;
      if(asset['state']!='uploaded'||asset['size'] is! int||(asset['size'] as int)<=0||
          asset['browser_download_url']!=release.assetUrl(name))throw const FormatException('asset URL or state');
      names.add(name);
    }
    return names.isEmpty?null:WindowsStableRelease(version,List.unmodifiable(names.toList()..sort()));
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
  // The production transport is unauthenticated and contains no image,
  // project, device identifier, credentials or custom telemetry.
  static Future<WindowsUpdateResponse> _request() async {
    final client=HttpClient()..connectionTimeout=const Duration(seconds:12);
    try{
      return await (()async{
        final request=await client.getUrl(Uri.parse(endpoint));
        request.followRedirects=false;
        request.headers.set(HttpHeaders.acceptHeader,'application/vnd.github+json');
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
