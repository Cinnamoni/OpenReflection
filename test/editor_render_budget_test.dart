import 'package:flutter_test/flutter_test.dart';
import 'package:openreflection_flutter/editor_render_budget.dart';

void main() {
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
