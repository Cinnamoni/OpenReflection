// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main(){
  test('Android local style inventory',(){
    final rules={
      'colour':RegExp(r'Color\(0x'),
      'font':RegExp(r'fontSize:\s*\d'),
      'radius':RegExp(r'Radius\.circular\(\d'),
      'icon':RegExp(r'\bsize:\s*\d'),
      'button':RegExp(r'\.styleFrom\('),
    };
    final files=Directory('lib').listSync(recursive:true).whereType<File>()
      .where((f)=>f.path.endsWith('.dart')&&!f.uri.pathSegments.last.startsWith('desktop_'))
      .toList()..sort((a,b)=>a.path.compareTo(b.path));
    expect(files.any((f)=>f.path.endsWith('design.dart')),isTrue);
    for(final file in files){
      final lines=file.readAsLinesSync();
      final report=<String>[];
      for(final rule in rules.entries){
        final hits=[for(int i=0;i<lines.length;i++)if(rule.value.hasMatch(lines[i]))i+1];
        if(hits.isNotEmpty)report.add('${rule.key}(${hits.length}) ${hits.join(",")}');
      }
      if(report.isNotEmpty)print('Android UI ${file.path} ${report.join(" | ")}');
      if(['editor_options.dart','auto_ui.dart'].contains(file.uri.pathSegments.last)){
        expect(lines.join('\n'),isNot(matches(RegExp(r'minimumSize:\s*const Size\(48,\s*48\)'))),
          reason:'Use the shared touch target in ${file.path}');
      }
    }
  });
}
