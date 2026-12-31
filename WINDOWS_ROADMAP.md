# Windows development roadmap (240 improvements)

WR-236 through WR-245 are reserved for later phases and excluded from the total.

**Phase 9** adds 20 Windows UI items under claim #703. The [previous audit](docs/windows-roadmap-audit.md) covers items 1–166 through Phase 8. Phase 9 evidence below distinguishes source coverage from physical acceptance.

Historical audit baseline: main commit `ae1f54b` (Auto quick compare accessibility, PR #529).
This is a source-level audit, not a claim of physical Windows verification.
The Android app remains authoritative for editor state, catalogue/profile IDs,
rendering, projects, Library, Auto, and workspace formats. Desktop widgets
compose the same controls and call the same state transitions. Native code
is restricted to Windows platform services. No proprietary APK/assets used.

Each phase must have its own PR, all checks green and a verified merge before
the next phase starts. Mark a change implemented only when its acceptance
criteria are present; retain partial entries rather than treating an adjacent
feature or a passing headless build as complete. Physical Windows testing is
required for dialog focus, monitor geometry/DPI, native chrome and input.

## Required work declarations

Every contributor, including automated workers sharing a GitHub account, must
claim the exact roadmap item numbers they intend to work on **before starting
implementation**. The implementation status table below records verified
outcomes; it is not the live assignment ledger.

1. **Check availability.** Read the latest main roadmap, [open claim issues](https://github.com/Cinnamoni/OpenReflection/issues?q=is%3Aissue+is%3Aopen+%22Windows+roadmap+claim%22)
   and [open pull requests](https://github.com/Cinnamoni/OpenReflection/pulls).
   Do not begin an item already claimed, being implemented in an open PR,
   or fully implemented. Claim only the smallest coherent set of items.
2. **Declare ownership.** Open one GitHub issue titled
   `[Windows roadmap claim] WR-025 — Short description`
   (list every exact `WR-NNN` ID in the title or body). Include the
   contributor/worker name and a unique task label (even if the GitHub
   account is shared), scope, intended branch, starting main commit, and
   acceptance checks. Set the claim to active and include an expiry in UTC
   (24 hours initially). Recheck open claims immediately after posting;
   if two workers claim the same item concurrently, the lower-numbered valid
   claim wins. Resolve overlap before changing files. An in-flight PR is also a
   reservation for the exact items it declares.
3. **Keep the claim current.** Comment with progress, any additional item
   requested (check availability first), blockers and a renewed expiry
   before it expires. Link the implementation PR in the claim. If a worker
   stops or hands off, explicitly release the claim and close the issue.
   An expired claim without active progress or an open PR may be reclaimed
   after checking its history; do not take over an in-flight PR.
4. **Declare the scope in each roadmap PR.** Include
   `Roadmap items: WR-NNN, ...` and `Claim: #<issue number>` in the PR
   description. Update only the relevant status/evidence rows;
   distinguish implemented, partial, and physical verification pending.
   Recheck main and other open PRs before merging. Do not merge unless
   the exact head and required checks are green, conflicts are resolved,
   and the combined main build is safe. Close the claim only after verified
   merge, or explicitly release it if unfinished. Leave genuinely partial
   work clearly marked for the next claimant.

Claim issues and PRs are the live, shared coordination record; no separate
roadmap commit or CI run is needed merely to claim or renew work. Existing
open PRs at adoption count as active claims for their explicitly declared
item numbers; their authors should add missing IDs before expanding scope.
Use the existing phase ordering and Android-first constraints; claims do
not authorize unrelated changes or bypass normal review and CI.

| # | Phase | Improvement | Status | Source evidence / remaining work |
|---:|---:|---|---|---|
| 1 | 1 | Dedicated responsive desktop layout | Phase 1 merged (CI green) | Wide responsive editor shell and compact fallback; desktop home widens. |
| 2 | 1 | Persistent left navigation sidebar | Phase 1 merged (CI green) | Desktop editor navigation and wider Home creation/navigation rail. |
| 3 | 1 | Right-hand adjustment inspector | Phase 1 merged (CI green) | Windows inspector hosts shared editor controls. |
| 4 | 1 | Larger central image workspace | Phase 1 merged (CI green) | Dedicated centre canvas and non-overlapping progress. |
| 5 | 1 | Resizable panels with draggable dividers | Phase 1 merged (CI green) | Drag dividers; minimum canvas preserved. |
| 6 | 1 | Collapsible adjustment categories | Phase 1 merged (CI green) | Inspector and active adjustment category can collapse. |
| 7 | 1 | Bottom filmstrip for recent images | Phase 1 merged (CI green) | Recent project filmstrip with shared thumbnails and safe reopen. |
| 8 | 1 | Full-screen distraction-free editing | Phase 1 follow-up — implemented, verification pending | Native borderless full-monitor editing (F11 / Escape), independent Focus view, minimal exit/control strip, original window and panel restoration, no recipe mutation. Physical Windows testing pending. |
| 9 | 1 | Remember window size and position | Implemented — physical Windows verification pending | Claim #603. V2 placement saves monitor, workspace and DPI, restores normal/maximized bounds and reads legacy V1. |
| 10 | 1 | Remember panel sizes and visibility | Phase 1 merged (CI green) | Desktop-only panel layout file, bounded values and atomic save. |
| 11 | 2 | Windows-specific Fluent Light theme | Phase 2 merged (CI green) | Opt-in Fluent-inspired light palette and rounded desktop controls; shared Android controls. |
| 12 | 2 | Windows-specific Fluent Dark theme | Phase 2 merged (CI green) | Opt-in Fluent-inspired dark palette and desktop control styling. |
| 13 | 2 | Follow Windows system theme automatically | Phase 2 merged (CI green) | Fluent System uses platform brightness and observes platform brightness changes. |
| 14 | 2 | Optional Mica or Acrylic window effects | Implemented for native chrome — physical verification pending | #605 opt-in Fluent Mica title bar via DWM on Windows 11 22H2+, standard fallback for unsupported systems, high contrast or disabled transparency. Flutter canvas remains opaque. #609 preserves the optional boolean across desktop restarts and rejects malformed values. |
| 15 | 2 | Segoe UI Variable typography | Implemented — physical verification pending | #605 DirectWrite family lookup, Segoe UI fallback and Fluent primary, body, title, list and button typography. Verify actual glyphs and weights on Windows. |
| 16 | 2 | Fluent-style desktop icons | Phase 2 follow-up — implemented, verification pending | Actual MIT-licensed Fluent UI System Icons in opt-in Windows Fluent styles; 207 app-authored Material glyph references mapped, preserving state, sizing, colour, RTL and semantic labels. Specialized NFC mark and framework-owned icons retain their original glyphs. Physical visual/font verification pending. |
| 17 | 2 | Native title bar and window controls | Existing source | Pinned Flutter runner has standard Win32 title bar and window controls. |
| 18 | 2 | Windows system accent colour support | Phase 2 follow-up — implemented, verification pending | DWM system colour with contrast correction, refreshed on startup, resume, brightness changes and native live colour notifications; opt-out and stale reply protection. Physical Windows verification pending. |
| 19 | 2 | Distinct professional accent for Pro Editor | Existing source | lib/main.dart (_proEditorActive), lib/design.dart (Pro palette). |
| 20 | 2 | Compact and comfortable interface density settings | Phase 2 merged (CI green) | Desktop-local Comfortable/Compact visual density switch. |
| 21 | 3 | Mouse-wheel image zoom | Phase 3 merged | Editor inspection wheel zoom anchored to the cursor; Frame retains crop semantics. Full preview already supported wheel zoom. |
| 22 | 3 | Space + drag to pan the image | Phase 3 merged | Space plus primary mouse drag pans proof inspection without modifying the recipe. |
| 23 | 3 | Middle-mouse-button panning | Phase 3 merged | Middle mouse drag pans proof inspection without modifying the recipe. |
| 24 | 3 | Right-click context menus throughout the app | Implemented — physical verification pending | #611 Home, Editor, Ready, saved photos, settings, adjustments and Library right-click actions. Proof retains its specialised menu. |
| 25 | 3 | Hover states for interactive elements | Implemented — physical verification pending | #611 Desktop theme hover and focus colours, high contrast variants and visible pane divider highlights supplement Material hover and resize cursors. |
| 26 | 3 | Tooltips with keyboard shortcuts | Implemented — physical Windows verification pending | Claim #557: matching Home/editor/Ready controls show current effective shortcut (including remaps), omit unassigned/unavailable chords, preserve Android and control labels. Actual desktop remap, disabled and hover regressions.  Home follow-up #922 moves remapped shortcut tokens below localized command labels at enlarged text, retaining the inline normal-scale hint, RTL token order and keyboard action. Home follow-up #1001 names each Recent artwork's Windows option button in its translated tooltip and accessibility metadata, leaving Android and the Library management menu unchanged. |
| 27 | 3 | Double-click sliders to reset values | Existing source | lib/controls.dart: precisionControl resets with double tap. |
| 28 | 3 | Scroll wheel adjustment of sliders | Phase 3 merged | Desktop adjustment wheel uses the existing exact value setter. |
| 29 | 3 | Shift modifier for fine adjustments | Phase 3 merged | Shift plus wheel uses single-step adjustments. |
| 30 | 3 | Editable numerical values beside sliders | Existing source | lib/controls.dart: exactValue dialog and numeric readout. |
| 31 | 3 | Marquee selection in Library | Phase 3 follow-up — implemented, verification pending | Windows mouse drag from empty browse-grid space draws a viewport-clipped rectangle and selects intersecting visible record IDs on release in grid/list/details; Ctrl/Shift adds, Escape/cancel/scroll/layout changes discard. Touch and narrow/Android interactions unchanged. Physical Windows input validation pending. |
| 32 | 3 | Ctrl/Shift multiple-item selection | Phase 3 merged | Ctrl toggle and Shift inclusive visible Library range selection. |
| 33 | 3 | Full keyboard navigation | Implemented — physical verification pending | #611 Reading-order traversal, keyboard context actions via Menu or Shift+F10 and focusable arrow-key pane resizing. Physical traversal audit pending.  Home follow-up #929 adds RTL-aware Left/Right and Home/End selection with focus following the selected artwork shelf, while retaining Tab/Enter, pointer and Android paths. |
| 34 | 3 | Customisable keyboard shortcuts | Phase 3 follow-up — implemented, verification pending | Windows-local shortcut bindings for desktop commands, with change, disable, reset, duplicate rejection and persistence. Shared command menu and guarded keyboard dispatcher use effective bindings; Ctrl+K remains the recovery route. Physical Windows input validation pending. |
| 35 | 4 | Side-by-side original and rendered preview | Phase 4 — implemented, verification pending | Dedicated Windows side-by-side original crop and approved rendered proof, using the renderer’s exact 1200 × 1600 pre-colour geometry and mat. Physical Windows validation pending. |
| 36 | 4 | Synchronised zoom and pan | Phase 4 — implemented, verification pending | Both independent panes share normalized image centre and physical-pixel magnification; wheel zoom and drag updates synchronize both. Physical Windows input validation pending. |
| 37 | 4 | Horizontal and vertical comparison modes | Phase 4 — implemented, verification pending | Side-by-side, stacked, left/right wipe and top/bottom wipe modes preserve the same read-only inspection state. Physical Windows validation pending. |
| 38 | 4 | Detachable preview window | Phase 4 — implemented, verification pending | Modeless live rendered proof updates only on approved final/display refresh, preserving native zoom, pan and monitor placement; explicitly frozen original/rendered comparison remains available. Physical Windows validation pending. |
| 39 | 4 | Second-monitor support | Phase 4 — implemented, verification pending | Open a detached snapshot on a non-owner display; native menu cycles connected displays, respects monitor work areas, handles DPI changes and falls back when no second display exists. Physical multi-monitor testing pending. |
| 40 | 4 | RGB and luminance histogram | Phase 4 — implemented, verification pending | Optional Windows comparison inspector measures all RGB bins and linear sRGB relative luminance from the actual full-sized displayed PNGs; background isolate scan. Physical Windows validation pending. |
| 41 | 4 | Six-pigment coverage histogram | Phase 4 — implemented, verification pending | Six-pigment coverage from the approved packed wire nibbles in shared Photo.codes order; independent of paper/lighting simulation. Physical Windows validation pending. |
| 42 | 4 | Highlight and shadow clipping indicators | Phase 4 — implemented, verification pending | Exact full-black/full-white counts and aligned cyan/magenta endpoint overlays, including intentional mat and pigment endpoints. Physical Windows validation pending. |
| 43 | 4 | Colour sampling with RGB and Lab readouts | Phase 4 — implemented, verification pending | Click either comparison image for paired native-coordinate RGB and CIE Lab D65 values from the displayed proof pixels. Physical Windows validation pending. |
| 44 | 4 | Navigator thumbnail for zoomed images | Phase 4 — implemented, verification pending | Optional zoomed navigator thumbnail shows the visible crop and synchronously re-centres both comparison views. Physical Windows validation pending. |
| 45 | 4 | Pixel-perfect 100% preview | Phase 4 — implemented, verification pending | 100% comparison magnification uses panel raster dimensions and device pixel ratio; nearest-neighbour display. Physical DPI validation pending. |
| 46 | 4 | Zoom presets from 10% to 400% | Phase 4 — implemented, verification pending | Dedicated inspection menu provides Fit and 10%, 25%, 50%, 75%, 100%, 150%, 200%, 300%, 400% presets plus wheel zoom; physical Windows validation pending. |
| 47 | 4 | Crop handles optimised for mouse input | Phase 4 — implemented, verification pending | Four mouse-only diagonal resize grips on the fixed-aspect Frame; zoom around the opposite corner with the existing shared crop, Fill constraint and undo semantics. Physical Windows validation pending. |
| 48 | 4 | Rule-of-thirds and composition overlays | Existing source | lib/main.dart: composition grid and framing controls. |
| 49 | 4 | Adjustment history panel | Phase 4 — implemented, verification pending | Docked inspector timeline with current, past and redo stages, bookmark indicators, direct stage restore and access to existing compare/bookmark/branch tools. |
| 50 | 4 | Multiple editing tabs | Phase 4 — implemented, verification pending | Session tabs retain independent persisted projects and undo/redo states; guarded save/reopen switches the single native working source, with close/new tab actions and keyboard shortcuts. #616 reveals the active tab on switch and resize, with a menu for overflow tabs. Physical Windows input verification pending. |
| 51 | 4 | Copy and paste adjustments between images | Phase 4 — implemented, verification pending | In-app clipboard copies global profile, colour and adjustment recipe; paste is one undoable change and leaves destination framing, simulation and local masks intact. |
| 52 | 4 | Reset individual adjustment categories | Existing source | lib/drawer.dart / lib/navigation.dart: reset section. |
| 53 | 7 | Dedicated pigment distribution inspector | Phase 7 — implemented, verification pending | Windows comparison Analysis offers an expandable whole-proof and interactive 3×3 distribution map from actual approved pigment indices, selected ink/region, exact counts and percentages with keyboard-focusable and labeled cells. Read-only; pigment visibility toggles, RGB analysis and comparison geometry remain independent. Physical Windows verification pending. |
| 54 | 7 | Individual pigment visibility toggles | Phase 7 — implemented, verification pending | Windows original/rendered comparison Analysis panel independently shows/hides the six approved wire pigments using a neutral gray mask on the rendered pane only. All-visible default/reset, exact geometry, zoom and clipping overlays retained; no recipe mutation. Native index validation and widget regression tests; physical Windows verification pending. |
| 55 | 7 | Dithering pattern magnifier | Existing source | lib/main.dart: loupe, 2×/4×/8× inspection. |
| 56 | 7 | Gamut warning overlay | Existing source | lib/lab.dart: source gamut warning. |
| 57 | 7 | Deep-shadow diagnostic overlay | Existing source | lib/inspection.dart: ShadowInspector. |
| 58 | 7 | Compare multiple colour tables simultaneously | Phase 7 — implemented, verification pending | Windows 2–4 distinct catalogue colour tables on fixed raw-proof recipes, guarded decoded apply and synchronized inspection; only the selected Color is applied. Physical Windows verification pending. |
| 59 | 7 | Compare multiple dithering methods simultaneously | Phase 7 — implemented, verification pending | Windows View / Dither options opens a dedicated Lab mode with 2–4 distinct labeled supported native methods, same crop, fixed recipe/raw ink proofs, synchronized inspection and only Dither applied on explicit decoded selection. Per-panel failure/retry, PC-98 guard, catalogue IDs and Android Lab retained. Physical Windows proof verification pending. |
| 60 | 7 | Interactive colour-table visualisation | Phase 7 — implemented, verification pending | Native read-only 9×9 LUT slice explorer with RGB channel and level controls, sample selection and numeric values; adaptive base and false-colour ink coordinates explicitly labelled. Physical Windows verification pending. |
| 61 | 7 | Paper simulation controls beside the preview | Phase 7 — implemented, verification pending | Wide Windows adjustment inspector offers live paper, lighting and viewing-distance controls using the existing display refresh path. Physical Windows verification pending. |
| 62 | 7 | Physical-size preview using monitor calibration | Phase 7 — implemented, verification pending | Windows original/rendered comparison offers opt-in physical size from a ruler-measured logical-pixel length and explicitly entered active panel diagonal; native monitor/DPI identity invalidates session calibration, including a straddling window. Fit, pixel-perfect 100%, pan and proof pixels remain independent. Physical ruler/monitor validation pending. |
| 63 | 7 | Viewing-distance simulation panel | Existing source | lib/navigation.dart: Simulation route. |
| 64 | 7 | Dedicated colour calibration workspace | Phase 7 — implemented, verification pending | Windows Colour calibration workspace offers chart review, explicit six-ink measured RGB entry through shared calibration validation, imported LUT and derivative base management, named saved calibration and export. Physical Windows verification pending. |
| 65 | 7 | LUT comparison and analysis interface | Phase 7 — implemented, verification pending | Side-by-side native table slices on a common input grid, selectable sample readouts and mean absolute RGB channel difference for RGB-target tables; no misleading distance for abstract ink coordinates. Physical Windows verification pending. |
| 66 | 7 | Render quality and performance statistics | Phase 7 — implemented, verification pending | Windows comparison Analysis includes objective aligned sRGB/linear-luma absolute error and 8×8 block error/contrast metrics computed off UI isolate, cached by accepted proof identity; real accepted full-render/cache/display-refresh stage and request timing with throughput only for measured computation. Read-only, no algorithm changes or estimated panel score; physical Windows performance verification pending. |
| 67 | 6 | Display all Auto suggestions simultaneously | Phase 6 — implemented, verification pending | Wide Windows Auto workspace lays out all returned candidates in a responsive grid; compact and Android retain the filmstrip. Physical Windows validation pending. |
| 68 | 6 | Responsive comparison grid | Phase 6 — implemented, verification pending | Responsive candidate grid wraps according to available width and retains selection, cached previews, and scrollable access at smaller heights. Physical Windows validation pending. |
| 69 | 6 | Expand any candidate into full-screen comparison | Phase 6 — implemented, verification pending | Each Windows candidate has a full-screen exact proof comparison entry seeded to that candidate, with existing zoom and other candidate selection. Physical Windows validation pending. |
| 70 | 6 | Sort by quality, saturation, detail or smoothness | Phase 6 — implemented, verification pending | Sort candidate cards by quality, mean preview HSV saturation, detail or smoothness; stable ranking tie-break, unavailable metrics last. Physical Windows validation pending. |
| 71 | 6 | Show detailed quality-score breakdown | Phase 6 — implemented, verification pending | Candidate score dialog reports all six available criteria plus overall quality and measured preview saturation; unavailable scores are identified. Physical Windows validation pending. |
| 72 | 6 | Compare selected candidates side by side | Phase 6 — implemented, verification pending | Windows exact-proof comparison defaults to simultaneous side-by-side panes with synchronized zoom and pan, retains split and other modes and guarded selection. Physical Windows validation pending. |
| 73 | 6 | Pin preferred candidates | Phase 6 — implemented, verification pending | Pin and unpin candidates by recipe identity within the Auto session; pinned cards remain first under every sort, including when revisiting prior suggestions. Physical Windows validation pending. |
| 74 | 6 | Generate additional variations | Phase 6 — implemented, verification pending | Explicit Generate variations menu uses the existing locked-control variation and scoring pipeline, with previous suggestions retained. Physical Windows validation pending. |
| 75 | 6 | Display render progress for each candidate | Phase 6 — implemented, verification pending | Windows candidate cards show pending preview, received preview or unavailable status; variation scoring shows queued, scoring, detailed check and scored per candidate. Physical Windows validation pending. |
| 76 | 6 | Apply suggestions without leaving the workspace | Phase 6 — implemented, verification pending | Windows Apply and exact pair selection commit through the shared editor render and undo path, keep the workspace open and reload candidate previews after the render. Physical Windows validation pending. |
| 77 | 5 | Explorer-style Library navigation | Phase 5 — implemented, verification pending | Wide Windows Library has a scrollable collection/album rail, accessible selected locations, breadcrumbs and existing Album-filter navigation. Shared search, sort, selection, views and narrow/Android behavior retained; physical Windows validation pending. |
| 78 | 5 | Adjustable thumbnail sizes | Phase 5 — implemented, verification pending | Wide Windows Library size menu offers compact, standard and large thumbnails; responsive bounded lazy grid, independent per-collection session preference, scroll anchor and selection preserved. Android and narrow Windows grid unchanged; physical Windows validation pending. |
| 79 | 5 | Grid, list and detailed views | Phase 5 — implemented, verification pending | Wide Windows Library offers separate Grid, List and Detailed presentations per collection; lazy anchored rows show names, dates and available record metadata, retaining shared selection and actions. Grid density, Android and narrow Windows behavior are unchanged; physical Windows validation pending. |
| 80 | 5 | Search projects by name | Existing source | lib/library.dart: search projects and albums. |
| 81 | 5 | Filter by profile, colour table and dithering | Existing source | lib/library.dart: filters from per-photo metadata. |
| 82 | 5 | Sort by date, name or last edited | Existing source | lib/library.dart: existing order and sorting. |
| 83 | 5 | Custom folders and collections | Existing source | lib/library.dart: Set album and album filtering. |
| 84 | 5 | Smart collections | Phase 5 — implemented, verification pending | Windows Library saved dynamic views use stable IDs, source collection, sort and live rating/label/favourite/sent/album/profile rules. Separate atomic local storage, create/edit/delete view only and independent ordinary album/search/selection state; narrow Windows control and Android unchanged. Physical Windows verification pending. |
| 85 | 5 | Star ratings and colour labels | Phase 5 — implemented, verification pending | Windows Library supports 0–5 stars and six named optional colour labels for stable project/favourite/sent identities, individual and selected-record actions, badges and rating/label sort and filters. Atomic local metadata is separate from favourites, recipes and workspace; Android unchanged. Persistence and widget regressions; physical Windows verification pending. |
| 86 | 5 | Multi-select batch operations | Existing source | lib/library.dart: selection mode and bulk action dock. |
| 87 | 5 | Drag images between collections | Phase 5 — implemented, verification pending | Wide Windows grid, list and detailed records drag to ordinary albums using Set album persistence. Smart rules and Trash remain protected. Physical Windows verification pending. |
| 88 | 5 | Image metadata inspector | Phase 5 — implemented, verification pending | Windows single-record Image metadata dialog shows available Library dates, size, album, rendering settings and classification read-only. #627 localizes the inspector labels and uses the Windows collection name without translating user text. Physical Windows verification pending. |
| 89 | 5 | Full-screen gallery slideshow | Phase 5 — implemented, verification pending | Wide Windows Library opens a read-only slideshow of the visible collection, requests native fullscreen with in-app fallback, offers keyboard/accessible controls, play/pause and 3/5/10-second decoded-proof dwell. Reduced-motion starts paused; latest-only serial proof loading and bounded decoded memory. Physical Windows fullscreen, timing and focus verification pending. |
| 90 | 5 | Desktop Cover Flow gallery | Implemented — physical Windows verification pending | User-approved flat Focus Carousel supersedes the older perspective Cover Flow (WR-133); stable keyed lazy cards, continuous mouse, touch and arrow navigation, and distinct Museum mode. Physical Windows verification pending. |
| 91 | 5 | Recently deleted folder | Existing source | lib/library.dart: Trash and recovery actions. |
| 92 | 5 | Virtualised thumbnail grid for large libraries | Existing source | lib/library.dart: GridView.builder, thumbnail cache and viewport anchors. |
| 93 | 3 | Drag images directly from File Explorer | Phase 3 merged | Native Explorer file-drop message routes a single image through the shared guarded import; physical verification pending. |
| 94 | 3 | Drag multiple images into Batch or Collage | Phase 3 merged | 2–12 dropped photos route to shared Collage or ready-stage Batch export; physical verification pending. |
| 95 | 3 | Paste images from the clipboard | Phase 3 merged | Native clipboard PNG or Windows bitmap import through the shared photo workflow; physical verification pending. |
| 96 | 3 | Copy rendered images to the clipboard | Phase 3 merged | Ctrl+C / Edit menu copies the approved exact six-colour PNG and a Windows bitmap without adding export history; physical verification pending. |
| 97 | 3 | Open With OpenReflection integration | Phase 3 follow-up — implemented, verification pending | Windows single-photo startup arguments use the shared guarded import; optional per-user installer advertises supported image types through OpenWithProgids without changing default handlers and removes its own registration on uninstall. Physical Explorer launch verification pending. |
| 98 | 3 | Associate .orlook and .orlut files with the app | Phase 3 — implemented, verification pending | Per-user Look and LUT Open With registrations preserve defaults; one supported absolute document opens the existing portable-look or EI41 import workflow, requires explicit naming or replacement consent, and never automatically renders or overwrites a same-name look. Interpreter, installer and native import regression tests. Physical Explorer verification pending. |
| 99 | 3 | Remember the last import directory | Implemented — physical verification pending | #612 Distinct Windows Shell history GUIDs for Open and source folders, isolated from Save and output folders. |
| 100 | 3 | Remember the last export directory | Implemented — physical verification pending | #612 Separate Save and output-folder histories via IFileDialog client GUIDs. Source folder browsing preserves destination history. |
| 101 | 3 | Reveal exported files in Explorer | Implemented — physical verification pending | #612 Explorer selection for last successful export and individual completed batch outputs via SHOpenFolderAndSelectItems. |
| 102 | 3 | Recent files in the Windows taskbar Jump List | Phase 3 — implemented, verification pending | Consistent AppUserModelID on runner, installer shortcut and file types; successful single-photo opens, supported exports and confirmed look/LUT imports submit guarded native shell links to the OS-managed Recent Jump List. No independent path history or ZIP/BIN links; native argument and worker regression tests. Physical taskbar verification pending. |
| 103 | 3 | Import entire image folders | Implemented — physical verification pending | #612 Top-level supported images sorted without following links. 1–12 use standard import, 13–256 use confirmed batch queue intake. Oversized folders rejected without truncation. |
| 104 | 3 | Export directly to a chosen default directory | Phase 3 follow-up | Optional local default directory and explicit File → Export to default folder; unique collision-safe filename, exact approved PNG. |
| 105 | 3 | Configurable export filename templates | Phase 3 follow-up | Windows-only filename prefix and [date]/[time] templates for PNG export; path traversal and reserved names rejected. |
| 106 | 3 | Drag exported images into other applications | Phase 3 — implemented, verification pending | Windows Home and Ready show a mouse drag handle for the last successful PNG export; native OLE supplies standard CF_HDROP file data with copy-only effect, preserving the original. Reject missing, unsupported or stale paths; cancel/click/touch and Android unchanged. Native payload and widget regression tests; physical external-app testing pending. |
| 107 | 3 | Traditional desktop menu bar | Phase 3 merged | Wide desktop menu bar invokes central shared command registry. |
| 108 | 3 | File, Edit, View, Image, Tools and Help menus | Phase 3 merged | File, Edit, View, Image, Tools and Help menus. |
| 109 | 3 | Searchable command palette | Phase 3 merged | Searchable command palette (Ctrl+K). |
| 110 | 3 | Searchable profiles and colour tables | Existing source | lib/options.dart / lib/editor_options.dart: searchable shared catalogue. |
| 111 | 3 | Customisable toolbar | Phase 3 follow-up — implemented, verification pending | Desktop quick-access toolbar can be shown or hidden, favourite actions reordered and layout reset, with Windows-local persistent preferences independent of palette order and favourite membership. Physical Windows validation pending. |
| 112 | 3 | Quick-access favourite tools | Phase 3 follow-up — implemented, verification pending | Up to six favourite commands selected through Help or the command palette, persisted locally; wide desktop quick-access strip and palette invoke the same guarded registry, with unavailable actions disabled. Physical Windows input validation pending. |
| 113 | 3 | Recently used commands | Phase 3 follow-up — implemented, verification pending | Bounded, deduplicated desktop-local command IDs persist across restarts; recent commands appear in the desktop menu and search palette, filter disabled commands, and ignore retired or malformed IDs. Physical Windows validation pending. |
| 114 | 3 | Context-sensitive menus | Implemented — physical verification pending | #611 Context-specific enabled command sets on Home, Editor and Ready, plus local item actions and keyboard invocation. Claim #903 follow-up: Recent Home project-specific pointer and keyboard context actions remain available in compact and wide layouts; Android independent. Physical Windows input remains pending. |
| 115 | 6 | Dedicated batch processing workspace | Phase 6 — implemented, verification pending | Dedicated Windows File → Batch processing workspace accepts an independent selection of up to 256 images and a destination folder; shared exact batch renderer writes collision-safe PNGs without changing the current edit. Physical Windows validation pending. |
| 116 | 6 | Persistent processing queue | Phase 6 — implemented, verification pending | Windows-local atomic queue retains paths, frozen recipes, catalogue identity and acknowledged terminal state; interrupted renders are explicitly marked on reopen rather than silently treated as completed. Physical Windows validation pending. |
| 117 | 6 | Per-image progress indicators | Phase 6 — implemented, verification pending | Each queue row shows actual queued, rendering, completed, failed or interrupted state; overall completed count and per-image rendering indicator reflect native acknowledgments. Physical Windows validation pending. |
| 118 | 6 | Pause, resume and cancel processing | Phase 6 — implemented, verification pending | Persistent pause after the active image, resume, cancel remaining work and cooperative native cancellation before file reservation; a write already committing is acknowledged as completed. Physical Windows validation pending. |
| 119 | 6 | Apply different profiles to individual images | Phase 6 — implemented, verification pending | Pending and paused Windows batch rows can independently choose a live available profile using the shared editor profile resolver; exact per-row recipe persists and retry retains it. Physical Windows validation pending. |
| 120 | 6 | Batch rename | Phase 6 — implemented, verification pending | Previewable batch output naming pattern with [source] and stable [index] placeholders, validated on Dart and native side; new collision-safe PNG filenames, never rename original input files. Physical Windows validation pending. |
| 121 | 6 | Export presets | Phase 6 — implemented, verification pending | Named Windows-local export presets store a frozen valid recipe, destination and naming pattern; create from a pending row, restore, apply to eligible pending rows, and delete without changing the editor or completed outputs. Physical Windows validation pending. |
| 122 | 6 | Export history | Existing source | lib/library.dart and desktop host: Exported history. |
| 123 | 6 | Estimated processing time | Phase 6 — implemented, verification pending | Windows batch displays an estimated remaining duration from acknowledged monotonic render/write timings; no ETA before a successful sample, elapsed active work subtracted, no fabricated percentage. Physical Windows validation pending. |
| 124 | 6 | Windows notification when processing finishes | Phase 6 — implemented, verification pending | A naturally completed nonempty batch requests one generic localized native toast (distinct error outcome) only after all terminal results are acknowledged durably; shared WR-162 opt-in, actual foreground/identity and OS notification-policy checks. Paused, cancelled and unacknowledged runs do not notify; persistent row results remain authoritative. Physical Windows notification display verification pending. |
| 125 | 6 | Taskbar progress indicator | Phase 6 — implemented, verification pending | Actual Windows ITaskbarList3 progress reflects persisted processed entries, indeterminate before first acknowledgement, paused state at the safe boundary, and clearing on completion, cancellation or workspace exit. Shell failure does not affect export. Physical Windows validation pending. |
| 126 | 6 | Export error reporting and retry controls | Phase 6 — implemented, verification pending | Batch rows expose export errors, interrupted state and explicit requeue/retry of failed, interrupted or cancelled items with their original valid recipe and collision-safe outputs; existing single export handling retained. Physical Windows validation pending. |
| 127 | 8 | Smooth Home-to-Editor transitions without flickering | Implemented — physical Windows verification pending | Claim #576: opaque Home/Editor handoff waits for decoded proof and refreshed Home; cached unchanged project thumbnails paint on the first return frame, new thumbnails load independently. Wide/compact Windows actual widget regressions cover Full, Off, reduced motion, Pro palette, delayed proof/index/release, and unchanged recipe/render counts. |
| 128 | 8 | Animated sidebar expansion | Implemented — physical Windows verification pending | Claim #550: navigation expands/collapses with interruptible eased width and clipped fade, stable scroll and artwork state; instant in Off/Minimal/system reduced motion; direct resizing and minimum proof width maintained. Actual desktop widget regressions. |
| 129 | 8 | Smooth adjustment-panel transitions | Implemented — physical Windows verification pending | Claim #590: desktop inspector opens/closes and reverses with bounded eased geometry, retains scroll and controls, hides pointer/focus/semantics while moving; section/history reveal one active control surface. Direct resizing and slider edits remain immediate; Off/Minimal/system reduced motion snap. Actual Windows editor widget regressions. |
| 130 | 8 | Crossfade between rendered previews | Implemented — physical Windows verification pending | Claim #599: Windows approved same-photo byte proof fades over the last opaque decoded proof; stable Image key/gapless decoding, latest frame authority and original snapshot bytes preserved. Drafts, continuous drag settlement, first photo, Off/Minimal/reduced motion snap; decode failure retains artwork with Retry. Actual editor pixel, interruption and stale decode regressions. |
| 131 | 8 | Animated Library thumbnail resizing | Implemented — physical Windows verification pending | Claim #580: explicit desktop thumbnail size changes ease matched visible cards from prior to new viewport geometry in one lazy grid, preserve anchor, selection and cached artwork; direct input or resize settles motion, Off/Minimal/system reduced motion instant. Actual Windows widget regressions verify dimensions, interruption and no redundant reads of retained cards. |
| 132 | 8 | Smooth inertial image zooming | Phase 8 — implemented, physical Windows verification pending | Claim #649: editor inspection wheel impulses accumulate to a bounded cursor-anchored logarithmic zoom with interruptible 140 ms settlement. Direct panning, crop, new render and reset cancel it; Off, Minimal and reduced motion apply the exact target immediately. Normalized viewport preserves region on resize, no native render or recipe edit. Full-screen Preview retains shared InteractiveViewer pinch/pan inertia and reset; dedicated comparison retains direct synchronized read-only zoom. Widget regressions cover exact scale, reversal, cursor, policy and render neutrality; physical wheel/trackpad validation pending. |
| 133 | 8 | Desktop-optimised Cover Flow animations | Phase 8 — implemented, physical Windows verification pending | Claim #621: the approved flat Focus Carousel supersedes perspective Cover Flow; stable keyed lazy cards follow continuous primary mouse/touch input, arrow retarget and gesture takeover, with small 2D scale only and selection/actions committed at rest. Adaptive/Minimal preserve basic navigation, Off/system reduced motion settle navigation; Museum remains a separate two-axis gallery. Actual Library regressions cover normal/fullscreen, RTL/large text, midpoint identity, decode bounds, no redundant proof reads or writes, and live Windows system-motion changes. Physical mouse, trackpad and visual verification pending. |
| 134 | 8 | Skeleton loading placeholders | Existing source | lib/workbench.dart: library loading placeholder. |
| 135 | 8 | Subtle hover animations | Phase 8 — implemented, verification pending | Desktop command hints and pane divider hover/focus transitions animate a tint/indicator within unchanged hit targets; reduced motion and continuous edits snap. Physical Windows verification pending. |
| 136 | 8 | Follow Windows reduced-motion preference | Phase 8 — implemented, verification pending | #642 Native Windows client-area animation policy queried at startup, resume and settings change; shared motion policy disables effects even in Full mode, with stale reply and Flutter accessibility fallback. Physical OS settings verification pending. |
| 137 | 8 | Avoid animations during continuous image adjustments | Phase 8 — implemented, verification pending | Desktop shell freezes any in-flight panel reveal during continuous edits, disables panel toggles/divider input, resumes once settled; shared adjustment controls and approved proof behavior retained. Physical Windows verification pending. |
| 138 | 8 | Non-blocking progress overlays | Phase 8 — implemented, physical Windows verification pending | Claim #662: ordinary Windows preview keeps its fixed progress gutter and previous proof while edits remain available; stale render replies cannot replace the newest proof. Indeterminate progress announces rendering without a false 0% in reduced motion, including the compact workspace. Auto retains its measured progress, deliberate interaction lock and explicit Cancel; Android unchanged. Held-render widget regressions, physical playback verification pending. |
| 139 | 1 | Proper high-DPI support | Implemented — physical Windows verification pending | Claim #603. Per-monitor Flutter logical layout with DPI-aware restoration and simulated 100/125/150/200% widget tests. |
| 140 | 1 | Per-monitor DPI scaling | Implemented — physical Windows verification pending | Claim #603. Per-monitor runner scaling and monitor-relative restore with DPI conversion, device lookup and surviving display fallback. |
| 141 | 1 | Responsive 1080p, 1440p and 4K layouts | Implemented — physical Windows verification pending | Claim #603. Home and editor display matrix covers 1080p, 1440p and 4K with stable recipe and render count. Home follow-up #886 retains the desktop rail, vertical artwork grid and thumbnail sizing at 200% text when space permits, preserving compact fallback, RTL and density choices. |
| 142 | 1 | Ultrawide monitor layouts | Implemented — physical Windows verification pending | Claim #603. Panoramic Home expands to 2400 logical pixels and up to 12 columns. Editor and Home tested in simulated 3440 and 5120 widths. |
| 143 | 8 | Efficient rendering during window resizing | Implemented — physical Windows verification pending | Claim #664: responsive workspace and compact fallback reflow the same approved PNG and normalized inspection without native render/draft/snapshot work. A reproducible 150-frame widget resize sweep (90 wide, 60 compact; 1×/1.25×/2× simulated DPI) retained the exact byte-buffer identity, recipe and visible geometry, with zero added native requests. 29 focused Windows/Android resize and inspection tests passed. Physical Windows frame pacing and multi-monitor validation pending. |
| 144 | 8 | GPU-accelerated preview presentation | Implemented — physical Windows verification pending | Claim #676: existing pinned Flutter Windows ANGLE/D3D11-capable compositor retains decoded proof and reuse layer during presentation transforms. Actual 1200×1600 proof regression at three simulated DPI scales: 120 transform frames, zero decoded-image paint callbacks or native render/draft/snapshot requests; nonzero filter-change positive control. Existing crossfade and resize tests preserved. No redundant boundary or new native renderer; Java remains CPU/PNG. See [compositor evidence and physical acceptance](docs/windows-proof-compositor.md). |
| 145 | 8 | Background thumbnail generation | Implemented — physical Windows verification pending | Claim #669: Windows host reuses the shared Android saved-thumbnail bounded-admission queue for saved and project thumbnails; at most one admitted onto the existing worker while ordinary editor tasks proceed. Real mixed 12-thumbnail host workload: interactive settings request queued behind 12→1, every thumbnail retained exact PNG and order. Existing deterministic 89→1 queue check, retry/reject and full backend smoke passed; no extra threads or cache/renderer changes. Physical Windows wall latency pending. |
| 146 | 8 | Debounced live slider rendering | Existing source | lib/main.dart / lib/controls.dart: debounced drafts. |
| 147 | 8 | Progressive preview resolution | Existing source | lib/editor_render_budget.dart: draft/final resolutions. |
| 148 | 8 | Adaptive preview quality during interaction | Existing source | lib/editor_render_budget.dart: adaptive render budget. |
| 149 | 8 | Configurable memory budget | Phase 8 — implemented, verification pending | #634 Windows-local 16/32/64/128 MiB decoded-image cache limit, default 32 MiB, native persistence and malformed-value fallback. Evictable Flutter cache only; live proofs, Java computation and Android unchanged. Physical Windows memory and interaction verification pending. |
| 150 | 8 | Desktop CPU utilisation settings | Implemented — physical Windows verification pending | Claim #666: Windows-local Auto/1–4 parallel render thread cap (caller included, bounded by hardware, Power saving retains stricter cap), native persistence/readback, independent-range concurrency and exact packed proof parity. Android and serial diffusion unchanged; physical Windows performance validation pending. |
| 151 | 8 | Avoid unnecessary Java-to-Flutter image copies | Implemented — physical Windows verification pending | Claims #668/#675: measured actual streamed Base64 Java/Dart baseline vs bounded raw PNG frame; negotiate single large preview payload, exact byte ownership, legacy fallback, stale/request and process-death handling. Windows CI 40 pairs: large proofs p50 14.036→3.015 and 17.362→3.273 ms, p95 22.329→3.689 and 18.032→3.718 ms; see docs/windows-preview-transport.md. Physical end-to-end editor/GPU timing pending. |
| 152 | 8 | Benchmark native shared-memory preview transport | Phase 8 — implemented, verification pending | Reproducible Java producer and independent consumer compare equivalent PNG JSON/Base64 pipe and file-backed mapped transport with owned-buffer copy, SHA-256 parity, p50/p95, throughput, reply bytes and Python traced allocations. Local Linux 40 pairs: 5.908 vs 0.763 ms median; production unchanged. See docs/windows-preview-transport.md. Actual Windows/Dart end-to-end benchmark pending. |
| 153 | 8 | Dedicated desktop Preferences window | Phase 8 — implemented, verification pending | Claim #654: Wide Windows Settings opens a bounded in-app Preferences modal hosting the existing shared Workspace, with shared focus/navigation, guarded save/reload, motion policy and live resize/search. Narrow and Android routes unchanged; no second native Flutter engine. Physical Windows focus and sizing verification pending. |
| 154 | 8 | Searchable settings | Phase 8 — implemented, verification pending | #640 Shared live Settings index links to actual category and highlighted row; includes Windows radio choices, descriptions, translated labels and memory aliases; excludes unavailable platform features. Widget navigation and no-write regression, physical Windows verification pending. |
| 155 | 8 | Configurable workspace location | Phase 8 — implemented, verification pending | Windows Storage settings explicitly schedule a copy into a new workspace folder on next startup. Exclusive locks, validated non-overlapping paths, flushed staged files, no-replacement directory move and atomic pointer commit preserve the original. Unavailable active location blocks startup; collisions/migration errors retain data and pending intent. Native restart/collision/relocation regressions; physical Windows storage verification pending. |
| 156 | 8 | Configurable cache location | Phase 8 — implemented, verification pending | Windows Storage settings schedule a new separate cache folder on restart; old cache remains untouched, default cache stays within workspace and portable mode keeps cache local. Native validation and persistence. Native restart/collision/relocation regressions; physical Windows storage verification pending. |
| 157 | 8 | Portable application mode | Phase 8 — implemented, verification pending | Explicit portable mode copies workspace into an executable-relative data folder, writes a portable marker only after successful copy, and moves with the application folder. Leaving portable mode requires a new workspace copy; prior data retained. Native window placement is OS-local. Native restart/collision/relocation regressions; physical Windows storage verification pending. |
| 158 | 8 | Automatic workspace recovery after crashes | Implemented — physical Windows verification pending | Claim #673: desktop AtomicFile prepares flushed internal writes with a relative, validated journal and SHA-256 prior/staged fingerprints and prior modification timestamp. Startup under exclusive lock replays only complete unchanged destinations, recognizes committed replacements, preserves conflicts/partial/malformed material and pauses pending migrations if review is needed. Project source precedes metadata; external exports and Android unchanged. Native restart/rollback/conflict and widget warning regressions. File-level recovery, not a whole-archive transaction or physical power-loss guarantee; see [storage recovery](docs/windows.md#interrupted-workspace-writes). |
| 159 | 8 | Windows-specific update interface | Implemented — physical Windows verification pending | Claim #648: on-demand Windows Settings release check, running build version, stable versioned Windows ZIP/Setup metadata and explicit official browser link; inaccessible/malformed/network states never imply current, no auto download/install or Android updater changes. |
| 160 | 8 | Optional Windows installer | Phase 8 — implemented, physical Windows verification pending | Optional per-user x64 Setup EXE from the exact portable payload; in-place reinstall and uninstall without workspace removal. Stable releases only; interactive Windows verification pending. CI [52628103021](https://github.com/Cinnamoni/OpenReflection/actions/runs/52628103021) passed build, install, reinstall, Start menu registration and uninstall preservation checks. |
| 161 | 8 | Start menu integration | Phase 8 — implemented, physical Windows verification pending | Installer creates the current user Start menu shortcut and uninstall registration; verifies target, working directory and removal. Physical Windows verification pending. CI [52628103021](https://github.com/Cinnamoni/OpenReflection/actions/runs/52628103021) passed build, install, reinstall, Start menu registration and uninstall preservation checks. |
| 162 | 8 | Native Windows notifications | Phase 8 — implemented, verification pending | Opt-in Windows native WinRT toast submission for successful single PNG exports when the application is inactive. Checks installed shortcut AUMID, OS/user notification policy and actual foreground process; unavailable/blocked/failed falls back to existing local notice. Generic localized text only; persisted setting, no batch or Android changes. Physical toast delivery/policy verification pending. |
| 163 | 8 | Windows Snap Layout compatibility | Phase 8 — implemented, verification pending | Pinned generated runner retains native overlapped caption, maximize and sizing controls with no custom nonclient hit test. Fullscreen exit restores Snap-eligible chrome and original placement; native style and geometry regression. Physical Windows 11 maximize-hover, Win+Z and monitor verification pending. |
| 164 | 8 | Accessible high-contrast mode | Existing source | lib/design.dart: shared high contrast mode. |
| 165 | 8 | Screen-reader support | Implemented — physical Windows verification pending | Claim #671: Windows proof split controls announce bounded percentage and increase/decrease actions, comparison navigator announces centre and supports directional semantic/keyboard pan, and panel widths expose bounded adjustable values only when available. Existing route focus, Library and Auto semantics retained; no inspection-triggered render or recipe changes. Five labels localized in nine languages; actual semantic-action and accessibility regressions. See [physical Narrator/NVDA acceptance](docs/windows.md#desktop-screen-reader-acceptance). |
| 166 | 8 | Desktop diagnostic and log viewer | Phase 8 — implemented, verification pending | #646 Windows Help → Desktop diagnostics shows a bounded 128-entry session log of renderer request timings and result status, with explicit copy and clear. No raw stderr, paths, payloads or exception text retained. Unit/widget tests; physical Windows verification pending. |
| 167 | 9 | Command surfaces | Source implemented, physical checks pending | Removed repeated Home and Tools actions from the inspector rail. The app bar, File menu and shortcuts share existing commands. See windows_desktop_commands_test. |
| 168 | 9 | Windows appearance | Source implemented, physical checks pending | DesktopStorage detects a newly created default directory. DesktopHost seeds Fluent System once and tests reopening with and without a settings file. Existing installations keep their chosen or shared style. |
| 169 | 9 | Workspace navigation | Source implemented, physical checks pending | The destination picker links Home, Library, Editor, Batch and Transfer. Library restores collection and offsets. Batch uses session page storage. See windows_library_navigation_test. |
| 170 | 9 | Snapped layouts | Source implemented, physical checks pending | At widths of 900–1079 logical pixels with adequate height and text space, navigation starts collapsed. Wide preferences remain separate. Narrower windows retain the compact editor. See windows_desktop_workspace_test and windows_resize_render_neutrality_test. |
| 171 | 9 | Grouped adjustments | Source implemented, physical checks pending | The inspector exposes simultaneous sliders, whole-number fields, reset, single steps and wheel adjustment. Shift selects a fine wheel step. See windows_adjustment_panel_motion_test. |
| 172 | 9 | Canvas tools | Source implemented, physical checks pending | The scrolling canvas toolbar exposes original comparison, proof, split pinning, crop, grid, loupe and E Ink simulation through existing editor operations. See windows_editor_workflow_test. |
| 173 | 9 | Document and filmstrip state | Source implemented, physical checks pending | Active tabs show save status. DesktopHost validates and stores small, medium and large thumbnail heights. See windows_tab_visibility_test and windows_editor_workflow_test. |
| 174 | 9 | Proof and save status | Source implemented, physical checks pending | The status area shows panel dimensions, profile, zoom outside framing, render state and write acknowledgement. Older save replies cannot clear newer edits. See windows_nonblocking_progress_test and windows_editor_workflow_test. |
| 175 | 9 | Desktop dialogs | Source implemented, physical checks pending | DesktopFormDialog keeps actions outside the scrolling body. The Auto preferences keyboard test opens with Enter, dismisses with Escape and checks focus restoration. Windows release-access removal inherits the shared scrollable form; short RTL/200% text confirmation and cancel remain reachable, with explicit mocked acknowledgement before credential removal (claim #908). Library trash, permanent purge and smart-view removal confirmations use the bounded form, safe default cancel focus and explicit permanent-error styling (claim #935); actual Library route tests cover short RTL, keyboard cancellation and exact confirmed writes. |
| 176 | 9 | Desktop tool presentation | Source implemented, physical checks pending | Shared tools use a bounded desktop dialog on Windows. Android retains its original modal sheet options. See library_storage_handoff_motion_test and settings_theme_handoff_motion_test. |
| 177 | 9 | Keyboard and validation | Source implemented, physical checks pending | Invalid values retain focus and display the allowed range. Escape or blur discards unsubmitted input. Submission uses the shared edit guard. See windows_adjustment_panel_motion_test. |
| 178 | 9 | Command menus | Source implemented, physical checks pending | Menu rows reserve icon space and show shortcut bindings, section separators, active checks and disabled explanations. See windows_desktop_commands_test. |
| 179 | 9 | Auto launch | Source implemented, physical checks pending | Separate run and preferences actions expose goal, depth, lock count and review mode when space allows. The preferences dialog retains the shared acknowledgement guard. |
| 180 | 9 | Auto progress | Source implemented, physical checks pending | The editor retains the previous proof and cancellation action. The Windows display adds elapsed time to the existing stage and reported candidate counts. See auto_status_handoff_test. |
| 181 | 9 | Auto workspace | Source implemented, physical checks pending | Drag the divider or use its semantic actions to resize a wide proof and grid. Double-click resets the width. The action dock stays separate from sorting and scrolling. See windows_auto_workspace_test. |
| 182 | 9 | Candidate inspection | Source implemented, physical checks pending | An expandable inline view shows the available six criteria and edits relative to the current image. Pinning, full comparison and refinement remain available. The grid test checks for extra renders and scores. |
| 183 | 9 | Output destinations | Source implemented, physical checks pending | The Ready menu groups PNG export, phone-assisted frame sending, clipboard copy and batch export. Existing command guards and the current project are rechecked after dismissal. |
| 184 | 9 | Connection information | Source implemented, physical checks pending | The Windows phone dialog shows configured pairing, selected private address, Bluetooth mode and recovery guidance. Pairing configuration alone does not establish a live link. See phone_tap_dialog_test. |
| 185 | 9 | Transfer stages and measurements | Source implemented, physical checks pending | WindowsTap counts completed packet writes. The UI reports written bytes, average KiB/s and a time estimate after enough progress. Only a frame acknowledgement enters the accepted stage. See windows_phone_tap_poll_test and phone_tap_dialog_test. |
| 186 | 9 | Completion and recovery | Source implemented, physical checks pending | Successful local exports offer Reveal when a path is available. Export errors offer Retry. Transfer retains the proof for retry or resend, with transfer details, desktop diagnostics and return to editing available. See windows_notifications_test and phone_tap_dialog_test. |
| 187 | 9 | Compact Windows header (#738) | Physical checks pending | Combine favourites and menu, move single-document controls into the toolbar and reserve the tab strip for multiple documents at standard desktop sizes. See windows_editor_workflow_test. |
| 188 | 9 | Desktop Settings (#743) | Physical checks pending | Persistent category list, compact preferences, independent mouse scrolling, Ctrl+F search, F6 navigation and keyboard selection. Large-text desktop navigation expands the rail when the detail workspace still fits; narrow logical windows retain the single-pane fallback. See windows_settings_search_test and windows_preferences_motion_test. |
| 189 | 9 | Windows x64 rendering (#746) | Source implemented, physical measurements pending | Automatic uses up to six threads for large independent stages. Parallel Skipper shadow passes and straight ARGB bulk copies retain pixel parity. See DesktopRender, DesktopHost self-test and windows_cpu_budget_test. |
| 190 | 9 | Desktop Quick and Pro workflows (#749) | Physical checks pending | Quick exposes photo selections. Pro exposes contextual tools and properties. Direct frame/dither controls, F6 pane focus, normal wheel scrolling and modified-wheel adjustments. See windows_editor_navigation_test. |
| 191 | 9 | Default derivative base and independent startup animation (#753) | Implemented — physical checks pending | New preferences resolve to Skipper Balanced (stable ID 42), explicit choices preserved. Shared startup toggle with persisted native gating, archive round trip and focused tests. |
| 192 | 9 | Windows UI consistency (#855) | Physical checks pending | UIPRINCICPLES, desktop_visual.dart and windows_ui_principles_test.dart cover shared control geometry, fields, headings and menu surfaces. Check DPI, keyboard and native focus on Windows.  Home follow-up #938 uses inherited desktop outlined commands for favourite looks with 8 px wrap gaps, enlarged label wrapping and preserved keyboard/mouse import; Android retains touch chips. |
| 193 | 9 | Windows spacing and alignment (#858) | Physical checks pending | _WinSpace, DesktopFormDialog and windows_spacing_test.dart cover command and Save heights, inspector state, Home and Library gutters, headings and short RTL forms. Compare to 408c7c9. Verify Windows mixed DPI, high contrast, keyboard, pointer and native dialog focus on hardware. Saved Library comparison follow-up (claim #918) uses a 300–480 px text-aware report rail with a 640 px artwork workspace, vertical fallback and shared spacing; independent selection/keyboard/Android tests. |
| 194 | 9 | Windows editor control sizes and placement (#861) | Physical checks pending | windows_editor_placement_test.dart checks Quick/Pro header targets, tab stability through Undo and Redo, selector columns, zoom and rail bounds from 760 to 1440 logical pixels. Verify pointer and keyboard targeting on mixed-DPI Windows displays. |
| 195 | 9 | Home and Library scroll reversal (#868) | Physical checks pending | windows_thumbnail_return_test.dart checks decoded artwork with stalled reads across 240 projects or saved photos. Home discoverability follow-up #892 adds one idle interactive thumb in the existing trailing artwork gutter, with a shared controller and no duplicate automatic scrollbar. `windows_home_scrollbar_test.dart` covers mouse drag, wheel reversal, short and compact shelves, simulated DPI and RTL; physical wheel and scrollbar verification pending. |
| 196 | 9 | Windows artwork storage and memory settings (#868) | Physical checks pending | DesktopArtworkCache and windows_cache_budget_test.dart cover persistent previews, render caching, clearing, disk limits and decoded RAM settings. Measure warm scrolling and low disk space on Windows. |
| 197 | 9 | Align Windows typography and icon columns (#941) | Physical checks pending | test/windows_hierarchy_test.dart and full CI. Verify Windows DPI and input on hardware. |
| 198 | 9 | Unify Windows interaction colours and list density (#941) | Physical checks pending | test/windows_interaction_palette_test.dart and full CI. Verify Windows DPI and input on hardware. |
| 199 | 9 | Stabilise Windows Home loading and editor save feedback (#941) | Physical checks pending | test/windows_loading_geometry_test.dart and full CI. Verify Windows DPI and input on hardware. |
| 200 | 9 | Enforce Windows visual regression checks (#941) | Physical checks pending | test/windows_visual_matrix_test.dart and full CI. Verify Windows DPI and input on hardware. |
| 201 | 10 | Command cursors (#950) | Physical checks pending | test/windows_command_interaction_test.dart and workflow CI. |
| 202 | 10 | Hover during continuous edits (#950) | Physical checks pending | test/windows_command_interaction_test.dart and workflow CI. |
| 203 | 10 | Tooltip timing and shortcuts (#950) | Physical checks pending | test/windows_command_interaction_test.dart and workflow CI. |
| 204 | 10 | Context action ordering (#950) | Physical checks pending | test/windows_command_interaction_test.dart and workflow CI. |
| 205 | 10 | Keyboard menu anchoring and focus return (#950) | Physical checks pending | test/windows_command_interaction_test.dart and workflow CI. |
| 206 | 10 | Palette scroll restoration (#950) | Physical checks pending | test/windows_palette_continuity_test.dart and workflow CI. |
| 207 | 10 | Command selection continuity (#950) | Physical checks pending | test/windows_palette_continuity_test.dart and workflow CI. Home follow-up #1012 reveals keyboard-focused shelves in RTL as well as LTR and preserves the focused unselected shelf through horizontal reflow; explicit selection continues to reveal its own shelf. Baseline assertion reproduced in CI. |
| 208 | 10 | Inspector and history workspace memory (#950) | Physical checks pending | test/windows_palette_continuity_test.dart and workflow CI. |
| 209 | 10 | Describe undo and redo targets (#950) | Physical checks pending | test/windows_palette_continuity_test.dart and workflow CI. |
| 210 | 10 | Cancel and focus restoration (#950) | Physical checks pending | test/windows_palette_continuity_test.dart and workflow CI. |
| 211 | 10 | Context-specific tools (#950) | Physical checks pending | test/windows_task_groups_test.dart and workflow CI. |
| 212 | 10 | Shared menu and palette terminology (#950) | Physical checks pending | test/windows_task_groups_test.dart and workflow CI. |
| 213 | 10 | Remove duplicate Ready export and labels (#950) | Physical checks pending | test/windows_task_groups_test.dart and workflow CI. |
| 214 | 10 | Prioritise edit and file actions (#950) | Physical checks pending | test/windows_task_groups_test.dart and workflow CI. |
| 215 | 10 | Task-based menu sections (#950) | Physical checks pending | test/windows_task_groups_test.dart and workflow CI. |
| 216 | 10 | Announce artwork loading (#950) | Physical checks pending | test/windows_feedback_recovery_test.dart and workflow CI. |
| 217 | 10 | Actionable empty searches (#950) | Physical checks pending | test/windows_feedback_recovery_test.dart and workflow CI. |
| 218 | 10 | Recover failed reads and copy operations (#950) | Physical checks pending | test/windows_feedback_recovery_test.dart and workflow CI. |
| 219 | 10 | Notification severity and dismissal (#950) | Physical checks pending | test/windows_feedback_recovery_test.dart and workflow CI. |
| 220 | 10 | Interaction recovery regression checks (#950) | Physical checks pending | test/windows_feedback_recovery_test.dart and workflow CI. |
| 221 | 11 | Centre filmstrip badges (#961) | Physical checks pending | test/windows_detail_test.dart and workflow CI. |
| 222 | 11 | Inset and outer corner hierarchy (#961) | Physical checks pending | test/windows_detail_test.dart and workflow CI. |
| 223 | 11 | Consistent chrome edges (#961) | Physical checks pending | test/windows_detail_test.dart and workflow CI. |
| 224 | 11 | Menu and dialog elevation (#961) | Physical checks pending | test/windows_detail_test.dart and workflow CI. |
| 225 | 11 | Fractional display scale rules (#961) | Physical checks pending | test/windows_detail_test.dart and workflow CI. |
| 226 | 11 | Recover Compare canvas space (#961) | Physical checks pending | test/windows_original_render_compare_test.dart and workflow CI. |
| 227 | 11 | Quiet simulation header (#961) | Physical checks pending | test/windows_original_render_compare_test.dart and workflow CI. |
| 228 | 11 | Neutral Editor and Compare surrounds (#961) | Physical checks pending | test/windows_original_render_compare_test.dart and workflow CI. |
| 229 | 11 | Stable comparison framing (#961) | Physical checks pending | test/windows_original_render_compare_test.dart and workflow CI. |
| 230 | 11 | Distraction-free comparison and focus controls (#961) | Physical checks pending | test/windows_original_render_compare_test.dart and workflow CI. |
| 231 | 11 | Workspace breakpoints (#961) | Physical checks pending | test/windows_viewport_policy_test.dart and workflow CI. |
| 232 | 11 | Panel limits and preferred widths (#961) | Physical checks pending | test/windows_viewport_policy_test.dart and workflow CI. |
| 233 | 11 | Continuous panel adaptation (#961) | Physical checks pending | test/windows_viewport_policy_test.dart and workflow CI. |
| 234 | 11 | Portrait and ultrawide workspace (#961) | Physical checks pending | test/windows_viewport_policy_test.dart and workflow CI. |
| 235 | 11 | DPI and divider preference round trips (#961) | Physical checks pending | test/windows_viewport_policy_test.dart and workflow CI. |
| 246 | 11 | Windows workspace screenshot regression (#961) | Physical checks pending | test/windows_workspace_snapshot_test.dart and workflow CI. |
| 247 | 11 | Pane spacing and alignment (#961) | Physical checks pending | test/windows_workspace_snapshot_test.dart and workflow CI. |
| 248 | 11 | Inline style detection (#961) | Physical checks pending | test/windows_workspace_snapshot_test.dart and workflow CI. |
| 249 | 11 | Clipping and overlap checks (#961) | Physical checks pending | test/windows_workspace_snapshot_test.dart and workflow CI. |
| 250 | 11 | Windows UI quality report (#961) | Physical checks pending | test/windows_workspace_snapshot_test.dart and workflow CI. |

## Phase 9 verification

The test names in the table refer to Dart tests under `test/`. DesktopHost self-tests cover appearance migration, layout validation, exact PNG output and packed proof parity. The Flutter resize sweep compares approved bytes, recipe and request counts across 150 frames at simulated scale factors of 1, 1.25 and 2.

Physical acceptance remains open for Windows 10 and 11, native snapping and mixed-monitor scaling from 100% to 200%, ultrawide displays, light, dark, system and high-contrast appearance, reduced motion, focus traversal, keyboard, mouse, precision trackpad and screen reader use. Check actual folder reveal and notifications on Windows. Use an Android phone and Skipper frame to check pairing, measured throughput, cancellation, retries, explicit acceptance and panel refresh. A simulated bridge response cannot verify a physical transfer.

## Outstanding-item audit — 2026-12-29

Rechecked the 166-item checklist after PR #538 (main `3ecf295`).
Before this follow-up: 63 implemented/existing, 45 partial, 58 planned.
Item #8 closes a source-level implementation gap; after this change the
counts were 64 implemented/existing, 44 partial, 58 planned. The Phase 2
follow-up for #18 updates these to 65 implemented/existing, 43 partial,
58 planned. The icon follow-up for #16 updates these to 66 implemented/existing,
42 partial and 58 planned. Implemented does not mean physically verified.

Prioritize missing or incomplete functionality in earlier phases before
adding later-phase work. In particular:

- Phase 1: #9, #139–142 still require physical placement, DPI and display
  verification. Do not relabel these solely because an automated build passed.
- Phase 2: #14 uses the native title bar only, keeping artwork opaque.
  Verify the effect and fallback on Windows. #16 now uses the actual Fluent icon font for app-authored controls.
  #15 actual font rendering requires physical verification.
- Phase 3: #24–26, #31, #33–34, #97–98, #102–103, #106, #111–114: finish
  desktop input/accessibility, shortcuts, native shell and file integration.
  #99–101 need physical shell verification.
- Phase 4: #38, #47 and #49–51 have source implementations in the
  editor workflow follow-up; complete automated and physical Windows
  verification before treating the phase as finished.

## Phase 1 verification

- Geometry, persisted-panel parsing, resize/collapse, narrow and high-text fallback tests.
- Windows runner uses the pinned Flutter template and saves window placement locally.
- Local shared Java compilation and headless rendering/storage smoke test passed, including desktop preference round-trip and rejected invalid writes.
- CI compile and tests are required; no actual physical monitor verification yet.

- Native fullscreen follow-up: F11 enters/exits fullscreen, Escape exits,
  full-screen controls and focus are independent, and persisted panel sizes
  and the pre-fullscreen WINDOWPLACEMENT remain authoritative. Widget tests
  cover platform acknowledgment/failure and render-recipe invariance.
  Physical monitor/DPI/chrome and taskbar verification is required.

- Phase 1 merged in PR #530 at 36029d9; GitHub Actions 52547266654 passed all 18 applicable jobs. Signing/publishing intentionally skipped on PR.

## Phase 2 verification

- Desktop-only style/density preferences and system-colour contrast tests. Android theme and portable workspace keys unchanged. PR #607 added opt-in native Mica title bars and DirectWrite typography detection (CI 52618801423, 18 applicable jobs passed). Physical material, font and window verification remain outstanding.

- Live accent follow-up: native DWM notification updates the opt-in Fluent
  accent without requiring a focus change or app restart. Widget tests cover
  opt-out, invalid/unavailable native values, out-of-order replies and no
  render/recipe mutations; physical OS notification testing remains pending.

- Fluent icon follow-up: Windows Fluent styles use a pinned MIT-licensed Fluent
  icon set with state-aware regular/filled glyphs, semantic labels, sizes and
  direction preserved; Shared/Android retain Material icons. Native NFC and
  framework-owned symbols remain unchanged. Physical glyph verification pending.

- Phase 2 merged in PR #531 at 6d5a721; GitHub Actions 52548573617 passed all applicable jobs.

## Phase 3 verification

- Targeted command palette, shortcut, wheel inspection and range-selection tests. Shell associations, configurable shortcuts, and additional Windows shell integration remain outstanding.
- Phase 3 merged in PR #532 at 21c7fa0; GitHub Actions 52550800311 passed all applicable jobs.
- Follow-up: native clipboard / Explorer drop path routing, rejected input tests, malformed clipboard preservation and exact PNG parity. Interactive clipboard and Explorer interoperability require real Windows verification.

- Clipboard and Explorer integration merged in PR #533 at e2c0a7d; GitHub Actions 52552961945 passed all 18 applicable jobs. Three local headless desktop smoke runs: 3.25s, 3.03s and 3.40s (median 3.25s; not interactive Windows latency).
- Folder / export follow-up adds folder enumeration, filename validation, preference round-trip and collision-safe exact PNG tests. Native dialog and actual export interaction require physical Windows verification.

- Folder / export follow-up merged in PR #534 at `104199f247303f340ebcbb4d57bd831ab13ffc62` (tested head `212259c0f66ea255f999701ee16a36bc9d1930ac`); [GitHub Actions 52554192915](https://github.com/Cinnamoni/OpenReflection/actions/runs/52554192915): all 18 applicable jobs succeeded, signing and publishing skipped. WR-104/105 are implemented at source level; WR-103 was partial at #534. [PR #614](https://github.com/Cinnamoni/OpenReflection/pull/614) subsequently added confirmed batch intake for 13–256 images ([18 passing jobs](https://github.com/Cinnamoni/OpenReflection/actions/runs/52622472227)). Native dialogs and export interaction still require physical Windows verification.
- Shortcut-aware tooltips (WR-026), PR #571, merged at `c7166265bdd9812c8a45bb8ae8798b24dcc485a2`; [Actions 52589851369](https://github.com/Cinnamoni/OpenReflection/actions/runs/52589851369): 18 successful jobs, signing/publishing skipped.
- Library marquee selection (WR-031), PR #575, merged at `79dbc4ad139ad75e3a797c143670939e1cce01be`; [Actions 52591732884](https://github.com/Cinnamoni/OpenReflection/actions/runs/52591732884): 18 successful jobs, signing/publishing skipped.
- Explorer photo Open With (WR-097), PR #582, merged at `8b0d6f594565a8b321842d64f1432b0ef9dce340`; [Actions 52597163578](https://github.com/Cinnamoni/OpenReflection/actions/runs/52597163578): 18 successful jobs, signing/publishing skipped. Physical Explorer launch and association verification remain pending.

## Phase 4 incremental verification

- First inspection slice: Windows View/context menu opens read-only Original versus Rendered using the existing split viewport. The source remains unprocessed and is not yet crop-matched; the two images must not be presented as pixel-aligned when framing differs.
- Second inspection slice: the Windows host encodes a copy of the approved geometry cache, before colour processing, with the current mat preserved. Independent side-by-side and stacked previews, split wipes, shared pan, wheel zoom and physical-pixel zoom presets replace the initial uncropped comparison. Invalid proof dimensions are rejected instead of stretched.
- Third inspection slice: optional proof analysis includes 256-bin RGB and linear-luminance histograms, exact wire-pigment coverage, endpoint clipping indicators and overlays, paired RGB/Lab D65 samples, and a synchronized navigator. Counts include the full frame, including borders; clipping endpoints can be intentional in a dithered proof.
- Fourth inspection slice: native modeless detached snapshot windows with read-only single/pair presentation, synchronized native pixel zoom/pan, connected-display placement and cycling, work-area/DPI handling, and an explicit frozen snapshot title. Live updates and physical Windows monitor/input verification are still pending.
- Fifth editor workflow slice: session-scoped live approved proof refresh without
  focus/zoom changes, four mouse crop grips, the docked undo/redo timeline,
  save-and-reopen editor tabs, and an undoable global adjustment clipboard.
  Frozen pair snapshots remain explicit; live windows stop following a project
  when it is replaced or closed. Inactive tabs do not keep native source buffers.
  Local verification: 12 focused Flutter tests, dependency/licence audit,
  and native viewport geometry tests passed. Full GitHub CI and physical
  Windows verification are separate requirements.
- Neither the shared renderer nor Android project, recipe, LUT or profile state is changed. Confirm source and proof decode, dialog focus, and physical Windows presentation/DPI before declaring this milestone complete.

