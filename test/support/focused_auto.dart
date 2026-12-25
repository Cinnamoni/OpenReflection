import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Auto owns the editor until the final winning preview is ready.
void expectAutoFocused(WidgetTester tester){
  expect(find.byTooltip('Cancel Auto').hitTestable(),findsOneWidget);
  expect(find.byKey(const ValueKey('drawerHandle')),findsNothing);
  for(final label in ['Home','Tools']){
    final button=find.byWidgetPredicate((w)=>w is IconButton&&w.tooltip==label);
    expect(tester.widget<IconButton>(button).onPressed,isNull);
  }
  expect(find.text('Auto suggestions'),findsNothing);
}

/// The ranked results are presented automatically, not by another tap.
/// Existing post-Auto editor tests dismiss them before visiting other tools.
Future<void> closeAutoSuggestions(WidgetTester tester)async{
  await tester.pumpAndSettle();
  expect(find.text('Auto suggestions'),findsOneWidget);
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(find.text('Auto suggestions'),findsNothing);
}
