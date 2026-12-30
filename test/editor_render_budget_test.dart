import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/editor_render_budget.dart';

void main() {
  for (final hz in [60.0, 90.0, 120.0]) {
    test('Android pressure and recovery at $hz Hz', () {
      final budget = EditorRenderBudget();
      final period = (1000000 / hz).round();
      int width() => budget.interactive(economy: false, performance: true);
      void frame(int micros) => budget.observeFrame(
          Duration.zero, Duration(microseconds: micros), refreshRate: hz);
      for (var i = 0; i < 8; i++) { frame(period); }
      expect(width(), 300);
      frame(period + 1);
      frame(period + 1);
      expect(width(), 300);
      frame(period + 1);
      expect(width(), 120);
      expect(budget.settled(economy: false, performance: true), 300);
      for (var i = 0; i < 3; i++) { frame(0); }
      expect(width(), 120);
      frame(0);
      expect(width(), 300);
      expect(budget.interactive(economy: true, performance: true), 120);
    });
  }

  test('invalid rates fall back and switching refresh clears old pressure', () {
    for (final hz in [0.0, -1.0, double.nan, double.infinity, 241.0]) {
      expect(EditorRenderBudget.validatedRate(hz), 60);
    }
    final budget = EditorRenderBudget();
    for (var i = 0; i < 4; i++) {
      budget.observeFrame(const Duration(milliseconds: 10), Duration.zero, refreshRate: 120);
    }
    expect(budget.interactive(economy: false, performance: false), 120);
    budget.observeFrame(const Duration(milliseconds: 10), Duration.zero, refreshRate: 60);
    expect(budget.interactive(economy: false, performance: false), 300);
  });

  test('draft budget uses hysteresis and respects economy', () {
    final budget = EditorRenderBudget();
    expect(budget.interactive(economy: false, performance: true), 300);
    for (var i = 0; i < 10; i++) {
      budget.observeDraft(300, 7);
    }
    expect(budget.interactive(economy: false, performance: true), 600);
    expect(budget.interactive(economy: false, performance: false), 300);
    expect(budget.interactive(economy: true, performance: true), 120);
    expect(budget.settled(economy: true, performance: true), 300);
    budget.observeDraft(300, 350);
    expect(budget.interactive(economy: false, performance: true), 120);
    for (var i = 0; i < 8; i++) {
      budget.observeDraft(120, 10);
    }
    expect(budget.interactive(economy: false, performance: true), 300);
  });

  test('slow UI frames lower draft work and recover', () {
    final budget = EditorRenderBudget();
    for (var i = 0; i < 3; i++) {
      budget.observeFrame(const Duration(milliseconds: 25), Duration.zero);
    }
    expect(budget.interactive(economy: false, performance: true), 120);
    expect(budget.settled(economy: false, performance: true), 300);
    for (var i = 0; i < 6; i++) {
      budget.observeFrame(Duration.zero, Duration.zero);
    }
    expect(budget.interactive(economy: false, performance: true), 300);
  });
}
