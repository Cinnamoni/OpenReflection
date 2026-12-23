// SPDX-License-Identifier: GPL-3.0-only
import 'dart:convert';
import 'dart:typed_data';

// Reuse decoding, not mutable fixture bytes. A caller receives its own list.
final _onePixelPng=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
Uint8List onePixelPng()=>Uint8List.fromList(_onePixelPng);
