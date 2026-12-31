// SPDX-License-Identifier: GPL-3.0-only
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';

// Resolve the font shipped with the same SDK as flutter_tester. No download
// or change to production font selection.
Future<void> loadAndroidTypography() async {
  final artifacts=File(Platform.resolvedExecutable).parent.parent.parent;
  final loader=FontLoader('Roboto');
  for(final weight in ['Regular','Medium','Bold']){
    final file=File('${artifacts.path}/material_fonts/Roboto-$weight.ttf');
    loader.addFont(file.readAsBytes().then((bytes)=>ByteData.sublistView(bytes)));
  }
  await loader.load();
}
