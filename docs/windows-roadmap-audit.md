# Windows roadmap: final source audit

Audited main: [`037aa5d69d87e5485be18bd0f19fdf4f7ebadd73`](https://github.com/Cinnamoni/OpenReflection/commit/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73). Independent main CI: [run 52656421004](https://github.com/Cinnamoni/OpenReflection/actions/runs/52656421004). This is a source-and-automated-check audit; it is not physical Windows hardware verification. The app remains Android-first.

## Coverage

Counts are recalculated from the 166 numbered rows, with exactly one category per row. Every row has a checked source anchor and regression/verification evidence group below.

| Phase | Implemented/existing | Partial | Planned | Total | Source completion |
|---:|---:|---:|---:|---:|---:|
| 1 | 14 | 0 | 0 | 14 | 100.0% |
| 2 | 10 | 0 | 0 | 10 | 100.0% |
| 3 | 36 | 0 | 0 | 36 | 100.0% |
| 4 | 18 | 0 | 0 | 18 | 100.0% |
| 5 | 16 | 0 | 0 | 16 | 100.0% |
| 6 | 22 | 0 | 0 | 22 | 100.0% |
| 7 | 14 | 0 | 0 | 14 | 100.0% |
| 8 | 36 | 0 | 0 | 36 | 100.0% |
| **Overall** | **166** | **0** | **0** | **166** | **100.0%** |

No physical Windows acceptance is asserted by this count. Any partially implemented or planned row is shown explicitly below, never counted as complete.

## Item-by-item index

The following index accounts for all 166 unique roadmap items. The source links and specific regression groups follow the index.

| Item | Phase | Improvement | Source classification | Evidence |
|---|---:|---|---|---|
| WR-001 | 1 | Dedicated responsive desktop layout | implemented/existing | [E01](#e01) |
| WR-002 | 1 | Persistent left navigation sidebar | implemented/existing | [E01](#e01) |
| WR-003 | 1 | Right-hand adjustment inspector | implemented/existing | [E01](#e01) |
| WR-004 | 1 | Larger central image workspace | implemented/existing | [E01](#e01) |
| WR-005 | 1 | Resizable panels with draggable dividers | implemented/existing | [E01](#e01) |
| WR-006 | 1 | Collapsible adjustment categories | implemented/existing | [E01](#e01) |
| WR-007 | 1 | Bottom filmstrip for recent images | implemented/existing | [E01](#e01) |
| WR-008 | 1 | Full-screen distraction-free editing | implemented/existing | [E02](#e02) |
| WR-009 | 1 | Remember window size and position | implemented/existing | [E03](#e03) |
| WR-010 | 1 | Remember panel sizes and visibility | implemented/existing | [E01](#e01) |
| WR-011 | 2 | Windows-specific Fluent Light theme | implemented/existing | [E04](#e04) |
| WR-012 | 2 | Windows-specific Fluent Dark theme | implemented/existing | [E04](#e04) |
| WR-013 | 2 | Follow Windows system theme automatically | implemented/existing | [E04](#e04) |
| WR-014 | 2 | Optional Mica or Acrylic window effects | implemented/existing | [E05](#e05) |
| WR-015 | 2 | Segoe UI Variable typography | implemented/existing | [E05](#e05) |
| WR-016 | 2 | Fluent-style desktop icons | implemented/existing | [E06](#e06) |
| WR-017 | 2 | Native title bar and window controls | implemented/existing | [E02](#e02) |
| WR-018 | 2 | Windows system accent colour support | implemented/existing | [E05](#e05) |
| WR-019 | 2 | Distinct professional accent for Pro Editor | implemented/existing | [E06](#e06) |
| WR-020 | 2 | Compact and comfortable interface density settings | implemented/existing | [E04](#e04) |
| WR-021 | 3 | Mouse-wheel image zoom | implemented/existing | [E07](#e07) |
| WR-022 | 3 | Space + drag to pan the image | implemented/existing | [E07](#e07) |
| WR-023 | 3 | Middle-mouse-button panning | implemented/existing | [E07](#e07) |
| WR-024 | 3 | Right-click context menus throughout the app | implemented/existing | [E08](#e08) |
| WR-025 | 3 | Hover states for interactive elements | implemented/existing | [E08](#e08) |
| WR-026 | 3 | Tooltips with keyboard shortcuts | implemented/existing | [E08](#e08) |
| WR-027 | 3 | Double-click sliders to reset values | implemented/existing | [E09](#e09) |
| WR-028 | 3 | Scroll wheel adjustment of sliders | implemented/existing | [E09](#e09) |
| WR-029 | 3 | Shift modifier for fine adjustments | implemented/existing | [E09](#e09) |
| WR-030 | 3 | Editable numerical values beside sliders | implemented/existing | [E09](#e09) |
| WR-031 | 3 | Marquee selection in Library | implemented/existing | [E10](#e10) |
| WR-032 | 3 | Ctrl/Shift multiple-item selection | implemented/existing | [E10](#e10) |
| WR-033 | 3 | Full keyboard navigation | implemented/existing | [E08](#e08) |
| WR-034 | 3 | Customisable keyboard shortcuts | implemented/existing | [E08](#e08) |
| WR-035 | 4 | Side-by-side original and rendered preview | implemented/existing | [E11](#e11) |
| WR-036 | 4 | Synchronised zoom and pan | implemented/existing | [E11](#e11) |
| WR-037 | 4 | Horizontal and vertical comparison modes | implemented/existing | [E11](#e11) |
| WR-038 | 4 | Detachable preview window | implemented/existing | [E12](#e12) |
| WR-039 | 4 | Second-monitor support | implemented/existing | [E12](#e12) |
| WR-040 | 4 | RGB and luminance histogram | implemented/existing | [E13](#e13) |
| WR-041 | 4 | Six-pigment coverage histogram | implemented/existing | [E13](#e13) |
| WR-042 | 4 | Highlight and shadow clipping indicators | implemented/existing | [E13](#e13) |
| WR-043 | 4 | Colour sampling with RGB and Lab readouts | implemented/existing | [E13](#e13) |
| WR-044 | 4 | Navigator thumbnail for zoomed images | implemented/existing | [E11](#e11) |
| WR-045 | 4 | Pixel-perfect 100% preview | implemented/existing | [E11](#e11) |
| WR-046 | 4 | Zoom presets from 10% to 400% | implemented/existing | [E11](#e11) |
| WR-047 | 4 | Crop handles optimised for mouse input | implemented/existing | [E14](#e14) |
| WR-048 | 4 | Rule-of-thirds and composition overlays | implemented/existing | [E14](#e14) |
| WR-049 | 4 | Adjustment history panel | implemented/existing | [E15](#e15) |
| WR-050 | 4 | Multiple editing tabs | implemented/existing | [E15](#e15) |
| WR-051 | 4 | Copy and paste adjustments between images | implemented/existing | [E15](#e15) |
| WR-052 | 4 | Reset individual adjustment categories | implemented/existing | [E16](#e16) |
| WR-053 | 7 | Dedicated pigment distribution inspector | implemented/existing | [E17](#e17) |
| WR-054 | 7 | Individual pigment visibility toggles | implemented/existing | [E17](#e17) |
| WR-055 | 7 | Dithering pattern magnifier | implemented/existing | [E18](#e18) |
| WR-056 | 7 | Gamut warning overlay | implemented/existing | [E18](#e18) |
| WR-057 | 7 | Deep-shadow diagnostic overlay | implemented/existing | [E18](#e18) |
| WR-058 | 7 | Compare multiple colour tables simultaneously | implemented/existing | [E19](#e19) |
| WR-059 | 7 | Compare multiple dithering methods simultaneously | implemented/existing | [E19](#e19) |
| WR-060 | 7 | Interactive colour-table visualisation | implemented/existing | [E20](#e20) |
| WR-061 | 7 | Paper simulation controls beside the preview | implemented/existing | [E21](#e21) |
| WR-062 | 7 | Physical-size preview using monitor calibration | implemented/existing | [E22](#e22) |
| WR-063 | 7 | Viewing-distance simulation panel | implemented/existing | [E21](#e21) |
| WR-064 | 7 | Dedicated colour calibration workspace | implemented/existing | [E23](#e23) |
| WR-065 | 7 | LUT comparison and analysis interface | implemented/existing | [E20](#e20) |
| WR-066 | 7 | Render quality and performance statistics | implemented/existing | [E24](#e24) |
| WR-067 | 6 | Display all Auto suggestions simultaneously | implemented/existing | [E25](#e25) |
| WR-068 | 6 | Responsive comparison grid | implemented/existing | [E25](#e25) |
| WR-069 | 6 | Expand any candidate into full-screen comparison | implemented/existing | [E25](#e25) |
| WR-070 | 6 | Sort by quality, saturation, detail or smoothness | implemented/existing | [E25](#e25) |
| WR-071 | 6 | Show detailed quality-score breakdown | implemented/existing | [E25](#e25) |
| WR-072 | 6 | Compare selected candidates side by side | implemented/existing | [E25](#e25) |
| WR-073 | 6 | Pin preferred candidates | implemented/existing | [E25](#e25) |
| WR-074 | 6 | Generate additional variations | implemented/existing | [E25](#e25) |
| WR-075 | 6 | Display render progress for each candidate | implemented/existing | [E25](#e25) |
| WR-076 | 6 | Apply suggestions without leaving the workspace | implemented/existing | [E25](#e25) |
| WR-077 | 5 | Explorer-style Library navigation | implemented/existing | [E26](#e26) |
| WR-078 | 5 | Adjustable thumbnail sizes | implemented/existing | [E26](#e26) |
| WR-079 | 5 | Grid, list and detailed views | implemented/existing | [E26](#e26) |
| WR-080 | 5 | Search projects by name | implemented/existing | [E27](#e27) |
| WR-081 | 5 | Filter by profile, colour table and dithering | implemented/existing | [E27](#e27) |
| WR-082 | 5 | Sort by date, name or last edited | implemented/existing | [E27](#e27) |
| WR-083 | 5 | Custom folders and collections | implemented/existing | [E27](#e27) |
| WR-084 | 5 | Smart collections | implemented/existing | [E28](#e28) |
| WR-085 | 5 | Star ratings and colour labels | implemented/existing | [E28](#e28) |
| WR-086 | 5 | Multi-select batch operations | implemented/existing | [E27](#e27) |
| WR-087 | 5 | Drag images between collections | implemented/existing | [E26](#e26) |
| WR-088 | 5 | Image metadata inspector | implemented/existing | [E26](#e26) |
| WR-089 | 5 | Full-screen gallery slideshow | implemented/existing | [E29](#e29) |
| WR-090 | 5 | Desktop Cover Flow gallery | implemented/existing | [E29](#e29) |
| WR-091 | 5 | Recently deleted folder | implemented/existing | [E27](#e27) |
| WR-092 | 5 | Virtualised thumbnail grid for large libraries | implemented/existing | [E27](#e27) |
| WR-093 | 3 | Drag images directly from File Explorer | implemented/existing | [E30](#e30) |
| WR-094 | 3 | Drag multiple images into Batch or Collage | implemented/existing | [E30](#e30) |
| WR-095 | 3 | Paste images from the clipboard | implemented/existing | [E30](#e30) |
| WR-096 | 3 | Copy rendered images to the clipboard | implemented/existing | [E30](#e30) |
| WR-097 | 3 | Open With OpenReflection integration | implemented/existing | [E31](#e31) |
| WR-098 | 3 | Associate .orlook and .orlut files with the app | implemented/existing | [E31](#e31) |
| WR-099 | 3 | Remember the last import directory | implemented/existing | [E30](#e30) |
| WR-100 | 3 | Remember the last export directory | implemented/existing | [E30](#e30) |
| WR-101 | 3 | Reveal exported files in Explorer | implemented/existing | [E30](#e30) |
| WR-102 | 3 | Recent files in the Windows taskbar Jump List | implemented/existing | [E31](#e31) |
| WR-103 | 3 | Import entire image folders | implemented/existing | [E30](#e30) |
| WR-104 | 3 | Export directly to a chosen default directory | implemented/existing | [E30](#e30) |
| WR-105 | 3 | Configurable export filename templates | implemented/existing | [E30](#e30) |
| WR-106 | 3 | Drag exported images into other applications | implemented/existing | [E31](#e31) |
| WR-107 | 3 | Traditional desktop menu bar | implemented/existing | [E08](#e08) |
| WR-108 | 3 | File, Edit, View, Image, Tools and Help menus | implemented/existing | [E08](#e08) |
| WR-109 | 3 | Searchable command palette | implemented/existing | [E08](#e08) |
| WR-110 | 3 | Searchable profiles and colour tables | implemented/existing | [E32](#e32) |
| WR-111 | 3 | Customisable toolbar | implemented/existing | [E08](#e08) |
| WR-112 | 3 | Quick-access favourite tools | implemented/existing | [E08](#e08) |
| WR-113 | 3 | Recently used commands | implemented/existing | [E08](#e08) |
| WR-114 | 3 | Context-sensitive menus | implemented/existing | [E08](#e08) |
| WR-115 | 6 | Dedicated batch processing workspace | implemented/existing | [E33](#e33) |
| WR-116 | 6 | Persistent processing queue | implemented/existing | [E33](#e33) |
| WR-117 | 6 | Per-image progress indicators | implemented/existing | [E33](#e33) |
| WR-118 | 6 | Pause, resume and cancel processing | implemented/existing | [E33](#e33) |
| WR-119 | 6 | Apply different profiles to individual images | implemented/existing | [E33](#e33) |
| WR-120 | 6 | Batch rename | implemented/existing | [E33](#e33) |
| WR-121 | 6 | Export presets | implemented/existing | [E33](#e33) |
| WR-122 | 6 | Export history | implemented/existing | [E34](#e34) |
| WR-123 | 6 | Estimated processing time | implemented/existing | [E33](#e33) |
| WR-124 | 6 | Windows notification when processing finishes | implemented/existing | [E33](#e33) |
| WR-125 | 6 | Taskbar progress indicator | implemented/existing | [E33](#e33) |
| WR-126 | 6 | Export error reporting and retry controls | implemented/existing | [E33](#e33) |
| WR-127 | 8 | Smooth Home-to-Editor transitions without flickering | implemented/existing | [E35](#e35) |
| WR-128 | 8 | Animated sidebar expansion | implemented/existing | [E36](#e36) |
| WR-129 | 8 | Smooth adjustment-panel transitions | implemented/existing | [E36](#e36) |
| WR-130 | 8 | Crossfade between rendered previews | implemented/existing | [E37](#e37) |
| WR-131 | 8 | Animated Library thumbnail resizing | implemented/existing | [E38](#e38) |
| WR-132 | 8 | Smooth inertial image zooming | implemented/existing | [E07](#e07) |
| WR-133 | 8 | Desktop-optimised Cover Flow animations | implemented/existing | [E29](#e29) |
| WR-134 | 8 | Skeleton loading placeholders | implemented/existing | [E39](#e39) |
| WR-135 | 8 | Subtle hover animations | implemented/existing | [E36](#e36) |
| WR-136 | 8 | Follow Windows reduced-motion preference | implemented/existing | [E40](#e40) |
| WR-137 | 8 | Avoid animations during continuous image adjustments | implemented/existing | [E36](#e36) |
| WR-138 | 8 | Non-blocking progress overlays | implemented/existing | [E41](#e41) |
| WR-139 | 1 | Proper high-DPI support | implemented/existing | [E03](#e03) |
| WR-140 | 1 | Per-monitor DPI scaling | implemented/existing | [E03](#e03) |
| WR-141 | 1 | Responsive 1080p, 1440p and 4K layouts | implemented/existing | [E03](#e03) |
| WR-142 | 1 | Ultrawide monitor layouts | implemented/existing | [E03](#e03) |
| WR-143 | 8 | Efficient rendering during window resizing | implemented/existing | [E42](#e42) |
| WR-144 | 8 | GPU-accelerated preview presentation | implemented/existing | [E43](#e43) |
| WR-145 | 8 | Background thumbnail generation | implemented/existing | [E44](#e44) |
| WR-146 | 8 | Debounced live slider rendering | implemented/existing | [E45](#e45) |
| WR-147 | 8 | Progressive preview resolution | implemented/existing | [E45](#e45) |
| WR-148 | 8 | Adaptive preview quality during interaction | implemented/existing | [E45](#e45) |
| WR-149 | 8 | Configurable memory budget | implemented/existing | [E46](#e46) |
| WR-150 | 8 | Desktop CPU utilisation settings | implemented/existing | [E47](#e47) |
| WR-151 | 8 | Avoid unnecessary Java-to-Flutter image copies | implemented/existing | [E48](#e48) |
| WR-152 | 8 | Benchmark native shared-memory preview transport | implemented/existing | [E49](#e49) |
| WR-153 | 8 | Dedicated desktop Preferences window | implemented/existing | [E50](#e50) |
| WR-154 | 8 | Searchable settings | implemented/existing | [E50](#e50) |
| WR-155 | 8 | Configurable workspace location | implemented/existing | [E51](#e51) |
| WR-156 | 8 | Configurable cache location | implemented/existing | [E51](#e51) |
| WR-157 | 8 | Portable application mode | implemented/existing | [E51](#e51) |
| WR-158 | 8 | Automatic workspace recovery after crashes | implemented/existing | [E51](#e51) |
| WR-159 | 8 | Windows-specific update interface | implemented/existing | [E52](#e52) |
| WR-160 | 8 | Optional Windows installer | implemented/existing | [E53](#e53) |
| WR-161 | 8 | Start menu integration | implemented/existing | [E53](#e53) |
| WR-162 | 8 | Native Windows notifications | implemented/existing | [E54](#e54) |
| WR-163 | 8 | Windows Snap Layout compatibility | implemented/existing | [E02](#e02) |
| WR-164 | 8 | Accessible high-contrast mode | implemented/existing | [E55](#e55) |
| WR-165 | 8 | Screen-reader support | implemented/existing | [E56](#e56) |
| WR-166 | 8 | Desktop diagnostic and log viewer | implemented/existing | [E57](#e57) |

## Source and regression evidence

Source links are pinned to the audited commit, rather than mutable main. Related items share evidence groups only where they use the same actual implementation. Widget tests simulate platform behavior; C++/Java/installer verification runs on GitHub Actions where applicable.

### E01

**Items:** WR-001, WR-002, WR-003, WR-004, WR-005, WR-006, WR-007, WR-010

Responsive shell/navigation/inspector, centre constraint, drag/collapse, shared controls and persisted filmstrip/layout.

**Implementation:** [`lib/desktop_workspace.dart:80`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L80), [`lib/desktop_workspace.dart:723`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L723), [`lib/desktop_workspace.dart:471`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L471).

**Automated coverage:** [`test/windows_desktop_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_workspace_test.dart), [`test/windows_adjustment_panel_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_adjustment_panel_motion_test.dart).

### E02

**Items:** WR-008, WR-017, WR-163

Native chrome and fullscreen/F11/escape restoration; Snap shell UI is physical-only.

**Implementation:** [`lib/desktop_workspace.dart:475`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L475), [`scripts/build_windows.py:33`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/build_windows.py#L33), [`desktop/windows/openreflection_file_dialog.cpp:121`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L121).

**Automated coverage:** [`test/windows_desktop_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_workspace_test.dart), [`desktop/windows/openreflection_placement_test.cpp`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_placement_test.cpp), [`scripts/test_windows_build.py`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/test_windows_build.py).

### E03

**Items:** WR-009, WR-139, WR-140, WR-141, WR-142

Persisted monitor/work-area/DPI placement and simulated resolution matrix including ultrawide.

**Implementation:** [`desktop/windows/openreflection_file_dialog.cpp:938`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L938), [`lib/desktop_workspace.dart:46`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L46).

**Automated coverage:** [`desktop/windows/openreflection_placement_test.cpp`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_placement_test.cpp), [`test/windows_desktop_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_workspace_test.dart).

### E04

**Items:** WR-011, WR-012, WR-013, WR-020

Opt-in Fluent themes/system brightness and density; Android isolated.

**Implementation:** [`lib/desktop_visual.dart:5`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_visual.dart#L5), [`lib/design.dart:117`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/design.dart#L117).

**Automated coverage:** [`test/windows_desktop_visual_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_visual_test.dart).

### E05

**Items:** WR-014, WR-015, WR-018

Native Mica opt-in and DirectWrite font fallback, live DWM accent; material/font actual appearance pending.

**Implementation:** [`desktop/windows/openreflection_file_dialog.cpp:98`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L98), [`desktop/windows/openreflection_file_dialog.cpp:80`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L80), [`desktop/windows/openreflection_file_dialog.cpp:617`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L617), [`lib/desktop_visual.dart:66`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_visual.dart#L66).

**Automated coverage:** [`test/windows_desktop_visual_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_visual_test.dart), [`scripts/test_windows_build.py`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/test_windows_build.py).

### E06

**Items:** WR-016, WR-019

Fluent icon role mapping and distinct professional editor palette.

**Implementation:** [`lib/desktop_icons.dart:5`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_icons.dart#L5), [`lib/design.dart:13`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/design.dart#L13).

**Automated coverage:** [`test/windows_desktop_visual_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_visual_test.dart), [`test/editor_mode_handoff_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_mode_handoff_motion_test.dart).

### E07

**Items:** WR-021, WR-022, WR-023, WR-132

Cursor-anchored wheel zoom, space/physical middle-button pan and inertial settlement; no recipe/render change.

**Implementation:** [`lib/main.dart:983`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L983), [`lib/main.dart:12`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L12), [`lib/main.dart:2111`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L2111).

**Automated coverage:** [`test/windows_desktop_commands_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_commands_test.dart), [`test/windows_desktop_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_workspace_test.dart), [`test/editor_inspection_resize_zoom_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_inspection_resize_zoom_test.dart).

### E08

**Items:** WR-024, WR-025, WR-026, WR-033, WR-034, WR-107, WR-108, WR-109, WR-111, WR-112, WR-113, WR-114

Central guarded command registry, hover/context/shortcut hints, configurable navigation, menu, favourite toolbar, recent commands and palette.

**Implementation:** [`lib/desktop_commands.dart:46`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L46), [`lib/desktop_commands.dart:117`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L117), [`lib/desktop_commands.dart:138`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L138), [`lib/desktop_commands.dart:158`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L158), [`lib/desktop_commands.dart:758`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L758), [`lib/desktop_commands.dart:783`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L783), [`lib/desktop_commands.dart:358`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L358).

**Automated coverage:** [`test/windows_desktop_commands_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_commands_test.dart), [`test/windows_hover_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_hover_motion_test.dart).

### E09

**Items:** WR-027, WR-028, WR-029, WR-030

Double-click reset, wheel and fine adjustment, validated editable numeric values.

**Implementation:** [`lib/controls.dart:190`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/controls.dart#L190), [`lib/controls.dart:147`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/controls.dart#L147), [`lib/controls.dart:251`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/controls.dart#L251).

**Automated coverage:** [`test/windows_desktop_commands_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_commands_test.dart), [`test/editor_option_precision_layout_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_option_precision_layout_test.dart), [`test/editor_localized_exact_value_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_localized_exact_value_test.dart).

### E10

**Items:** WR-031, WR-032

Drag marquee, Ctrl/Shift range plus existing selection; no destructive selection changes.

**Implementation:** [`lib/library.dart:219`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L219), [`lib/library.dart:1079`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L1079).

**Automated coverage:** [`test/windows_library_marquee_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_marquee_test.dart), [`test/windows_desktop_commands_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_commands_test.dart).

### E11

**Items:** WR-035, WR-036, WR-037, WR-044, WR-045, WR-046

Matched crop original/approved proof, independent split/side/stack modes, synchronized inspection, physical-pixel zoom and navigator.

**Implementation:** [`lib/desktop_compare.dart:6`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_compare.dart#L6), [`lib/desktop_compare.dart:39`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_compare.dart#L39), [`lib/desktop_compare.dart:299`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_compare.dart#L299).

**Automated coverage:** [`test/windows_original_render_compare_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_original_render_compare_test.dart), [`test/windows_physical_preview_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_physical_preview_test.dart).

### E12

**Items:** WR-038, WR-039

Live approved snapshot window, frozen pair, monitor selection and native DPI/geometry.

**Implementation:** [`lib/desktop_bridge.dart:28`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_bridge.dart#L28), [`desktop/windows/openreflection_preview_window.cpp:436`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_preview_window.cpp#L436).

**Automated coverage:** [`test/windows_preview_window_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_preview_window_test.dart), [`test/windows_editor_workflow_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_editor_workflow_test.dart), [`desktop/windows/openreflection_preview_geometry_test.cpp`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_preview_geometry_test.cpp).

### E13

**Items:** WR-040, WR-041, WR-042, WR-043

Aligned raster RGB/luma, packed pigment counts, clipping overlays and RGB/Lab samples.

**Implementation:** [`lib/desktop_proof_analysis.dart:9`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_proof_analysis.dart#L9), [`lib/desktop_proof_analysis.dart:60`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_proof_analysis.dart#L60), [`lib/desktop_proof_analysis.dart:37`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_proof_analysis.dart#L37), [`lib/desktop_compare.dart:158`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_compare.dart#L158).

**Automated coverage:** [`test/windows_proof_analysis_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_proof_analysis_test.dart), [`test/windows_original_render_compare_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_original_render_compare_test.dart).

### E14

**Items:** WR-047, WR-048

Fixed aspect crop grips using shared state; composition grid.

**Implementation:** [`lib/desktop_workspace.dart:410`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L410), [`lib/design.dart:134`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/design.dart#L134).

**Automated coverage:** [`test/windows_editor_workflow_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_editor_workflow_test.dart), [`test/editor_crop_section_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_crop_section_test.dart), [`test/editor_crop_noop_history_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_crop_noop_history_test.dart).

### E15

**Items:** WR-049, WR-050, WR-051

Shared timeline and independent saved editor tabs; immutable global recipe clipboard excludes framing/masks.

**Implementation:** [`lib/desktop_workspace.dart:338`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L338), [`lib/desktop_workspace.dart:397`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L397), [`lib/desktop_workspace.dart:322`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L322), [`lib/desktop_workspace.dart:328`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L328).

**Automated coverage:** [`test/windows_editor_workflow_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_editor_workflow_test.dart), [`test/windows_tab_visibility_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_tab_visibility_test.dart).

### E16

**Items:** WR-052

Existing category reset using shared values and edit history.

**Implementation:** [`lib/drawer.dart:116`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/drawer.dart#L116), [`lib/navigation.dart:88`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/navigation.dart#L88).

**Automated coverage:** [`test/editor_dither_reset_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_dither_reset_test.dart), [`test/editor_options_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_options_test.dart).

### E17

**Items:** WR-053, WR-054

Approved exact packed-pigment regional counts and read-only visibility mask.

**Implementation:** [`lib/desktop_proof_analysis.dart:153`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_proof_analysis.dart#L153), [`lib/desktop_proof_analysis.dart:137`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_proof_analysis.dart#L137), [`lib/desktop_compare.dart:450`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_compare.dart#L450).

**Automated coverage:** [`test/windows_pigment_distribution_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_pigment_distribution_test.dart), [`test/windows_pigment_visibility_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_pigment_visibility_test.dart).

### E18

**Items:** WR-055, WR-056, WR-057

Existing magnifier, gamut report and shadow diagnostic; no claim physical ink gamut proof.

**Implementation:** [`lib/main.dart:1990`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L1990), [`lib/lab.dart:462`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/lab.dart#L462), [`lib/inspection.dart:77`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/inspection.dart#L77).

**Automated coverage:** [`test/editor_accessibility_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_accessibility_test.dart), [`test/editor_report_accuracy_resize_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_report_accuracy_resize_test.dart), [`test/editor_shadow_accessibility_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_shadow_accessibility_test.dart).

### E19

**Items:** WR-058, WR-059

Same-crop multi-method/table Lab, decoded apply and exact per-field change.

**Implementation:** [`lib/lab.dart:392`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/lab.dart#L392), [`lib/lab.dart:376`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/lab.dart#L376).

**Automated coverage:** [`test/windows_dither_comparison_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_dither_comparison_test.dart), [`test/editor_lab_colour_isolation_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_lab_colour_isolation_test.dart), [`test/editor_lab_panel_semantics_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_lab_panel_semantics_test.dart).

### E20

**Items:** WR-060, WR-065

Read-only interactive slice selection and comparative numeric RGB analysis when meaningful.

**Implementation:** [`lib/lab.dart:480`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/lab.dart#L480), [`lib/lab.dart:510`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/lab.dart#L510), [`desktop/java/org/openreflection/handoff/DesktopHost.java:283`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/org/openreflection/handoff/DesktopHost.java#L283).

**Automated coverage:** [`test/windows_colour_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_colour_workspace_test.dart).

### E21

**Items:** WR-061, WR-063

Shared display-only paper/light/distance simulation in wide editor and existing route.

**Implementation:** [`lib/desktop_workspace.dart:673`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L673), [`lib/navigation.dart:178`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/navigation.dart#L178).

**Automated coverage:** [`test/windows_colour_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_colour_workspace_test.dart), [`test/editor_options_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_options_test.dart).

### E22

**Items:** WR-062

Measured logical ruler/diagonal calibration invalidated on screen identity/DPI change.

**Implementation:** [`lib/desktop_proof_analysis.dart:190`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_proof_analysis.dart#L190), [`lib/desktop_compare.dart:62`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_compare.dart#L62).

**Automated coverage:** [`test/windows_physical_preview_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_physical_preview_test.dart).

### E23

**Items:** WR-064

Explicit shared validation of measured six-ink calibration and workspace.

**Implementation:** [`lib/settings.dart:620`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/settings.dart#L620), [`desktop/java/org/openreflection/handoff/DesktopHost.java:305`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/org/openreflection/handoff/DesktopHost.java#L305).

**Automated coverage:** [`test/windows_colour_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_colour_workspace_test.dart).

### E24

**Items:** WR-066

Aligned proof errors and measured native timing; no fabricated panel scores.

**Implementation:** [`lib/desktop_proof_analysis.dart:218`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_proof_analysis.dart#L218), [`lib/desktop_proof_analysis.dart:270`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_proof_analysis.dart#L270).

**Automated coverage:** [`test/windows_render_statistics_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_render_statistics_test.dart).

### E25

**Items:** WR-067, WR-068, WR-069, WR-070, WR-071, WR-072, WR-073, WR-074, WR-075, WR-076

Wide responsive Auto grid, sort/score/detail/pin/pair, variations and meaningful statuses, in-place shared apply.

**Implementation:** [`lib/auto_suggestions.dart:127`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/auto_suggestions.dart#L127), [`lib/auto_suggestions.dart:604`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/auto_suggestions.dart#L604), [`lib/auto_suggestions.dart:219`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/auto_suggestions.dart#L219), [`lib/auto_suggestions.dart:186`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/auto_suggestions.dart#L186), [`lib/auto_suggestions.dart:182`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/auto_suggestions.dart#L182).

**Automated coverage:** [`test/windows_auto_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_auto_workspace_test.dart), [`test/auto_ranking_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/auto_ranking_test.dart), [`test/editor_focused_auto_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_focused_auto_test.dart), [`test/editor_auto_reference_input_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_auto_reference_input_test.dart).

### E26

**Items:** WR-077, WR-078, WR-079, WR-087, WR-088

Explorer rail, responsive thumbnail sizes, list/details/grid, album drag and read-only metadata.

**Implementation:** [`lib/library.dart:660`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L660), [`lib/library.dart:678`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L678), [`lib/library.dart:835`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L835), [`lib/library.dart:871`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L871), [`lib/library.dart:1426`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L1426).

**Automated coverage:** [`test/windows_library_navigation_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_navigation_test.dart), [`test/windows_library_views_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_views_test.dart), [`test/windows_library_thumbnail_size_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_thumbnail_size_test.dart), [`test/library_preview_metadata_layout_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/library_preview_metadata_layout_test.dart).

### E27

**Items:** WR-080, WR-081, WR-082, WR-083, WR-086, WR-091, WR-092

Shared name/album/filter/order, batch selection, recoverable Trash and lazy grid.

**Implementation:** [`lib/library.dart:1124`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L1124), [`lib/library.dart:1376`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L1376), [`lib/library.dart:649`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L649), [`lib/library.dart:8`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L8), [`lib/library.dart:1867`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L1867).

**Automated coverage:** [`test/unified_library_preselection_filter_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/unified_library_preselection_filter_test.dart), [`test/windows_library_navigation_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_navigation_test.dart), [`test/windows_library_views_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_views_test.dart), [`test/library_selection_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/library_selection_motion_test.dart).

### E28

**Items:** WR-084, WR-085

Persistent stable record classification and dynamic views, independent from artwork.

**Implementation:** [`lib/library.dart:22`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L22), [`lib/desktop_smart_collections.dart:5`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_smart_collections.dart#L5), [`desktop/java/org/openreflection/handoff/DesktopSmartCollections.java:11`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/org/openreflection/handoff/DesktopSmartCollections.java#L11).

**Automated coverage:** [`test/windows_library_classification_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_classification_test.dart), [`test/windows_smart_collections_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_smart_collections_test.dart).

### E29

**Items:** WR-089, WR-090, WR-133

Slideshow plus user-approved Focus Carousel replacing old perspective Cover Flow; Museum remains separate.

**Implementation:** [`lib/library.dart:1258`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L1258), [`lib/library.dart:1847`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L1847), [`lib/library.dart:1837`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L1837).

**Automated coverage:** [`test/windows_library_slideshow_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_slideshow_test.dart), [`test/library_carousel_mouse_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/library_carousel_mouse_motion_test.dart), [`test/library_focus_carousel_policy_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/library_focus_carousel_policy_test.dart), [`test/library_museum_gallery_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/library_museum_gallery_test.dart).

### E30

**Items:** WR-093, WR-094, WR-095, WR-096, WR-099, WR-100, WR-101, WR-103, WR-104, WR-105

Native file/drop/clipboard dialogs, separate client histories, bounded folder intake, default directory and safe names.

**Implementation:** [`lib/desktop_bridge.dart:17`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_bridge.dart#L17), [`lib/desktop_commands.dart:623`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L623), [`lib/desktop_commands.dart:288`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L288), [`desktop/windows/openreflection_file_dialog.cpp:366`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L366), [`desktop/windows/openreflection_file_dialog.cpp:380`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L380), [`desktop/windows/openreflection_file_dialog.cpp:675`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L675), [`desktop/windows/openreflection_file_dialog.cpp:201`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L201).

**Automated coverage:** [`test/windows_native_file_dialog_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_native_file_dialog_test.dart), [`test/windows_desktop_commands_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_commands_test.dart), [`test/windows_file_export_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_file_export_test.dart).

### E31

**Items:** WR-097, WR-098, WR-102, WR-106

Explicit startup/import actions, per-user context associations/Recent Jump List, copy-only OLE export drag.

**Implementation:** [`lib/desktop_bridge.dart:100`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_bridge.dart#L100), [`lib/desktop_commands.dart:197`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L197), [`scripts/build_windows_installer.py:27`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/build_windows_installer.py#L27), [`desktop/windows/openreflection_recent_files.h:14`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_recent_files.h#L14), [`desktop/windows/openreflection_export_drag.h:29`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_export_drag.h#L29).

**Automated coverage:** [`test/windows_open_with_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_open_with_test.dart), [`test/windows_document_associations_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_document_associations_test.dart), [`test/windows_export_drag_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_export_drag_test.dart), [`test/windows_native_file_dialog_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_native_file_dialog_test.dart), [`desktop/windows/openreflection_recent_files_test.cpp`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_recent_files_test.cpp), [`desktop/windows/openreflection_export_drag_test.cpp`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_export_drag_test.cpp).

### E32

**Items:** WR-110

Shared actual catalogue search and exact result selection.

**Implementation:** [`lib/options.dart:677`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/options.dart#L677), [`lib/editor_options.dart:168`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/editor_options.dart#L168).

**Automated coverage:** [`test/editor_catalogue_search_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_catalogue_search_test.dart), [`test/editor_catalogue_exact_search_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_catalogue_exact_search_test.dart).

### E33

**Items:** WR-115, WR-116, WR-117, WR-118, WR-119, WR-120, WR-121, WR-123, WR-124, WR-125, WR-126

Queued authoritative durable row state, actual progress and ETA, pause/cancel/retry, independent recipes, output naming/presets and OS feedback.

**Implementation:** [`lib/desktop_batch.dart:57`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_batch.dart#L57), [`lib/desktop_batch.dart:89`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_batch.dart#L89), [`lib/desktop_batch.dart:32`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_batch.dart#L32), [`lib/desktop_batch.dart:251`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_batch.dart#L251), [`lib/desktop_batch.dart:334`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_batch.dart#L334), [`lib/desktop_batch.dart:161`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_batch.dart#L161), [`desktop/windows/openreflection_file_dialog.cpp:34`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L34).

**Automated coverage:** [`test/windows_batch_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_batch_workspace_test.dart), [`test/windows_notifications_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_notifications_test.dart).

### E34

**Items:** WR-122

Shared local export history; no fictitious frame send on Windows.

**Implementation:** [`lib/library.dart:91`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L91), [`desktop/java/org/openreflection/handoff/DesktopHost.java:157`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/org/openreflection/handoff/DesktopHost.java#L157).

**Automated coverage:** [`test/windows_file_export_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_file_export_test.dart), [`test/windows_library_views_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_views_test.dart).

### E35

**Items:** WR-127

Opaque guarded ready Home/Editor handoff and retained thumbnails.

**Implementation:** [`lib/main.dart:211`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L211), [`lib/main.dart:322`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L322).

**Automated coverage:** [`test/home_photo_opening_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/home_photo_opening_motion_test.dart), [`test/editor_cached_proof_continuity_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_cached_proof_continuity_test.dart), [`test/editor_home_crop_save_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_home_crop_save_test.dart).

### E36

**Items:** WR-128, WR-129, WR-135, WR-137

Interruptible panel motion, hover and no motion while continuous edits, stable direct sizing.

**Implementation:** [`lib/desktop_workspace.dart:114`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L114), [`lib/desktop_workspace.dart:62`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L62), [`lib/desktop_workspace.dart:60`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L60).

**Automated coverage:** [`test/windows_desktop_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_workspace_test.dart), [`test/windows_adjustment_panel_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_adjustment_panel_motion_test.dart), [`test/windows_hover_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_hover_motion_test.dart).

### E37

**Items:** WR-130

Gapless latest-approved image crossfade, bounded ownership and decode failure recovery.

**Implementation:** [`lib/proof.dart:62`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/proof.dart#L62), [`lib/proof.dart:131`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/proof.dart#L131).

**Automated coverage:** [`test/windows_preview_crossfade_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_preview_crossfade_test.dart).

### E38

**Items:** WR-131

Retained geometry/anchors through thumbnail size transitions.

**Implementation:** [`lib/library.dart:349`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L349).

**Automated coverage:** [`test/windows_library_thumbnail_size_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_thumbnail_size_test.dart).

### E39

**Items:** WR-134

Shaped Home project/saved-photo skeleton rails and current Library preparation states; physical appearance pending.

**Implementation:** [`lib/workbench.dart:550`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/workbench.dart#L550), [`lib/gallery.dart:587`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/gallery.dart#L587), [`lib/library.dart:2056`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/library.dart#L2056).

**Automated coverage:** [`test/windows_library_views_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_views_test.dart), [`test/home_gallery_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/home_gallery_test.dart), [`test/home_failures_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/home_failures_test.dart), [`test/home_library_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/home_library_test.dart).

### E40

**Items:** WR-136

Native reduced-motion policy and fallback, live system changes.

**Implementation:** [`lib/animation_policy.dart:10`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/animation_policy.dart#L10), [`lib/motion.dart:122`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/motion.dart#L122), [`lib/desktop_visual.dart:66`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_visual.dart#L66), [`desktop/windows/openreflection_file_dialog.cpp:607`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_file_dialog.cpp#L607).

**Automated coverage:** [`test/windows_system_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_system_motion_test.dart), [`test/library_focus_carousel_policy_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/library_focus_carousel_policy_test.dart).

### E41

**Items:** WR-138

Nonmodal ordinary preview; distinct measured Auto lock and cancellation.

**Implementation:** [`lib/desktop_workspace.dart:7`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L7).

**Automated coverage:** [`test/windows_nonblocking_progress_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_nonblocking_progress_test.dart).

### E42

**Items:** WR-143

150-frame simulated wide/compact/DPI sweep: exact proof/recipe; no extra rendering.

**Implementation:** [`lib/main.dart:981`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L981).

**Automated coverage:** [`test/windows_resize_render_neutrality_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_resize_render_neutrality_test.dart).

### E43

**Items:** WR-144

Pinned GPU-capable Flutter compositor, retained existing proof layer; no hardware adapter measurement.

**Implementation:** [`lib/proof.dart:62`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/proof.dart#L62), [`scripts/build_windows.py:56`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/build_windows.py#L56).

**Automated coverage:** [`test/windows_retained_proof_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_retained_proof_test.dart), [`test/windows_preview_crossfade_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_preview_crossfade_test.dart).

### E44

**Items:** WR-145

One-at-a-time admitted thumbnails, interactive priority, exact bytes.

**Implementation:** [`desktop/java/org/openreflection/handoff/DesktopHost.java:20`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/org/openreflection/handoff/DesktopHost.java#L20).

**Automated coverage:** [`tests/SavedThumbnailQueueCheck.java`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/tests/SavedThumbnailQueueCheck.java), [`test/windows_library_thumbnail_size_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_library_thumbnail_size_test.dart).

### E45

**Items:** WR-146, WR-147, WR-148

Shared debounced live drafts and progressive/adaptive resolution.

**Implementation:** [`lib/editor_render_budget.dart:1`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/editor_render_budget.dart#L1), [`lib/main.dart:483`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L483), [`lib/controls.dart:190`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/controls.dart#L190).

**Automated coverage:** [`test/editor_render_budget_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_render_budget_test.dart), [`test/editor_preview_performance_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_preview_performance_test.dart).

### E46

**Items:** WR-149

Evictable decoded-image cache budget, not total process RAM.

**Implementation:** [`lib/desktop_visual.dart:120`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_visual.dart#L120).

**Automated coverage:** [`test/windows_cache_budget_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_cache_budget_test.dart).

### E47

**Items:** WR-150

Persisted independently bounded CPU cap; native exact packed parity.

**Implementation:** [`lib/desktop_cpu.dart:12`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_cpu.dart#L12), [`desktop/java/org/openreflection/handoff/DesktopHost.java:31`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/org/openreflection/handoff/DesktopHost.java#L31).

**Automated coverage:** [`test/windows_cpu_budget_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_cpu_budget_test.dart).

### E48

**Items:** WR-151

Negotiated bounded raw PNG frames for eligible large requests; legacy streamed Base64 fallback and exact ownership. Actual Windows CI benchmark and fragmentation/truncation tests; Java renderer unchanged.

**Implementation:** [`desktop/java/org/openreflection/handoff/DesktopPreviewReply.java:15`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/org/openreflection/handoff/DesktopPreviewReply.java#L15), [`lib/desktop_preview_frames.dart:7`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_preview_frames.dart#L7), [`lib/desktop_bridge.dart:396`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_bridge.dart#L396).

**Automated coverage:** [`scripts/desktop_preview_reply_benchmark.py`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/desktop_preview_reply_benchmark.py), [`test/windows_preview_frames_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_preview_frames_test.dart), [`scripts/benchmark_windows_preview_transport.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/benchmark_windows_preview_transport.dart).

### E49

**Items:** WR-152

Mapped-buffer benchmark only, no production adoption.

**Implementation:** [`scripts/desktop_preview_transport_benchmark.py:5`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/desktop_preview_transport_benchmark.py#L5).

**Automated coverage:** [`scripts/desktop_preview_transport_benchmark.py`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/desktop_preview_transport_benchmark.py).

### E50

**Items:** WR-153, WR-154

Bounded in-app Preferences and live settings search/navigation preserving Android.

**Implementation:** [`lib/main.dart:225`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/main.dart#L225), [`lib/settings.dart:61`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/settings.dart#L61), [`lib/desktop_commands.dart:244`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L244).

**Automated coverage:** [`test/windows_preferences_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_preferences_test.dart), [`test/windows_preferences_motion_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_preferences_motion_test.dart), [`test/windows_settings_search_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_settings_search_test.dart).

### E51

**Items:** WR-155, WR-156, WR-157, WR-158

Native lock, validated copy/portable and file-level prepared recovery; native storage/journal selftests, physical power loss pending.

**Implementation:** [`desktop/java/org/openreflection/handoff/DesktopStorage.java:55`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/org/openreflection/handoff/DesktopStorage.java#L55), [`desktop/java/android/util/WorkspaceJournal.java:17`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/android/util/WorkspaceJournal.java#L17), [`desktop/java/android/util/AtomicFile.java:24`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/java/android/util/AtomicFile.java#L24).

**Automated coverage:** [`test/windows_storage_locations_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_storage_locations_test.dart), [`scripts/build_desktop.py`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/build_desktop.py).

### E52

**Items:** WR-159

Explicit stable version checks and official ZIP/Setup links; no silent install.

**Implementation:** [`lib/desktop_update_page.dart:5`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_update_page.dart#L5), [`lib/desktop_updates.dart:72`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_updates.dart#L72).

**Automated coverage:** [`test/windows_stable_updates_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_stable_updates_test.dart).

### E53

**Items:** WR-160, WR-161

Per-user installer, exact portable payload, Start shortcut and uninstall preservation gates.

**Implementation:** [`scripts/build_windows_installer.py:20`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/build_windows_installer.py#L20), [`scripts/build_windows_installer.py:151`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/build_windows_installer.py#L151).

**Automated coverage:** [`scripts/test_windows_build.py`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/scripts/test_windows_build.py), [`.github/workflows/release.yml`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/.github/workflows/release.yml).

### E54

**Items:** WR-162

Opt-in background notification and user/OS policy fallback.

**Implementation:** [`lib/desktop_notifications.dart:4`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_notifications.dart#L4), [`desktop/windows/openreflection_notifications.h:20`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_notifications.h#L20).

**Automated coverage:** [`test/windows_notifications_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_notifications_test.dart), [`desktop/windows/openreflection_notifications_test.cpp`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/desktop/windows/openreflection_notifications_test.cpp).

### E55

**Items:** WR-164

Shared high contrast presentation; native and screen-reader physical acceptance pending.

**Implementation:** [`lib/design.dart:27`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/design.dart#L27).

**Automated coverage:** [`test/editor_accessibility_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_accessibility_test.dart), [`test/windows_desktop_visual_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_visual_test.dart).

### E56

**Items:** WR-165

Source semantics and actual actions; full physical Narrator/NVDA verification pending.

**Implementation:** [`lib/proof.dart:17`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/proof.dart#L17), [`lib/desktop_compare.dart:321`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_compare.dart#L321), [`lib/desktop_workspace.dart:223`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_workspace.dart#L223).

**Automated coverage:** [`test/windows_original_render_compare_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_original_render_compare_test.dart), [`test/windows_desktop_workspace_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_desktop_workspace_test.dart), [`test/editor_lab_panel_semantics_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/editor_lab_panel_semantics_test.dart).

### E57

**Items:** WR-166

Bounded privacy-safe local event timings, copy/clear.

**Implementation:** [`lib/desktop_bridge.dart:342`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_bridge.dart#L342), [`lib/desktop_commands.dart:371`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/lib/desktop_commands.dart#L371).

**Automated coverage:** [`test/windows_diagnostics_test.dart`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/test/windows_diagnostics_test.dart).


## Pull requests merged during the handover

The handover began 2026-12-29 23:24 UTC. Exact-head PR checks and the independently verified main or a verified descendant are listed. Canceled main runs are not represented as successes; their failed aggregate gates followed canceled shards.

| PR | Scope | Exact head | Main merge | PR checks | Independent main / successor |
|---|---|---|---|---|---|
| [#659](https://github.com/Cinnamoni/OpenReflection/pull/659) | WR-152: Native mapped preview transport benchmark | [`3ba4319d`](https://github.com/Cinnamoni/OpenReflection/commit/3ba4319d47b303f04779e9271da9e071e0e6c734) | [`be101520`](https://github.com/Cinnamoni/OpenReflection/commit/be1015209d7686acf44df794e4dfbfb4d55a3a9f) | [52634785726](https://github.com/Cinnamoni/OpenReflection/actions/runs/52634785726) (18 passed) | [canceled 52636862885](https://github.com/Cinnamoni/OpenReflection/actions/runs/52636862885); [verified descendant 8a04bc2e](https://github.com/Cinnamoni/OpenReflection/commit/8a04bc2e5a88db6960262a7af687900a4141f5db), [run 52637386799](https://github.com/Cinnamoni/OpenReflection/actions/runs/52637386799) |
| [#657](https://github.com/Cinnamoni/OpenReflection/pull/657) | WR-163: Native Snap Layout compatibility | [`002d9c19`](https://github.com/Cinnamoni/OpenReflection/commit/002d9c19d12a739f3220a65c9338423f27f192a5) | [`33b22b77`](https://github.com/Cinnamoni/OpenReflection/commit/33b22b77adafccde2ab257d47fb240cacc02b501) | [52634499009](https://github.com/Cinnamoni/OpenReflection/actions/runs/52634499009) (18 passed) | [canceled 52636899867](https://github.com/Cinnamoni/OpenReflection/actions/runs/52636899867); [verified descendant 8a04bc2e](https://github.com/Cinnamoni/OpenReflection/commit/8a04bc2e5a88db6960262a7af687900a4141f5db), [run 52637386799](https://github.com/Cinnamoni/OpenReflection/actions/runs/52637386799) |
| [#645](https://github.com/Cinnamoni/OpenReflection/pull/645) | Fix Windows renderer startup Retry and closed-pipe hangs | [`96eeddab`](https://github.com/Cinnamoni/OpenReflection/commit/96eeddab3ba5308f14eed6f97281d09fbd74aebf) | [`6388a95b`](https://github.com/Cinnamoni/OpenReflection/commit/6388a95b5c4826e2e1ae6b1bd6d291977599caa3) | [52635913866](https://github.com/Cinnamoni/OpenReflection/actions/runs/52635913866) (18 passed) | [canceled 52637319096](https://github.com/Cinnamoni/OpenReflection/actions/runs/52637319096); [verified descendant 8a04bc2e](https://github.com/Cinnamoni/OpenReflection/commit/8a04bc2e5a88db6960262a7af687900a4141f5db), [run 52637386799](https://github.com/Cinnamoni/OpenReflection/actions/runs/52637386799) |
| [#650](https://github.com/Cinnamoni/OpenReflection/pull/650) | WR-159: Windows stable release update interface | [`09e9b439`](https://github.com/Cinnamoni/OpenReflection/commit/09e9b43998647ab6089669525a64c3ad2e626580) | [`c54b4393`](https://github.com/Cinnamoni/OpenReflection/commit/c54b4393fbc87c840a30c30cdc3dd02b4fb9f0f8) | [52635974535](https://github.com/Cinnamoni/OpenReflection/actions/runs/52635974535) (18 passed) | [canceled 52637354180](https://github.com/Cinnamoni/OpenReflection/actions/runs/52637354180); [verified descendant 8a04bc2e](https://github.com/Cinnamoni/OpenReflection/commit/8a04bc2e5a88db6960262a7af687900a4141f5db), [run 52637386799](https://github.com/Cinnamoni/OpenReflection/actions/runs/52637386799) |
| [#652](https://github.com/Cinnamoni/OpenReflection/pull/652) | WR-132: Smooth cursor-anchored desktop inspection zoom | [`e29acb7f`](https://github.com/Cinnamoni/OpenReflection/commit/e29acb7f800f241773b63578644dfb69bf4430e7) | [`8a04bc2e`](https://github.com/Cinnamoni/OpenReflection/commit/8a04bc2e5a88db6960262a7af687900a4141f5db) | [52635862786](https://github.com/Cinnamoni/OpenReflection/actions/runs/52635862786) (18 passed) | [52637386799](https://github.com/Cinnamoni/OpenReflection/actions/runs/52637386799) (19 passed) |
| [#655](https://github.com/Cinnamoni/OpenReflection/pull/655) | WR-153: Dedicated Windows Preferences dialog | [`bbedc365`](https://github.com/Cinnamoni/OpenReflection/commit/bbedc36521ccb784485ad44a7716c882af6710bf) | [`9b72dfda`](https://github.com/Cinnamoni/OpenReflection/commit/9b72dfdae7689855362dc84dc0bfcbf936a4863d) | [52638195200](https://github.com/Cinnamoni/OpenReflection/actions/runs/52638195200) (18 passed) | [52638915414](https://github.com/Cinnamoni/OpenReflection/actions/runs/52638915414) (19 passed) |
| [#653](https://github.com/Cinnamoni/OpenReflection/pull/653) | WR-135/137: Desktop hover and continuous-edit motion | [`e3b21da9`](https://github.com/Cinnamoni/OpenReflection/commit/e3b21da9fd029252c9a19a9e8a40f4f88cab067f) | [`88750884`](https://github.com/Cinnamoni/OpenReflection/commit/88750884ced24a8945797204d2c61896ee0ec650) | [52638472947](https://github.com/Cinnamoni/OpenReflection/actions/runs/52638472947) (18 passed) | [52639631743](https://github.com/Cinnamoni/OpenReflection/actions/runs/52639631743) (19 passed) |
| [#663](https://github.com/Cinnamoni/OpenReflection/pull/663) | WR-133: Audit Focus Carousel and live Windows motion changes | [`1152992f`](https://github.com/Cinnamoni/OpenReflection/commit/1152992f553d66925bfbc09726c0c3babbdc2dac) | [`71d4e6a3`](https://github.com/Cinnamoni/OpenReflection/commit/71d4e6a3f3d36d8e557b2aa39a806175352dc07f) | [52639886676](https://github.com/Cinnamoni/OpenReflection/actions/runs/52639886676) (18 passed) | [canceled 52640676737](https://github.com/Cinnamoni/OpenReflection/actions/runs/52640676737); [verified descendant 4e2a09fc](https://github.com/Cinnamoni/OpenReflection/commit/4e2a09fc663321f3263950074a4a59c191a1750a), [run 52641151807](https://github.com/Cinnamoni/OpenReflection/actions/runs/52641151807) |
| [#661](https://github.com/Cinnamoni/OpenReflection/pull/661) | WR-155/156/157: Safe workspace and cache locations, opt-in portable mode | [`938df8ba`](https://github.com/Cinnamoni/OpenReflection/commit/938df8bae91307cb8e3c97389a7b11c9531390f4) | [`4e2a09fc`](https://github.com/Cinnamoni/OpenReflection/commit/4e2a09fc663321f3263950074a4a59c191a1750a) | [52640573089](https://github.com/Cinnamoni/OpenReflection/actions/runs/52640573089) (18 passed) | [52641151807](https://github.com/Cinnamoni/OpenReflection/actions/runs/52641151807) (19 passed) |
| [#665](https://github.com/Cinnamoni/OpenReflection/pull/665) | WR-138: Non-blocking Windows preview progress semantics | [`e3195874`](https://github.com/Cinnamoni/OpenReflection/commit/e319587439b86b3893c0c7cc84aa6815e8aafdbc) | [`224d6c19`](https://github.com/Cinnamoni/OpenReflection/commit/224d6c19cad8f2b9ed5eec2198e17f2a8fa73e25) | [52641789857](https://github.com/Cinnamoni/OpenReflection/actions/runs/52641789857) (18 passed) | [52643240410](https://github.com/Cinnamoni/OpenReflection/actions/runs/52643240410) (19 passed) |
| [#667](https://github.com/Cinnamoni/OpenReflection/pull/667) | WR-150: Windows CPU utilisation thread limit | [`3965f04e`](https://github.com/Cinnamoni/OpenReflection/commit/3965f04ebaf3a7d1aee0e4353fa1e998d9a98033) | [`39983480`](https://github.com/Cinnamoni/OpenReflection/commit/39983480000920aa5550300b097eb97f76479bbb) | [52643796171](https://github.com/Cinnamoni/OpenReflection/actions/runs/52643796171) (18 passed) | [52644491434](https://github.com/Cinnamoni/OpenReflection/actions/runs/52644491434) (19 passed) |
| [#670](https://github.com/Cinnamoni/OpenReflection/pull/670) | WR-143: Verify render-neutral Windows window resizing | [`5fdc16ed`](https://github.com/Cinnamoni/OpenReflection/commit/5fdc16ed9bc769e982daed3c69326507a2c7598b) | [`6e6ea983`](https://github.com/Cinnamoni/OpenReflection/commit/6e6ea983e2ae2171cac32868af89fa215e73a41e) | [52645170935](https://github.com/Cinnamoni/OpenReflection/actions/runs/52645170935) (18 passed) | [52645788702](https://github.com/Cinnamoni/OpenReflection/actions/runs/52645788702) (19 passed) |
| [#672](https://github.com/Cinnamoni/OpenReflection/pull/672) | WR-151: Reduce Windows preview reply allocations | [`f3d81ee7`](https://github.com/Cinnamoni/OpenReflection/commit/f3d81ee7ffb46f281bb8486dc244286b2d7cee28) | [`0416c74a`](https://github.com/Cinnamoni/OpenReflection/commit/0416c74aacde563f7d1fbabb3e319d915272514c) | [52646538178](https://github.com/Cinnamoni/OpenReflection/actions/runs/52646538178) (18 passed) | [52647137218](https://github.com/Cinnamoni/OpenReflection/actions/runs/52647137218) (19 passed) |
| [#674](https://github.com/Cinnamoni/OpenReflection/pull/674) | WR-145: Keep interactive Windows work ahead of background thumbnails | [`228a638e`](https://github.com/Cinnamoni/OpenReflection/commit/228a638ecef1e27e8c738c003e4c0c24033b0c5c) | [`ae5b292c`](https://github.com/Cinnamoni/OpenReflection/commit/ae5b292c0d2ea86c5e9726afd58dc92784236d5a) | [52647947087](https://github.com/Cinnamoni/OpenReflection/actions/runs/52647947087) (18 passed) | [52648652877](https://github.com/Cinnamoni/OpenReflection/actions/runs/52648652877) (19 passed) |
| [#678](https://github.com/Cinnamoni/OpenReflection/pull/678) | WR-165: Accessible Windows proof inspection and pane sizing | [`f4999d64`](https://github.com/Cinnamoni/OpenReflection/commit/f4999d64f4988e295a5615837531bc70908ff26e) | [`c7ad62d0`](https://github.com/Cinnamoni/OpenReflection/commit/c7ad62d00b84a48e35c3c39016ffaefb6d958b73) | [52649872031](https://github.com/Cinnamoni/OpenReflection/actions/runs/52649872031) (18 passed) | [52650633618](https://github.com/Cinnamoni/OpenReflection/actions/runs/52650633618) (19 passed) |
| [#677](https://github.com/Cinnamoni/OpenReflection/pull/677) | WR-151: measured bounded raw PNG preview transport | [`82d00a9d`](https://github.com/Cinnamoni/OpenReflection/commit/82d00a9d972152732813c2c187f9ec2d57da9c32) | [`cf8347db`](https://github.com/Cinnamoni/OpenReflection/commit/cf8347dbc94d89e0aaa26ebeb156fc0e0de63ce3) | [52650716582](https://github.com/Cinnamoni/OpenReflection/actions/runs/52650716582) (18 passed) | [52651756876](https://github.com/Cinnamoni/OpenReflection/actions/runs/52651756876) (19 passed) |
| [#679](https://github.com/Cinnamoni/OpenReflection/pull/679) | WR-158: Recover prepared Windows workspace writes without overwriting newer data | [`5e155721`](https://github.com/Cinnamoni/OpenReflection/commit/5e1557215139c3a1ca0c5a66537a996e0db7a65a) | [`2b3375bc`](https://github.com/Cinnamoni/OpenReflection/commit/2b3375bc2c9280a79cf93d5fa4bb9c340092d782) | [52652702080](https://github.com/Cinnamoni/OpenReflection/actions/runs/52652702080) (18 passed) | [52653330852](https://github.com/Cinnamoni/OpenReflection/actions/runs/52653330852) (19 passed) |
| [#680](https://github.com/Cinnamoni/OpenReflection/pull/680) | Fix Windows startup path validation for alternate streams and invalid filenames | [`b71e118b`](https://github.com/Cinnamoni/OpenReflection/commit/b71e118b2131cd0d652744afcc56a635207277e8) | [`1cdf162e`](https://github.com/Cinnamoni/OpenReflection/commit/1cdf162e6072dcc91c0f75ca330f37b3eeae3445) | [52653904707](https://github.com/Cinnamoni/OpenReflection/actions/runs/52653904707) (18 passed) | [52655139426](https://github.com/Cinnamoni/OpenReflection/actions/runs/52655139426) (19 passed) |
| [#681](https://github.com/Cinnamoni/OpenReflection/pull/681) | Verify retained Windows GPU-capable proof presentation (WR-144) | [`eaabdbac`](https://github.com/Cinnamoni/OpenReflection/commit/eaabdbac57a11bf3a3268a1049d3dcd1864711d4) | [`037aa5d6`](https://github.com/Cinnamoni/OpenReflection/commit/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73) | [52655843144](https://github.com/Cinnamoni/OpenReflection/actions/runs/52655843144) (18 passed) | [52656421004](https://github.com/Cinnamoni/OpenReflection/actions/runs/52656421004) (19 passed) |

## Claims and outstanding pull requests at audit time

Open roadmap claims: none.
Open pull requests: none.
These are the live records at the audit snapshot; experimental or unrelated follow-ups do not change implemented-source counts unless they reveal a demonstrated gap.

## Change scope verification

Android paths changed during the audited handover PRs: [`android/app/src/main/java/org/openreflection/handoff/RenderWorkers.java`](https://github.com/Cinnamoni/OpenReflection/blob/037aa5d69d87e5485be18bd0f19fdf4f7ebadd73/android/app/src/main/java/org/openreflection/handoff/RenderWorkers.java). The RenderWorkers change adds desktop CPU-cap entrypoints while the existing Android budget function remains unchanged. Native exact packed proof parity is covered by the CPU regression.
LUT binary paths changed: none.

Representative local regression run: 369 tests across 77 files, tree `57ef9c7d864dc6a7a3302f2dd1e75f0a41e70bcd`. The local combined candidate matched the exact independently verified final main tree; the representative suite ran against identical source, assets, tests and documentation.

## Reproducible performance evidence and limits

- WR-143 / #670: 150 simulated resize frames (90 wide, 60 compact), 1×/1.25×/2× device scaling, same approved byte buffer and recipe. Additional native renders/drafts/snapshots: 0/0/0. See the actual resize regression, not a physical FPS claim.
- WR-144: 120 transform frames over full-resolution 1200×1600 proof at three scales; zero decoded-image paint callbacks, same composited layer and buffer, zero extra native calls. The Fit filter-change positive control repainted once per scale. The baseline already retained the layer, so no redundant RepaintBoundary or native texture rewrite was added. See [compositor evidence](windows-proof-compositor.md).
- WR-145 / #674: deterministic held-worker workload, 12 mixed project/saved thumbnail requests. Before: interactive request behind 12. After: behind 1; exact thumbnail bytes and FIFO order. This is queue position, not physical time.
- WR-150 / #667: actual native CPU-cap test compares caps 1, 2, 4 and Auto with identical packed proof bytes; parallelism affects only independent stages, not serial diffusion. Physical CPU throughput/power measurements remain pending.
- WR-151 / #672: 40 alternating paired 1200×1600 synthetic PNG render-map replies on Linux OpenJDK 21. Median Java encoding 27.203 → 2.196 ms, median allocated bytes 9,030,952 → 80,912 (99.1% reduction); exact decoded PNG and 1,432,857 wire bytes unchanged. Latest-base run 29.203 → 2.359 ms; no end-to-end Windows speed claim. [Reproduce](windows-preview-reply.md).
- WR-152 / #659: equivalent owned PNG buffers through JSON/base64 pipe vs file-backed mapped transport, 40 pairs on Linux, 5.908 → 0.763 ms median. The measured map was an experiment rather than a production dependency. [Reproduce](windows-preview-transport.md).
- WR-158: durable write safety costs additional local disk work. 40 paired roughly 4 KiB flushed writes on Linux, untracked vs journal path, p50 0.190 → 1.761 ms and p95 0.717 → 4.916 ms; repeat 0.198 → 1.723 ms; final timestamp-aware candidate with concurrent automated tests 0.229 → 2.426 ms, p95 0.707 → 11.526 ms. Exact bytes checked. Windows filesystem and total editor save latency still require measurement. [Method and limits](windows.md#interrupted-workspace-writes).
- Earlier build-speed #644 (before this handover): five baseline jobs median 239 s total, 125 s build/test/package; three optimized jobs median 225 s total, 104 s build/test/package (17% improvement in stage). Installer/smoke gates retained. These were GitHub-hosted Windows CI measurements, not local developer-machine timings.

## Android parity, architecture and remaining limitations

CI includes all existing balanced Flutter and Java test shards, both aggregate gates, Android build and signing, and the Windows package/backend/installer verification. Publishing is intentionally skipped on ordinary main updates. The Android application remains the authoritative platform; the Windows bridge invokes shared Java processing and the same Dart recipe/state logic. No LUT bytes, catalogue IDs, shared renderer algorithms, saved project formats or regression assertions were removed for these handover changes. Windows-specific persistence, window/input services, preferences presentation and compositor verification remain separate.

The CPU renderer, PNG encoding, base64 wire transport and Flutter decode are distinct from GPU-capable display presentation. Hardware/driver fallback is not observed by a headless test. The native mapped/shared-memory benchmark remains experimental; the later raw-frame path was adopted only after actual Windows transport parity and benchmark verification. The Preferences surface is a bounded in-app modal using shared Settings rather than a second native Flutter instance. The crash journal is file-level, not a whole-archive/multi-file transaction; interrupted unsaved in-memory edits cannot be recovered. Native storage operations preserve prior workspaces and pause migration for retained conflicting records. The approved Focus Carousel is the user-requested replacement for the older snapping perspective Cover Flow; Museum remains a separate gallery.

## Outstanding physical Windows acceptance

No physical Windows desktop/frame acceptance is established by the source audit. All runtime-facing features require representative physical verification. The following checklist covers the relevant item ranges, including the system/driver-dependent behavior that CI cannot certify:

| Scope | Physical acceptance on Windows x64 |
|---|---|
| WR-001–010, WR-139–142 | 1080p/1440p/4K/ultrawide; 100/125/150/200% DPI and per-monitor moves; title bar reachable after closing/maximizing/fullscreen/unplugging a monitor; stored panel widths and visibility. |
| WR-011–020, WR-164 | Actual Fluent materials/Segoe glyphs, Mica fallback, DWM accent updates, light/dark/high contrast and compact density; Android appearance unaffected. |
| WR-021–034, WR-093–114 | Real mouse/trackpad/pan/crop/menu/shortcut operation, Explorer/clipboard drop and Open With registrations, source vs destination history, shell Jump List, drag export to another app, no incorrect overwrite. |
| WR-035–052, WR-053–066 | Inspect original/proof across displays, synchronized zoom and crop grips, calibrated ruler and pixel fidelity, native detached window titles/focus, RGB/Lab/ink overlays and exact export parity. |
| WR-077–092, WR-131, WR-133–134, WR-145 | Large libraries, lazy thumbnails, browsing with arrows/touch/trackpad/mouse, Focus Carousel/Museum, responsive filtering/metadata, favourite and trash behavior, actual interactive delay under load. |
| WR-067–076, WR-115–126 | Auto top results and real progress/cancellation, batch >12 images, resume/ETA/pause, per-file exact PNG and filename collisions, taskbar and notifications on physical OS. |
| WR-127–138, WR-143–152 | Home/Editor and preview continuity, reduced motion, real frame timing and GPU adapter/driver/fallback, CPU utilization and memory/IPC measurements, high-DPI interactions and final parity. |
| WR-153–158 | Preferences focus/navigation/search at high text scale, real NTFS and removable volume restart/permission/lock/migration/power loss scenarios; verify original, retained recovery data and active portable workspace. |
| WR-159–163 | Stable release page, optional installer install/reinstall/uninstall with prior workspace preserved, Explorer associations, native toasts and Windows 11 Snap Layouts (maximize hover, Win+Z, F11 restoration). |
| WR-165–166 | Windows Narrator/NVDA, real UI Automation labels/value/actions across Home/Editor/Auto/Library/Preferences/Ready/native dialogs, no hidden or duplicated controls; diagnostic contents remain bounded and privacy-safe. |

Use the [Windows guide](windows.md) and the physical-specific documents linked from individual roadmap evidence. The signed APK/Windows release cadence is separate; no release was dispatched as part of this audit.


## Later WR-151 production transport follow-up

PR #677 preserves the streamed legacy writer as fallback and negotiates a bounded raw frame for eligible large previews. Exact Windows CI run [52650716582](https://github.com/Cinnamoni/OpenReflection/actions/runs/52650716582), [Windows job](https://github.com/Cinnamoni/OpenReflection/actions/runs/52650716582/job/162935039812): 40 equivalent alternating pairs. 836,088-byte fixture legacy/raw p50 11.351/1.955 ms, p95 16.687/2.435 ms, Java mean allocations 78,649/4,559 bytes, wire 1,114,874/836,174 bytes. 971,554-byte fixture p50 14.175/2.131 ms, p95 14.879/2.541 ms, Java mean allocations 78,656/4,568 bytes, wire 1,295,498/971,640 bytes. The 52,252-byte fixture stayed legacy (69,759 wire bytes both modes). These are hosted Windows transport measurements, not physical editor/frame/GPU measurements. Earlier streamed-reply and mapped-buffer measurements remain historical or fallback evidence.
