import 'package:flutter_test/flutter_test.dart';

// A long single pump simulates a stall. Deliver frames for elapsed-time tests.
Future<void> pumpMotion(WidgetTester tester, int milliseconds) async {
  while (milliseconds > 0) {
    final step = milliseconds > 40 ? 40 : milliseconds;
    await tester.pump(Duration(milliseconds: step));
    milliseconds -= step;
  }
}
