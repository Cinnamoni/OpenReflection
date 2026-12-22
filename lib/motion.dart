part of 'main.dart';

// Timings are shared by the editor and transfer UI, never by native work.
abstract final class _Motion {
  static const instant = 80, fast = 140, normal = 180, emphasis = 240;
}

bool _motionEnabled(BuildContext context) =>
    !MediaQuery.disableAnimationsOf(context) &&
    !MediaQuery.of(context).accessibleNavigation &&
    TickerMode.of(context);

Duration _motion(BuildContext context, int ms) =>
    _motionEnabled(context) ? Duration(milliseconds: ms) : Duration.zero;

AnimationStyle _sheetMotion(BuildContext context) => AnimationStyle(
      duration: _motion(context, _Motion.normal),
      reverseDuration: _motion(context, _Motion.fast),
    );
