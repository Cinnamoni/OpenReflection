// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/tap_pairing.dart';

void main() {
  const key = '0123456789abcdefghij_-';
  test('private Windows addresses and URL-safe keys round trip', () {
    for (final ip in ['10.0.0.1', '172.16.0.2', '172.31.255.254', '192.168.255.254']) {
      expect(parseTapPairing(tapPairingQr(ip, key)), (ip, key));
    }
  });
  test('reject unrelated codes and malformed or non-private endpoints', () {
    for (final ip in ['localhost', '127.0.0.1', '8.8.8.8', '172.32.0.1',
      '172.15.0.1', '10.1.1.256', '10.1.01.1', '10.1.1.1:80']) {
      expect(parseTapPairing(tapPairingQr(ip, key)), isNull);
    }
    for (final raw in ['WIFI:T:WPA', 'openreflection:tap:2:10.0.0.1:$key',
      tapPairingQr('10.0.0.1', 'short'), tapPairingQr('10.0.0.1', key.replaceFirst('_', '/'))]) {
      expect(parseTapPairing(raw), isNull);
    }
  });
  test('phone handoff and frame acceptance are distinct', () {
    expect(tapProgress('Tap sent. Check Windows for progress.').phase, TapPhase.handedOff);
    expect(tapProgress('Frame accepted the photo. Check the display.\nStats').phase, TapPhase.accepted);
    expect(tapProgress('Sending photo · 100%').phase, TapPhase.sending);
    expect(tapProgress('Sending photo · 42%').percent, 42);
    expect(tapProgress('Sending photo · 120%').percent, isNull);
  });
  test('recoverable tap errors keep the reader or listener active', () {
    expect(tapProgress('Tap rejected. Check pairing and retry.').phase, TapPhase.waiting);
    expect(tapProgress('Lift the phone and tap Skipper again').phase, TapPhase.reading);
    for (final status in ['Stopped', 'Tap timed out. Try again.', 'Transfer stopped.', 'Could not send tap.']) {
      expect(tapProgress(status).phase, TapPhase.failed);
    }
  });
}
