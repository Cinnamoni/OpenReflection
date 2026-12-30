# Windows retained preview presentation (WR-144)

The Windows package uses the stock Flutter 3.24.5 Windows runner and engine
`a18df97ca57a249df5d8d68cd0820600223ce262`. The
[pinned engine's Windows renderer selection](https://github.com/flutter-team-archive/engine/blob/a18df97ca57a249df5d8d68cd0820600223ce262/shell/platform/windows/flutter_windows_engine.cc)
and [EGL initialization](https://github.com/flutter-team-archive/engine/blob/a18df97ca57a249df5d8d68cd0820600223ce262/shell/platform/windows/egl/manager.cc)
show its normal ANGLE/OpenGL ES route over D3D11, with lower-feature and
software fallback routes. OpenReflection's Windows build does not force a
software backend or introduce a custom GPU renderer. Actual selection depends
on the installed Windows graphics driver and engine initialization.

The shared Java backend still renders and encodes PNG on the CPU. Flutter
decodes once, and the Windows approved-proof widget retains the existing
`ui.Image` handles with gapless playback, bounded crossfade ownership and
an existing composited repaint boundary. Pan and wheel magnification use
presentation transforms rather than modifying the recipe or invoking the
renderer. Nearest-neighbour filtering is used for zoomed pixel inspection.

## Equivalent workload and observed baseline

Run `flutter test test/windows_retained_proof_test.dart` on the pinned
toolchain. A deterministic 1200 × 1600 PNG is decoded through the actual
editor UI, then a zoomed, stationary-layout proof receives 40 alternating
wheel increments for each simulated device scale (100%, 125%, 200%). The
same decoded image, same original PNG buffer, same existing composited
layer and exact unaltered recipe are checked each frame. A debug paint
callback counts actual decoded-image paint invocations. Returning from
zoom to Fit changes filter quality; its nonzero paint count is a positive
control that the counter is active.

| Simulated scale | Transform frames with visible geometry changes | Decoded-image paint calls | Extra render/draft/snapshot requests | Fit positive control |
|---|---:|---:|---:|---:|
| 100% | 40 | 0 | 0/0/0 | 1 |
| 125% | 40 | 0 | 0/0/0 | 1 |
| 200% | 40 | 0 | 0/0/0 | 1 |

The baseline already retains the paint layer, so an additional repaint
boundary or native texture subsystem would add complexity without fixing
a demonstrated gap. No production rendering changes are made. The existing
150-frame resize and approved-preview crossfade regressions remain in place.
These are headless Flutter display-list/ownership checks, not GPU timings,
texture upload counters, hardware memory measurements or observed Windows FPS.

## Physical Windows acceptance

On Windows x64 using the installed package, record the actual graphics
adapter/driver and renderer initialization, verify a functional image on
hardware and supported fallback configurations, then profile frame build
and raster timing, GPU/CPU usage and memory for a fixed full-resolution
proof. Repeat pan/zoom, rapid approved-preview replacements, minimized
and restored windows, 100/125/200% DPI, and a long resize on multiple
monitors. Check edge sharpness, unchanged original/approved bytes, bounded
memory and no extra native renderer calls. Verify final export/proof parity.
The Java CPU renderer, PNG transfer and Dart decode are distinct stages;
the retained compositor does not claim a zero-copy transport or GPU
acceleration of dithering.
