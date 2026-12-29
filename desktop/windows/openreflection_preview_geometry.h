// SPDX-License-Identifier: GPL-3.0-only
#ifndef OPENREFLECTION_PREVIEW_GEOMETRY_H_
#define OPENREFLECTION_PREVIEW_GEOMETRY_H_

#include <algorithm>

namespace openreflection_preview {
constexpr double kWidth = 1200.0;
constexpr double kHeight = 1600.0;

// Normalized image centre and physical-pixel magnification. Zero means Fit.
struct View {
  double zoom = 0.0;
  double x = 0.5;
  double y = 0.5;
};

struct WindowBounds {
  long x, y, width, height;
};
inline WindowBounds WorkAreaPlacement(long left,long top,long right,long bottom) {
  const long w=right-left,h=bottom-top;
  if(w<=0||h<=0)return {left,top,0,0};
  const long width=(std::max)(1L,w*4/5),height=(std::max)(1L,h*4/5);
  return {left+(w-width)/2,top+(h-height)/2,width,height};
}

struct ImageRect {
  double x, y, width, height;
};

inline double Scale(const View& view, double width, double height) {
  return view.zoom > 0.0 ? view.zoom :
      (std::min)(width / kWidth, height / kHeight);
}
inline double Bound(double center, double available, double extent) {
  if (extent <= available || extent <= 0.0) return 0.5;
  const double margin = available / (2.0 * extent);
  return (std::clamp)(center, margin, 1.0 - margin);
}
inline View Bounded(View view, double width, double height) {
  const double scale = Scale(view, width, height);
  view.x = Bound(view.x, width, kWidth * scale);
  view.y = Bound(view.y, height, kHeight * scale);
  return view;
}
inline ImageRect Rectangle(View view, double width, double height) {
  const double scale = Scale(view, width, height);
  view = Bounded(view, width, height);
  const double w = kWidth * scale, h = kHeight * scale;
  return {width / 2.0 - view.x * w, height / 2.0 - view.y * h, w, h};
}
inline View ZoomAt(View view, double width, double height, double next,
                   double x, double y) {
  const auto old = Rectangle(view, width, height);
  if (old.width <= 0.0 || old.height <= 0.0) return view;
  const double px = (x - old.x) / old.width;
  const double py = (y - old.y) / old.height;
  view.zoom = (std::clamp)(next, 0.1, 4.0);
  view.x = px - (x - width / 2.0) / (kWidth * view.zoom);
  view.y = py - (y - height / 2.0) / (kHeight * view.zoom);
  return Bounded(view, width, height);
}
inline View Pan(View view, double width, double height, double dx, double dy) {
  view = Bounded(view, width, height);
  const double scale = Scale(view, width, height);
  if (scale <= 0.0) return view;
  view.x -= dx / (kWidth * scale);
  view.y -= dy / (kHeight * scale);
  return Bounded(view, width, height);
}
}  // namespace openreflection_preview
#endif
