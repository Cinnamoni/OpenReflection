// SPDX-License-Identifier: GPL-3.0-only

String tapPairingQr(String ip, String key) => 'openreflection:tap:1:$ip:$key';

(String, String)? parseTapPairing(String value) {
  if (value.length > 60) return null;
  final fields = value.split(':');
  if (fields.length != 5 || fields[0] != 'openreflection' ||
      fields[1] != 'tap' || fields[2] != '1') return null;
  final ip = fields[3], key = fields[4];
  if (key.length != 22 || key.contains(RegExp('[^A-Za-z0-9_-]'))) return null;
  final parts = ip.split('.');
  if (parts.length != 4) return null;
  for (final part in parts) {
    final n = int.tryParse(part);
    if (n == null || n < 0 || n > 255 || n.toString() != part) return null;
  }
  final second = int.parse(parts[1]);
  if (parts.first == '10' ||
      (parts.first == '172' && second >= 16 && second <= 31) ||
      (parts.first == '192' && second == 168)) return (ip, key);
  return null;
}
