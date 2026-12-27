// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Reuse decoding, not mutable fixture bytes. A caller receives its own list.
final _onePixelPng=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
Uint8List onePixelPng()=>Uint8List.fromList(_onePixelPng);

// The enlarged proof now waits for the actual decoded frame. Flutter's
// engine decoder completes on the IO thread, not during a fake-time pump.
// Resolve the precise provider mounted by the dialog outside FakeAsync;
// leave all existing Apply, request-count and editor-state assertions intact.
Future<void> settleCatalogueProof(WidgetTester tester)async{
  await tester.pump();await tester.pump();
  final art=find.descendant(of:find.byType(Dialog),matching:find.byType(Image)).last;
  final provider=tester.widget<Image>(art).image;
  await tester.runAsync(()=>precacheImage(provider,tester.element(art)));
  await tester.pumpAndSettle();
}
