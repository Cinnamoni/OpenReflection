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

// Keep the native bridge vocabulary in one place. The Bluetooth sender
// confirms frame acceptance. A tap alone only confirms handoff.
enum TapPhase { setup, waiting, reading, connecting, sending, handedOff, accepted, failed }

({TapPhase phase, int? percent}) tapProgress(String status) {
  final match = RegExp(r'^Sending photo · ([0-9]{1,3})%$').firstMatch(status);
  if (match != null) {
    final value = int.parse(match[1]!);
    if (value <= 100) return (phase: TapPhase.sending, percent: value);
  }
  final phase = switch (status) {
    'Tap Skipper now' || 'Lift the phone and tap Skipper again' => TapPhase.reading,
    'Stopped' => TapPhase.failed,
    _ when status.startsWith('Tap sent.') => TapPhase.handedOff,
    _ when status.startsWith('Frame accepted the photo.') => TapPhase.accepted,
    _ when status.startsWith('Waiting for phone tap') || status.startsWith('Tap rejected.') => TapPhase.waiting,
    _ when status.startsWith('Could not send tap.') || status.startsWith('Transfer stopped.') ||
        status.startsWith('Tap timed out.') => TapPhase.failed,
    _ => TapPhase.connecting,
  };
  return (phase: phase, percent: null);
}

// Android sends stable phase identifiers. Display copy can change independently.
({TapPhase phase,int? percent}) androidTapProgress(Map state){
  final value=state['percent'];
  final phase=switch(state['phase']){
    'tap'||'prompt'||'prepare'||'retry'=>TapPhase.reading,
    'upload'||'commit'=>TapPhase.sending,
    'accepted'||'saved'||'recent'||'sent_failed'||'save_failed'=>TapPhase.accepted,
    'selected'||'copy_unknown'=>TapPhase.handedOff,
    _=>state['busy']==true?TapPhase.connecting:TapPhase.failed,
  };
  return (phase:phase,percent:phase==TapPhase.sending&&value is int&&value>=0&&value<=100?value:null);
}
