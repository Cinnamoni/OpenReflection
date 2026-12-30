/// Adaptive draft resolution. Costs are normalized to a 300px-wide frame.
class EditorRenderBudget {
  double cost = 60;
  int _width = 300;
  int _fastSamples = 0;
  int _slowFrames = 0;
  bool _pressured = false;
  int? _period;

  static double validatedRate(double hz) =>
      hz.isFinite && hz >= 24 && hz <= 240 ? hz : 60.0;

  void observeDraft(int width, int elapsedMs) {
    final estimate = elapsedMs * 90000 / (width * width);
    cost = .65 * cost + .35 * estimate.clamp(5, 400).toDouble();
    // Separate entry and exit thresholds avoid oscillation.
    if (cost > 95) {
      _width = 120;
      _fastSamples = 0;
    } else if (cost < 18) {
      if (++_fastSamples >= 3) _width = 600;
    } else {
      _fastSamples = 0;
      if (cost > 30 && _width == 600 || cost < 70 && _width == 120) {
        _width = 300;
      }
    }
  }

  // Omitted refresh rate retains the desktop threshold and recovery policy.
  void observeFrame(Duration build, Duration raster, {double? refreshRate}) {
    final period = refreshRate == null
        ? 16667
        : (1000000 / validatedRate(refreshRate)).round();
    if (_period != period) {
      resetFramePressure();
      _period = period;
    }
    if (build.inMicroseconds > period || raster.inMicroseconds > period) {
      _slowFrames = (_slowFrames + 2).clamp(0, 8).toInt();
    } else {
      _slowFrames = (_slowFrames - 1).clamp(0, 8).toInt();
    }
    _pressured = _slowFrames >= 6 ||
        (refreshRate != null && _pressured && _slowFrames > 2);
  }

  int interactive({required bool economy, required bool performance}) {
    if (economy || _pressured) return 120;
    if (_width == 600 && !performance) return 300;
    return _width;
  }

  int settled({required bool economy, required bool performance}) =>
      economy || _pressured || !performance && cost > 95 ? 300 : 600;

  void resetFramePressure() {
    _slowFrames = 0;
    _pressured = false;
    _period = null;
  }
}
