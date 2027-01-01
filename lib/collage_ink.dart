// SPDX-License-Identifier: GPL-3.0-only
import 'dart:typed_data';

// Same illustrative six reference swatches as the frame simulator.
// This preview never changes the source sent to the full editor.
const collagePigments = [
  0x303030,
  0xe0e0e0,
  0xe0c040,
  0xb04040,
  0x405880,
  0x407048
];
Uint8List collageInk((Uint8List, int) input) {
  final (pixels, width) = input;
  if (width < 1 || pixels.length % (width * 4) != 0)
    throw const FormatException();
  final stride = (width + 2) * 3;
  var row = Float32List(stride), next = Float32List(stride);
  for (int y = 0; y < pixels.length ~/ (width * 4); y++) {
    final dir = y.isEven ? 1 : -1;
    for (int x = dir == 1 ? 0 : width - 1; x >= 0 && x < width; x += dir) {
      final i = (y * width + x) * 4, j = (x + 1) * 3;
      final r = pixels[i] + row[j],
          g = pixels[i + 1] + row[j + 1],
          b = pixels[i + 2] + row[j + 2];
      var distance = double.infinity, best = 0;
      for (final colour in collagePigments) {
        final dr = r - (colour >> 16),
            dg = g - ((colour >> 8) & 255),
            db = b - (colour & 255);
        final d = dr * dr * 2 + dg * dg * 3 + db * db;
        if (d < distance) {
          distance = d;
          best = colour;
        }
      }
      for (int k = 0; k < 3; k++) {
        final v = (best >> (16 - 8 * k)) & 255;
        final error = ((pixels[i + k] + row[j + k]).clamp(0, 255) - v) / 16;
        pixels[i + k] = v;
        row[j + k + 3 * dir] += error * 7;
        next[j + k - 3 * dir] += error * 3;
        next[j + k] += error * 5;
        next[j + k + 3 * dir] += error;
      }
    }
    final old = row;
    row = next;
    next = old..fillRange(0, stride, 0);
  }
  return pixels;
}
