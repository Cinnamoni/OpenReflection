// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <algorithm>
#include <cstdint>

namespace desktop_placement {
using WideInt = std::int64_t;
// Win32 WS_OVERLAPPEDWINDOW contains the native caption, system menu,
// thick resize frame, minimize and maximize controls used by Windows Snap.
// Keep these constants independent of Windows headers for geometry tests.
constexpr std::uint32_t kSnapChrome = 0x00cf0000u;
constexpr std::uint32_t kTransientShowState = 0x21000000u;
inline std::uint32_t WindowedStyle(std::uint32_t original) {
  return (original & ~kTransientShowState) | kSnapChrome;
}
inline std::uint32_t FullScreenStyle(std::uint32_t original) {
  return original & ~(kSnapChrome | kTransientShowState);
}
struct Bounds { WideInt left, top, right, bottom; };
inline bool Valid(Bounds b) {
  return b.right-b.left >= 320 && b.right-b.left <= 20000 &&
         b.bottom-b.top >= 240 && b.bottom-b.top <= 20000;
}
// WINDOWPLACEMENT uses workspace coordinates. Work-area dimensions exclude
// reserved strips but the workspace origin is the monitor origin.
inline Bounds Restore(Bounds b, Bounds oldWork, Bounds work,
                      unsigned from, unsigned to) {
  if (!Valid(b) || !Valid(work)) return {};
  if (from < 48 || from > 960 || to < 48 || to > 960) from = to = 96;
  const auto scale = [from,to](WideInt v) {
    return (v*to + (v < 0 ? -1 : 1)*(WideInt(from)/2))/from;
  };
  const auto w = std::clamp<WideInt>(scale(b.right-b.left),320,work.right-work.left);
  const auto h = std::clamp<WideInt>(scale(b.bottom-b.top),240,work.bottom-work.top);
  const auto x = std::clamp(work.left+scale(b.left-oldWork.left),work.left,work.right-w);
  const auto y = std::clamp(work.top+scale(b.top-oldWork.top),work.top,work.bottom-h);
  return {x,y,x+w,y+h};
}
}
