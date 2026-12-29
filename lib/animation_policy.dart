// SPDX-License-Identifier: GPL-3.0-only

const animationModes = ['Off', 'Minimal', 'Adaptive', 'Full'];

enum AnimationLevel { off, minimal, full }

/// Presentation policy only. Never use this to choose a render size, worker
/// count, Auto candidate or final image. An older native host without the
/// preference retains its previous, local economy behaviour.
class AnimationPolicy {
  String? mode;
  bool deviceConstrained = false;
  bool _framePressure = false;
  int _slow = 0, _healthy = 0;

  AnimationLevel get level => switch (mode) {
    'Off' => AnimationLevel.off,
    'Minimal' => AnimationLevel.minimal,
    'Adaptive' => deviceConstrained || _framePressure
        ? AnimationLevel.minimal : AnimationLevel.full,
    _ => AnimationLevel.full,
  };

  void configure(Object? preference, bool constrained) {
    final next = animationModes.contains(preference) ? preference as String : null;
    if (next != mode) {
      _framePressure = false;
      _slow = _healthy = 0;
    }
    mode = next;
    deviceConstrained = constrained;
  }

  /// Compare with the actual refresh period, not an assumed 60 Hz display.
  /// Require sustained pressure and a longer healthy run before restoring
  /// effects. A single late frame never changes the policy.
  void observeFrame(Duration build, Duration raster, double refreshRate) {
    if (mode != 'Adaptive') return;
    final hz = refreshRate.isFinite && refreshRate > 0 ? refreshRate : 60.0;
    final budget = 1000000 / hz;
    final late = build.inMicroseconds > budget * 1.15 ||
        raster.inMicroseconds > budget * 1.15;
    if (late) {
      _healthy = 0;
      if (++_slow >= 4) {
        _framePressure = true;
        _slow = 4;
      }
    } else {
      _slow = 0;
      if (++_healthy >= 24) {
        _framePressure = false;
        _healthy = 24;
      }
    }
  }
}
