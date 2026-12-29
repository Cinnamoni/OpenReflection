// SPDX-License-Identifier: GPL-3.0-only
import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/animation_policy.dart';

void main() {
  const fast = Duration(milliseconds: 5);
  const slow = Duration(milliseconds: 20);
  test('Explicit animation choices override device pressure', () {
    final policy = AnimationPolicy();
    for (final pressure in [false, true]) {
      for (final (mode, level) in [
        ('Off', AnimationLevel.off),
        ('Minimal', AnimationLevel.minimal),
        ('Full', AnimationLevel.full),
      ]) {
        policy.configure(mode, pressure);
        for (var i = 0; i < 30; i++) {
          policy.observeFrame(slow, slow, 120);
        }
        expect(policy.level, level);
      }
    }
  });
  test('Adaptive responds to sustained pressure and recovers with hysteresis', () {
    final policy = AnimationPolicy()..configure('Adaptive', false);
    for (var i = 0; i < 3; i++) {
      policy.observeFrame(fast, slow, 60);
    }
    expect(policy.level, AnimationLevel.full);
    policy.observeFrame(slow, fast, 60);
    expect(policy.level, AnimationLevel.minimal);
    for (var i = 0; i < 23; i++) {
      policy.observeFrame(fast, fast, 60);
    }
    expect(policy.level, AnimationLevel.minimal);
    policy.observeFrame(fast, fast, 60);
    expect(policy.level, AnimationLevel.full);
    policy.configure('Adaptive', true);
    expect(policy.level, AnimationLevel.minimal);
    policy.configure('Adaptive', false);
    expect(policy.level, AnimationLevel.full);
  });
  test('Adaptive uses display refresh rate and resets on mode changes', () {
    final policy = AnimationPolicy()..configure('Adaptive', false);
    const tenMs = Duration(milliseconds: 10);
    for (var i = 0; i < 4; i++) {
      policy.observeFrame(tenMs, fast, 60);
    }
    expect(policy.level, AnimationLevel.full);
    for (var i = 0; i < 4; i++) {
      policy.observeFrame(tenMs, fast, 120);
    }
    expect(policy.level, AnimationLevel.minimal);
    policy.configure('Full', false);
    policy.configure('Adaptive', false);
    expect(policy.level, AnimationLevel.full);
    policy.configure(null, true);
    expect(policy.mode, isNull);
    expect(policy.level, AnimationLevel.full);
  });
}
