# Android development roadmap (20 primary improvements, six phases)

**Status as of 30 December 2026.** All six phases have merged source changes. Android stays portrait-locked. Physical checks and hardware measurements are deferred by the maintainer.

**Source audit baseline:** [`ec5dedbb17ae0cc69960edb9d63f62e74f47c92a`](https://github.com/Cinnamoni/OpenReflection/commit/ec5dedbb17ae0cc69960edb9d63f62e74f47c92a), 2026-12-30. The detailed UI audit was made at `91d11db`; a final main comparison verified that the intervening merge changed only Windows update presentation and its regression test. This is a source-level audit, not a device benchmark or a claim of physical Android acceptance. The six phases and AUI IDs preserve the preceding Android UI audit. This document is independent of, and complements, [WINDOWS_ROADMAP.md](WINDOWS_ROADMAP.md).

## 1. Goals and boundaries

Make OpenReflection a polished, touch-first, canvas-centric image preparation and transfer application. Quick Edit should help a new user reach a good frame result rapidly; Pro Edit should make the existing advanced controls discoverable without turning a phone into a cramped desktop. Use familiar mobile editing interaction patterns, not copies of proprietary interfaces, artwork, icons or assets. Preserve OpenReflection's lilac Quick and teal Pro identity, Material 3 foundation, calibrated proof workflow and local-first project storage.

- Keep Android authoritative for shared recipes, stable catalogue/profile IDs, rendering, projects, Library, Auto and workspace formats. Reuse shared state transitions and components, not fork the renderer or duplicate business logic. Do not change Windows behavior by accident.
- Keep Skipper Balanced the default opening recipe and derivative base (audit internal legacy names rather than renaming stable IDs); preserve existing explicit user choices, preset migrations, imported LUTs, calibration, history and workspace/archive interoperability.
- For presentation-only changes, the same source, recipe, calibration and render configuration must produce byte-identical final output (including the approved 1200 × 1600 raster and packed transfer payload); compare canonical pixel bytes and wire bytes, plus PNG bytes when the encoder is deterministic. Display simulation, loupe, zoom, UI layout, theme and navigation must never mutate the recipe or start an unnecessary render or save. Draft-resolution policy may change only under AUI-14; final rendering must remain identical.
- Maintain permission boundaries, share/import/export and Bluetooth/NFC safety, explicit confirmation preferences, stale-result protection, cancellation, accessibility, localisation/RTL, project save/restore and native device support. No new dependency without licence and provenance review per [CONTRIBUTING.md](CONTRIBUTING.md).
- Retain the current Android 12/API 31 minimum, Android build configuration and transfer hardware requirements unless the maintainer approves a separate scope change. No layer system, new LUT or new image algorithm is part of this roadmap.
- Improvements are incremental. Use the existing widgets, rendering bridge, motion policy and error handling where possible. No broad rewrite of `lib/main.dart`, editor state or native host.

## 2. Historical baseline before implementation

The table describes the original starting point. Current implementation evidence appears in section 4.

| Area | Existing source and coverage | Remaining opportunity |
|---|---|---|
| Editor chrome | `lib/main.dart`, `lib/drawer.dart`, `lib/navigation.dart`, `lib/controls.dart`: three drawer stops, five categories, precision entry, +/- and reset, modified markers, haptics, Undo/Redo | Nominal compact drawer is 70 + 100 + 80 + 4 = 254 logical pixels at normal text scale before constraints/status; collapsed drawer retains 70. Expose core actions with less chrome and less modal navigation. |
| Quick/Pro | `lib/navigation.dart`, `lib/design.dart`, `lib/editor_options.dart`: same five-category rail, different visibility and accents; mode switch under Tools | Distinct ergonomics, not merely more options or a different accent. |
| Live editing | `lib/editor_options.dart`, `lib/options.dart`, `lib/audition.dart`: live options, searchable catalogue, favourite options, thumbnail sizes, comparison previews, live audition | Standard options sheet uses 0.69 height factor (0.92 on short screens); catalogue 0.92 or full-height in compact conditions. Keep the proof visible while changing frequently used values. |
| Proof and gestures | `lib/main.dart`, `lib/gallery.dart`, `lib/inspection.dart`, `lib/proof.dart`: immersive preview, pin A and split, hold-original, zoom/pan, loupe, framing | Clear distinction between read-only inspection and editing crop; discoverable comparison tools; gesture conflict tests. |
| Large screens | `android/app/src/main/AndroidManifest.xml` locks FlutterHome, share editor and other activities to portrait; `lib/desktop_workspace.dart` selects the drawer for all non-Windows editors; `lib/workbench.dart` has a narrow/wide Home adaptation | Orientation, adaptive touch layout, restoration and insets; allow safe landscape by testing host and specialist routes, not just changing a manifest attribute. |
| Home/Library | `lib/workbench.dart`, `lib/gallery.dart`, `lib/library.dart`: Home shelves, recent/favourite/sent, project actions, search/filter, albums, selection, carousel/museum and trash | Improve density, actionable browsing and expanded use of height/width; preserve collection identities and existing gallery modes. |
| Settings | `lib/settings.dart`, `lib/design.dart`, `lib/desktop_visual.dart`: searchable categorized index, recent settings, Dark/Light/OLED, high contrast, startup animation and Off/Minimal/Adaptive/Full motion choices | Contextual access, system brightness, optional Android visual and interaction preferences, larger-screen presentation. |
| Android native integration | `android/app/src/main/java/org/openreflection/handoff/FlutterHome.java`: ACTION_OPEN_DOCUMENT, ACTION_CREATE_DOCUMENT, sharing; manifest API 31/34; `lib/main.dart` uses SafeArea and AppBar overlay styling | Photo Picker as an additional import option, robust system bars/cutouts/IME/predictive-back compatibility. Do not remove document sources or share pathways. |
| Rendering and lifecycle | `lib/editor_render_budget.dart`, `lib/animation_policy.dart`, `lib/main.dart`, `lib/workbench.dart`: adaptive 120/300/600 px drafts, 300/600 settled drafts, latest-only request handling, bounded caches, project autosave, history and pin/split persistence | Refresh-aware pressure policy and device profiling; activity recreation does not yet serialize all presentation state with the project. |

## 3. Required work declarations

Use the same coordination model as the Windows roadmap, with Android-specific IDs. The issue/PR tracker is the live assignment ledger; the roadmap records verified outcomes, not temporary ownership.

1. **Check availability.** Read the latest main versions of both roadmaps, [open Android claims](https://github.com/Cinnamoni/OpenReflection/issues?q=is%3Aissue+is%3Aopen+%22Android+roadmap+claim%22), [open Windows claims](https://github.com/Cinnamoni/OpenReflection/issues?q=is%3Aissue+is%3Aopen+%22Windows+roadmap+claim%22) and [all open PRs](https://github.com/Cinnamoni/OpenReflection/pulls). Check both exact IDs and functional/file overlap with shared Flutter/native code, including work without roadmap IDs. Never start claimed, implemented, or in-flight work.
2. **Claim before editing.** Open one issue titled `[Android roadmap claim] AUI-01 — Short description`. Include every exact parent ID (AUI-01 through AUI-20), checklist scope, unique worker/task label even when sharing an account, intended branch, base commit, dependency/evidence check, acceptance checks and active expiry in UTC (24 hours initially). The checklists are implementation steps, not independently claimable IDs: claiming a parent reserves all its steps. Claim the smallest coherent group, normally one parent or closely related parents of the current phase.
3. **Recheck immediately.** Lower-numbered valid issue wins simultaneous duplicate claims. Resolve functional overlap with other Android or Windows workers before editing; a distinct ID does not grant ownership of overlapping changes. Open implementation PRs reserve the exact declared IDs; contact the author rather than take over an active PR. Expired/abandoned claims can be reclaimed only after verifying history, no active progress and no open implementing PR.
4. **Keep ownership current.** Link the PR promptly, post progress, blockers and updated expiry before expiry. Check availability before adding scope. If stopped or handed off, explicitly release unfinished work and close the issue (or transfer it with agreement and record the new owner). Never silently abandon an active claim.
5. **PR scope and merge.** Each implementation PR must state `Roadmap items: AUI-XX, ...`, `Claim: #<issue number>`, changed paths, test evidence, rendering parity and physical verification status. Update only touched roadmap rows with status and links. Rebase/reconcile against latest main and check concurrent PRs, especially Windows. Merge only when reviewed and all applicable checks on the exact head are green, conflicts resolved and no unsafe combined changes; verify merged main and close the claim only after verified completion, or explicitly release unfinished scope. Do not merge a failed or pending check merely because a different head passed.
6. **Phase gates.** Follow phase ordering. Each phase has separate PR(s); a phase may be split into small coherent claimed groups. Do not begin the next phase until the previous phase's required implementation and regression gates have passed on merged main. Remaining physical checks must be explicitly recorded; any safety-critical or blocking device failure must be addressed before advancing. If hardware is unavailable, obtain maintainer agreement to defer a documented physical gate; no claim of physical acceptance. AUI-14 baseline measurement starts in Phase 1, but renderer policy changes are Phase 6 implementation. Tests, accessibility and performance are requirements throughout, not deferred to Phase 6.

### Claim issue template

```text
[Android roadmap claim] AUI-01 — Short description
Worker / unique task:
Roadmap items: AUI-01
Checklist scope:
Starting main SHA:
Dependencies and overlapping Android/Windows claims/PRs:
Branch:
Acceptance and test commands:
Status: active
Expires UTC: YYYY-MM-DD HH:MM (24h initially)
Implementation PR:
Progress / blockers:
```

## 4. Status and phase index

Implemented means the source changes for the approved scope merged with successful CI. Every row still awaits physical verification. Checked tasks record source or automated coverage. Open tasks include deferred device work and checks that need additional evidence. The acceptance criteria below remain the standard for physical sign-off.

| ID | Phase | Improvement | Priority | Status | Dependencies |
|---|---:|---|---|---|---|
| AUI-01 | 1 | Compact editing drawer and canvas | Critical | Implemented · Compact drawer and snap geometry · [#784](https://github.com/Cinnamoni/OpenReflection/pull/784), [#788](https://github.com/Cinnamoni/OpenReflection/pull/788), [#791](https://github.com/Cinnamoni/OpenReflection/pull/791) | — |
| AUI-02 | 1 | Persistent non-modal adjustment panels | Critical | Implemented · Persistent adjustments and existing undo path · [#784](https://github.com/Cinnamoni/OpenReflection/pull/784), [#788](https://github.com/Cinnamoni/OpenReflection/pull/788), [#791](https://github.com/Cinnamoni/OpenReflection/pull/791) | AUI-01 |
| AUI-08 | 1 | Stable toolbar geometry | High | Implemented · Reserved toolbar slots · [#784](https://github.com/Cinnamoni/OpenReflection/pull/784), [#788](https://github.com/Cinnamoni/OpenReflection/pull/788), [#791](https://github.com/Cinnamoni/OpenReflection/pull/791) | — |
| AUI-09 | 1 | Remember category adjustments | High | Implemented · Project and mode isolation · [#788](https://github.com/Cinnamoni/OpenReflection/pull/788), [#810](https://github.com/Cinnamoni/OpenReflection/pull/810) | AUI-02 |
| AUI-03 | 2 | Touch-first Quick Edit workspace | Critical | Implemented · Quick rail and profile actions · [#794](https://github.com/Cinnamoni/OpenReflection/pull/794) | AUI-01, AUI-02, AUI-08, AUI-09 |
| AUI-07 | 2 | Discoverable Quick/Pro entry | High | Implemented · Mode indication and direct switching · [#794](https://github.com/Cinnamoni/OpenReflection/pull/794), [#820](https://github.com/Cinnamoni/OpenReflection/pull/820) | AUI-08, AUI-03 |
| AUI-10 | 2 | Faster profile/preset access | High | Implemented · Current, recent, favourites and saved looks · [#794](https://github.com/Cinnamoni/OpenReflection/pull/794); readable long Android Home favourite look names · [claim #1060](https://github.com/Cinnamoni/OpenReflection/issues/1060) | AUI-03 |
| AUI-04 | 3 | Purpose-built Pro Edit workspace | Critical | Implemented · Expanded Pro tools · [#797](https://github.com/Cinnamoni/OpenReflection/pull/797); accessible Mixer adjustment labels follow-up · [claim #907](https://github.com/Cinnamoni/OpenReflection/issues/907) | AUI-02, AUI-07 |
| AUI-11 | 3 | Dithering-method comparisons | High | Implemented · Native A/B, retry and guarded apply · [#812](https://github.com/Cinnamoni/OpenReflection/pull/812) | AUI-04 |
| AUI-12 | 3 | Consistent proof gestures and loupe | High | Implemented · Inspection gestures, zoom retention and pin resize · [#797](https://github.com/Cinnamoni/OpenReflection/pull/797), [#812](https://github.com/Cinnamoni/OpenReflection/pull/812), [#818](https://github.com/Cinnamoni/OpenReflection/pull/818), [#825](https://github.com/Cinnamoni/OpenReflection/pull/825); enlarged colour comparison labels follow-up · [claim #917](https://github.com/Cinnamoni/OpenReflection/issues/917); Android Auto preview accessible zoom · [claim #1014](https://github.com/Cinnamoni/OpenReflection/issues/1014); Android full-screen proof accessible zoom · [claim #1036](https://github.com/Cinnamoni/OpenReflection/issues/1036) | AUI-04 |
| AUI-05 | 4 | Safe landscape and resizing | Critical | Implemented · Portrait resize, landscape deferred · [#800](https://github.com/Cinnamoni/OpenReflection/pull/800), [#818](https://github.com/Cinnamoni/OpenReflection/pull/818) | AUI-12; enablement gate AUI-13, AUI-20 |
| AUI-06 | 4 | Tablet/foldable adaptive layouts | Critical | Implemented · Adaptive touch panes and fold avoidance · [#800](https://github.com/Cinnamoni/OpenReflection/pull/800), [#818](https://github.com/Cinnamoni/OpenReflection/pull/818); enlarged-text wide Home artwork workspace · [#939](https://github.com/Cinnamoni/OpenReflection/pull/939) | AUI-05 layout preparation |
| AUI-13 | 4 | Restore editor presentation state | High | Implemented · Validated project presentation · [#802](https://github.com/Cinnamoni/OpenReflection/pull/802), [#818](https://github.com/Cinnamoni/OpenReflection/pull/818) | AUI-05 layout preparation, AUI-06 |
| AUI-20 | 4 | Edge-to-edge and system insets | Medium | Implemented · Edge-to-edge request and safe insets · [#802](https://github.com/Cinnamoni/OpenReflection/pull/802), [#818](https://github.com/Cinnamoni/OpenReflection/pull/818) | AUI-05 layout preparation, AUI-06 |
| AUI-15 | 5 | Library browsing and thumbnail density | High | Implemented · Touch grid density and anchor remapping · [#805](https://github.com/Cinnamoni/OpenReflection/pull/805); Android Recent artwork trailing RTL action · [#921](https://github.com/Cinnamoni/OpenReflection/pull/921); Android Recent project-specific action labels · [#931](https://github.com/Cinnamoni/OpenReflection/pull/931); full-size Android saved Home Library heading · [#954](https://github.com/Cinnamoni/OpenReflection/pull/954); localised Home artwork pager semantic range · [claim #1051](https://github.com/Cinnamoni/OpenReflection/issues/1051); full compact Recent Library heading touch target · [claim #1068](https://github.com/Cinnamoni/OpenReflection/issues/1068) | AUI-06 |
| AUI-16 | 5 | Contextual and adaptive Settings | Medium | Implemented · Editor destinations and adaptive Settings · [#805](https://github.com/Cinnamoni/OpenReflection/pull/805), [#816](https://github.com/Cinnamoni/OpenReflection/pull/816), [#823](https://github.com/Cinnamoni/OpenReflection/pull/823); enlarged category heading follow-up · [claim #936](https://github.com/Cinnamoni/OpenReflection/issues/936) | AUI-06, AUI-04 |
| AUI-17 | 5 | System theme and optional dynamic colours | Medium | Implemented · System theme and optional accent · [#805](https://github.com/Cinnamoni/OpenReflection/pull/805), [#820](https://github.com/Cinnamoni/OpenReflection/pull/820) | AUI-16 |
| AUI-18 | 5 | Handedness and haptic preferences | Medium | Implemented · Independent hand placement and haptics · [#805](https://github.com/Cinnamoni/OpenReflection/pull/805), [#820](https://github.com/Cinnamoni/OpenReflection/pull/820), [#823](https://github.com/Cinnamoni/OpenReflection/pull/823) | AUI-16 |
| AUI-19 | 5 | Android Photo Picker integration | Medium | Implemented · Opt-in Photo Picker and Files fallback · [#805](https://github.com/Cinnamoni/OpenReflection/pull/805), [#820](https://github.com/Cinnamoni/OpenReflection/pull/820) | AUI-15, AUI-13 |
| AUI-14 | 6 | Refresh-aware rendering and final polish | High | Implemented · Refresh-aware draft policy, hardware measurements deferred · [#808](https://github.com/Cinnamoni/OpenReflection/pull/808) | Prior phase gates |

| Phase | Primary items | Implemented in approved scope | Physically verified |
|---|---:|---:|---:|
| 1 · Workspace | 4 | 4 | 0 |
| 2 · Quick | 3 | 3 | 0 |
| 3 · Pro | 3 | 3 | 0 |
| 4 · Adaptive | 4 | 4 | 0 |
| 5 · Integration | 5 | 5 | 0 |
| 6 · Performance | 1 | 1 | 0 |
| Total | 20 | 20 | 0 |

### Automated evidence by implementation PR

| Change | Tested PR head | Successful workflow |
|---|---|---|
| [#784](https://github.com/Cinnamoni/OpenReflection/pull/784) | [`855617ffce`](https://github.com/Cinnamoni/OpenReflection/commit/855617ffcec87722009b844fec3a594cd0e4c996) | [Run 52815648710](https://github.com/Cinnamoni/OpenReflection/actions/runs/52815648710) |
| [#788](https://github.com/Cinnamoni/OpenReflection/pull/788) | [`59f7c06d76`](https://github.com/Cinnamoni/OpenReflection/commit/59f7c06d76f0bef1b4ee42fc3ebca62743388d58) | [Run 52817520857](https://github.com/Cinnamoni/OpenReflection/actions/runs/52817520857) |
| [#791](https://github.com/Cinnamoni/OpenReflection/pull/791) | [`44bc602b9b`](https://github.com/Cinnamoni/OpenReflection/commit/44bc602b9bce2b3bb5701cf86b9d484751994891) | [Run 52820674368](https://github.com/Cinnamoni/OpenReflection/actions/runs/52820674368) |
| [#794](https://github.com/Cinnamoni/OpenReflection/pull/794) | [`a02f09a46f`](https://github.com/Cinnamoni/OpenReflection/commit/a02f09a46f550b879b917c1c67ed5e3694f540ab) | [Run 52821692330](https://github.com/Cinnamoni/OpenReflection/actions/runs/52821692330) |
| [#797](https://github.com/Cinnamoni/OpenReflection/pull/797) | [`dd160e619d`](https://github.com/Cinnamoni/OpenReflection/commit/dd160e619d98417eb6c3467a18c75be724171c7d) | [Run 52822815742](https://github.com/Cinnamoni/OpenReflection/actions/runs/52822815742) |
| [#800](https://github.com/Cinnamoni/OpenReflection/pull/800) | [`f42f7393e4`](https://github.com/Cinnamoni/OpenReflection/commit/f42f7393e4058d51e28201e514f5e235071ce180) | [Run 52824112239](https://github.com/Cinnamoni/OpenReflection/actions/runs/52824112239) |
| [#802](https://github.com/Cinnamoni/OpenReflection/pull/802) | [`5a5fce1d64`](https://github.com/Cinnamoni/OpenReflection/commit/5a5fce1d644075aca600bbbca27cf3b261561c20) | [Run 52825463522](https://github.com/Cinnamoni/OpenReflection/actions/runs/52825463522) |
| [#805](https://github.com/Cinnamoni/OpenReflection/pull/805) | [`f9880992b0`](https://github.com/Cinnamoni/OpenReflection/commit/f9880992b0de173b13de002ca35fc57f73b116ed) | [Run 52828246988](https://github.com/Cinnamoni/OpenReflection/actions/runs/52828246988) |
| [#808](https://github.com/Cinnamoni/OpenReflection/pull/808) | [`935a0008c1`](https://github.com/Cinnamoni/OpenReflection/commit/935a0008c131b97f4dbcecec9152ad8a42ab4d9e) | [Run 52829416442](https://github.com/Cinnamoni/OpenReflection/actions/runs/52829416442) |
| [#810](https://github.com/Cinnamoni/OpenReflection/pull/810) | [`c4a1c9984f`](https://github.com/Cinnamoni/OpenReflection/commit/c4a1c9984f02482b22c7f786178121456b14903e) | [Run 52830853344](https://github.com/Cinnamoni/OpenReflection/actions/runs/52830853344) |
| [#812](https://github.com/Cinnamoni/OpenReflection/pull/812) | [`76c4cdb655`](https://github.com/Cinnamoni/OpenReflection/commit/76c4cdb6550da3f9322f3074daaada998bb81371) | [Run 52832822718](https://github.com/Cinnamoni/OpenReflection/actions/runs/52832822718) |
| [#816](https://github.com/Cinnamoni/OpenReflection/pull/816) | [`70ae09f9d2`](https://github.com/Cinnamoni/OpenReflection/commit/70ae09f9d2fa30744d831b713212ae27dd779492) | [Run 52833219995](https://github.com/Cinnamoni/OpenReflection/actions/runs/52833219995) |
| [#818](https://github.com/Cinnamoni/OpenReflection/pull/818) | [`011a28846b`](https://github.com/Cinnamoni/OpenReflection/commit/011a28846b27e68219334ea6ee51c28ef62a1891) | [Run 52833491914](https://github.com/Cinnamoni/OpenReflection/actions/runs/52833491914) |
| [#820](https://github.com/Cinnamoni/OpenReflection/pull/820) | [`1b3a4cdad7`](https://github.com/Cinnamoni/OpenReflection/commit/1b3a4cdad7b5f66634fa5cc153b17735d579fda1) | [Run 52833979818](https://github.com/Cinnamoni/OpenReflection/actions/runs/52833979818) |
| [#823](https://github.com/Cinnamoni/OpenReflection/pull/823) | [`b4c53c5c24`](https://github.com/Cinnamoni/OpenReflection/commit/b4c53c5c2445f49a89f18f9c7839ae96a508ef8c) | [Run 52834966675](https://github.com/Cinnamoni/OpenReflection/actions/runs/52834966675) |
| [#825](https://github.com/Cinnamoni/OpenReflection/pull/825) | [`4a936694a4`](https://github.com/Cinnamoni/OpenReflection/commit/4a936694a405d15137e303f1523b586ca4c3f785) | [Run 52835636020](https://github.com/Cinnamoni/OpenReflection/actions/runs/52835636020) |

### What the checks establish

- **Workspace.** `editor_drawer_motion_test.dart` checks compact and folded heights, Home position, proof bounds, adjustment recall and render counts. The 320 dp accessibility test exercises 200% text. Look for `Android geometry` in the Flutter job logs for synthetic drawer, large-text and Auto traces. The existing precision and no-op history suites cover edits separately from presentation changes.
- **Quick.** The profile control opens All, Recent, Favourites or saved looks. Mode changes use the same preference handler in Tools and in the expanded drawer. The drawer test switches twice without a render. Catalogue tests cover selection, failed previews and stale results.
- **Pro.** Dither audition filters supported IDs, excludes PC-98 and reuses the source and baseline recipe. Android requests a 1200-wide ink proof in one session slot. The drawer test compares two methods with a nonidentity transform, cancels, retries a failed proof and applies once. The resize test covers a pinned and unpinned proof. The original-hold regression checks focus interruption, cancellation and the three-second accessible preview. The split control exposes adjustment actions, and the original control offers a native zoom action outside Frame.
- **Adaptive.** The resize test crosses 600, 840, 1024 and 1200 dp and a short 640 × 360 window. The manifest retains portrait for FlutterHome, shared imports, calibration, review and Main. Presentation version 1 stores a bounded local record keyed by project and mode. It excludes transfers, picker grants and transient overlays. Process death and real system bars remain device checks.
- **Android integration.** Density uses the existing lazy grid and anchor logic. Settings tests exercise an expanded-to-compact transition and control placement. System brightness, optional Android accent, haptics and hand placement stay outside photo recipes. API 33+ can use Photo Picker for single photos and collages. Files remains available by switching off the preference and on unsupported devices.
- **Performance.** `editor_render_budget_test.dart` exercises 60, 90 and 120 Hz, invalid rates and hysteresis. The cache limits, preview scheduler and final renderer are separate from the interactive draft budget. Device throughput, memory use and thermal behavior are unmeasured.

### Geometry and contrast

These logical sizes are calculated from the layout at normal text scale, zero system insets, idle Frame or inline Adjust, no error and no Auto status. Allow 56 dp for the app bar, 22 dp vertical outer padding and 6 dp progress space. The fitted proof is constrained to 3:4. The compact drawer decreased from 254 to 216 dp. Folding it leaves 48 dp. On the 320 and 390 dp screens the image already fills the available width, so the extra vertical space does not enlarge it.

| Window | Previous viewport | Current viewport | Previous fitted proof | Current fitted proof | Folded viewport |
|---|---|---|---|---|---|
| 320 × 780 | 308 × 442 | 308 × 480 | 308 × 410.7 | 308 × 410.7 | 308 × 648 |
| 360 × 740 | 348 × 402 | 348 × 440 | 301.5 × 402 | 330 × 440 | 348 × 608 |
| 390 × 844 | 378 × 506 | 378 × 544 | 378 × 504 | 378 × 504 | 378 × 712 |

Calculated sRGB contrast against the base surface for primary text, secondary text, Quick accent and Pro accent respectively is 17.26, 8.61, 8.47 and 6.69 to one in Light, 15.56, 8.73, 9.31 and 9.21 in Dark, and 20.06, 11.26, 12.00 and 11.88 in OLED. These values exclude wallpaper-derived colors, disabled states and system overlays.

### Offline pixel and message comparison

Run `bash scripts/ideal-parity/check-ui-parity.sh` with the baseline commit available locally and a full JDK. It compares the working tree with `be76ce4bf2617fa4ef2eaa80f8cf867d1b451ade`, the roadmap introduction. For a synthetic 1200 × 1600 gradient and patterned blue channel, the Balanced diffusion mode with table IDs 40, 41 and 42 produced byte-identical packed ink (960,000 bytes each), complete image message streams including the terminal message (960,166 bytes each), and JDK ImageIO PNGs. This exercises the renderer and message encoder offline. Android PNG encoding, imported calibration on a device, radio transmission and panel appearance require separate validation.

## 5. Implementation specifications

The source files and test paths are existing starting points, not exclusive edit lists. Add focused new tests when existing coverage cannot be extended. Every checklist item includes behavior, error/edge cases and a regression obligation. All size targets are proposed design criteria, not measured baseline results; validate logical pixels, available constraints and system insets, not raw screen pixels.

### Phase 1 — Workspace and canvas optimisation

#### AUI-01 — Compact editing drawer and canvas

**Baseline / paths:** `lib/drawer.dart`, `lib/main.dart`, `lib/controls.dart`, `lib/navigation.dart`, `lib/design.dart`.

- [x] Measure art viewport and chrome bounds at 320×780, 360×740 and 390×844 dp; record compact/collapsed/expanded states, Auto progress and large text.
- [x] Separate essential proof affordances from the full drawer. Reduce nominal compact height from ~254 dp to a target of at most 216 dp at normal text; collapsed target at most 48 dp of persistent chrome, or a truly immersive state with an accessible restore affordance. Preserve 48 dp actionable touch targets (including effective hit area).
- [x] Anchor and snap the drawer predictably, keep controls scrollable and accessible, and protect proof space during Auto, render failure, keyboard and magnified text. Do not cover the image with invisible hit targets.
- [x] Preserve visible preview identity and crop when opening/closing controls. Reuse motion policy; focus/semantics disappear when controls become hidden.

**Acceptance:** At representative portrait sizes, normal compact mode increases available proof viewport area (report actual fitted proof and viewport separately); no regression at 200% text, RTL or 320 dp; Auto still has protected preview; collapse and reopen preserve edit, pin and split with zero extra render/save requests. If accessibility constraints prevent the nominal height, prioritize usability and document the exception.

**Regression:** `test/editor_drawer_motion_test.dart`, `test/editor_accessibility_test.dart`, `test/editor_tray_reveal_motion_test.dart`, `test/editor_fullscreen_controls_test.dart`, `test/editor_auto_cards_motion_test.dart`. Add geometry assertions and gesture interruption tests.

#### AUI-02 — Persistent non-modal adjustment panels

**Baseline / paths:** `lib/editor_options.dart`, `lib/navigation.dart`, `lib/controls.dart`, `lib/drawer.dart`, `lib/main.dart`.

- [x] Compose existing precision controls into a compact persistent inspector/sheet with a selectable adjustment list; retain full catalogue browsing, exact-value dialog and specialist modal routes when appropriate.
- [x] Keep the preview visible and interactive while moving between common brightness/contrast/saturation controls; allow expansion/scroll for longer lists, tool-specific disabled reasons and reset actions.
- [x] Use existing edit/change/drag/settle semantics, display updates and draft scheduling. A completed gesture creates one undo step, no-op changes none; cancel/interruption safely settles or restores the same behavior as existing controls.

**Acceptance:** From Adjust, switching between common controls takes at most one selection per adjustment with no modal dismissal/reopen. Proof remains visible, sufficient space at ordinary size, and a usable alternative at large text. Exact entry, reset, +/- and disabled states retain behavior. No unintended render/history changes on switching panels or rotating.

**Regression:** `test/editor_option_precision_layout_test.dart`, `test/editor_options_test.dart`, `test/editor_slider_noop_history_test.dart`, `test/editor_option_tab_motion_test.dart`, `test/editor_options_handoff_lifecycle_test.dart`; add live panel and interrupted-slider scenarios.

#### AUI-08 — Stable toolbar geometry

**Baseline / paths:** `lib/main.dart` (editorPage), `lib/auto_ui.dart`, `lib/design.dart`, `lib/navigation.dart`.

- [x] Define stable action slots and priority overflow for Home, Undo, Redo, Auto, Tools, Done. Reserve Undo/Redo geometry even when disabled, rather than changing adjacent control positions.
- [x] Target one compact Android header row around 48–56 dp at normal text (excluding safe inset); preserve visible or clearly labeled fallback for Auto and Done on narrow/magnified displays.
- [x] Stabilize loading/save/Auto states; apply semantic labels, enabled state and accessible focus order without hiding active actions behind changing hit regions.

**Acceptance:** Undo/Redo availability, progress and mode changes do not shift neighbouring hit targets at fixed viewport/text scale. All primary actions reachable at 320 dp and 200% text; no accidental Home/Done during pending save. Windows header, stations and commands remain unchanged.

**Regression:** `test/editor_accessibility_test.dart`, `test/editor_mode_handoff_motion_test.dart`, `test/auto_status_handoff_test.dart`, `test/editor_finish_save_test.dart`, `test/windows_editor_workflow_test.dart`; add repeated undo/redo geometry assertions.

#### AUI-09 — Remember category adjustments

**Baseline / paths:** `lib/navigation.dart` (selectSection), `lib/main.dart` (tab, adjust, sliderSection, optionPanelOffsets), `lib/editor_options.dart`.

- [x] Retain last valid selected adjustment and scroll/disclosure state per section and mode for the current editor session, rather than always returning Adjust to Brightness.
- [x] Revalidate when the profile, dither, advanced flag or Quick/Pro mode changes; choose a deterministic available fallback if a remembered control is invalid.
- [x] Keep UI memory out of recipe, autosave payload, transfer and undo history; coordinate persistence across recreation with AUI-13.

**Acceptance:** Re-enter Adjust or another category and recover the last valid control; unavailable controls cannot be edited; no renderer/save calls or history entries from navigation alone. Switching project follows documented per-project/session behavior.

**Regression:** `test/editor_options_test.dart`, `test/editor_catalogue_scroll_memory_test.dart`, `test/editor_mode_handoff_motion_test.dart`, `test/editor_dither_reset_test.dart`; add mode/profile invalidation and project-switch tests.

**Phase 1 gate:** Demonstrate before/after geometry and interaction recordings on representative phone sizes, all four rows implemented, accessibility and proof continuity tests green, Windows compact and expanded editor unaffected. Record performance baseline for AUI-14.

### Phase 2 — Quick Editor redesign

#### AUI-03 — Touch-first Quick Edit workspace

**Baseline / paths:** `lib/navigation.dart`, `lib/main.dart`, `lib/drawer.dart`, `lib/editor_options.dart`, `lib/beginner.dart`, `lib/help_ui.dart`.

- [x] Design a distinct Quick workspace using Phase 1 chrome. Prioritize Frame, Profile, Colours, Dithering and Adjust in a readable thumb-accessible rail; keep common controls and Auto immediately discoverable.
- [x] Present current profile/finish, modified state and core send/review progression without decorative clutter. Make advanced controls discoverable via Pro mode rather than exposing every technical parameter.
- [x] Preserve all existing Quick presets, tuning limits, saved looks, profile compatibility, existing transfer/review/Done behavior and tutorial links; update relevant localized help.

**Acceptance:** A first-time user can import → frame → choose profile/colour/dither → adjust → review/send with no hidden required action. Default remains Skipper Balanced; all existing Quick capabilities remain reachable. Mode/navigation or help does not modify the recipe.

**Regression:** `test/editor_quick_profile_visibility_test.dart`, `test/default_profile_test.dart`, `test/editor_ready_compact_test.dart`, `test/editor_crop_section_test.dart`, `test/editor_export_navigation_test.dart`, `test/help_precision_workflow_test.dart`; add end-to-end mocked Android Quick touch flow.

#### AUI-07 — Discoverable Quick/Pro entry

**Baseline / paths:** `lib/navigation.dart` (switchEditorMode), `lib/main.dart`, `lib/design.dart`.

- [x] Add an explicit accessible mode indicator and direct mode switch in the editor, with compact fallback and existing Tools route retained or linked.
- [x] Keep native `proEdit` preference and editable recipe separate; switch mode without losing current edits, pinned proof, history or valid category selection.
- [x] Preserve palette handoff timing, disabled state during Auto/save and stale/failed setting write recovery.

**Acceptance:** Mode is visible and changeable in at most two deliberate taps; unchanged recipe, proof, undo and save state after switching both ways. Large text and TalkBack can identify the active mode without relying on color.

**Regression:** `test/editor_mode_handoff_motion_test.dart`, `test/editor_rail_motion_test.dart`, `test/editor_quick_profile_visibility_test.dart`; add setting failure and rapid switch tests.

#### AUI-10 — Faster profile and preset access

**Baseline / paths:** `lib/options.dart`, `lib/audition.dart`, `lib/editor_options.dart`, `lib/main.dart`, `lib/catalog_names.dart`, `lib/catalog_details.dart`.

- [x] Surface current/recent/favourite choices and a clear full catalogue entry from Quick Edit, keeping searchable catalogue and preview thumbnails intact.
- [x] Preserve stable IDs, existing favourites, filters, search aliases (including legacy names), saved looks, live audition and exact apply/cancel semantics; do not generate duplicate thumbnail pipelines.
- [x] Show loading, unavailable and retry states; prioritize visible thumbnails, respect caches and device constraints.

**Acceptance:** Current choice and favourites are reachable from the Quick working panel; catalogue retains full search and all supported choices. Cancel changes nothing; selecting one preset is one meaningful edit, preview failures do not apply stale data, and cache limits remain bounded.

**Regression:** `test/editor_catalogue_search_test.dart`, `test/editor_catalogue_favourite_motion_test.dart`, `test/editor_catalogue_preview_failure_test.dart`, `test/editor_audition_catalogue_lifecycle_test.dart`, `test/editor_audition_pending_apply_test.dart`, `test/editor_saved_looks_route_test.dart`.

**Phase 2 gate:** Quick workflow and both mode transitions verified with accessibility and reduced motion; unchanged default/profile IDs and transfer/export results.

### Phase 3 — Pro Editor redesign

#### AUI-04 — Purpose-built Pro Edit workspace

**Baseline / paths:** `lib/navigation.dart`, `lib/drawer.dart`, `lib/editor_options.dart`, `lib/main.dart`, `lib/local.dart`, `lib/lab.dart`, `lib/proof.dart`, `lib/workbench.dart`.

- [x] Provide a distinct Pro navigation/inspector presentation with direct routes to colour mixer, selective adjustments, filters/textures, simulation, history, Lab and available reports. Do not add unrelated layer/mask algorithms or invent unsupported tools.
- [x] Keep specialist controls contextual and categorized; display current values, changed state, disabled reasons, reset and help. Prefer a compact anchored inspector to stacked sheets for frequently used values.
- [x] Preserve existing specialist implementations, route handoff locks, scope of changes, preview ownership, apply/cancel and legacy tools when advanced settings allow them.

**Acceptance:** Mixer, Selective, Lab, Simulation and History are discoverable within two intentional actions from Pro workspace. All existing advanced parameters remain reachable; unsupported controls explain why. No duplicate renderer/recipe models or Windows workspace changes. Tool navigation alone is render-neutral.

**Regression:** `test/editor_lab_sheet_test.dart`, `test/editor_lab_pending_apply_test.dart`, `test/editor_mixer_selection_test.dart`, `test/editor_selective_route_test.dart`, `test/editor_history_route_test.dart`, `test/editor_tool_handoff_motion_test.dart`, `test/windows_editor_navigation_test.dart`.

#### AUI-11 — Dithering-method comparisons

**Baseline / paths:** `lib/editor_options.dart` (Windows-only comparison entry), `lib/lab.dart`, `lib/proof.dart`, `lib/options.dart`, `lib/desktop_compare.dart`.

- [x] Reuse exact proof/Lab comparison infrastructure to provide a touch-accessible comparison of supported methods (2–4, depending on viewport; one/two visible at a time on narrow phones).
- [x] Hold source, crop, colour table and all unrelated settings constant; label method, loading/failure and selected state. Keep native proof zoom/pan synchronized where supported; expose retry and cancel.
- [x] Explicitly apply only the selected valid method through the existing selection pathway; handle PC-98, unavailable methods and fixed-profile constraints, keeping recipe compatibility and any required method-specific normalization explicit.

**Acceptance:** Compare at least two supported methods at fixed recipe and geometry, inspect fine patterns, apply one valid choice as one existing undo action, or cancel without edits. No unrelated colour/profile change, no apply of stale/failed proof. Verify raw proof parity against existing native comparison results.

**Regression:** `test/editor_lab_colour_isolation_test.dart`, `test/editor_lab_zoom_bounds_test.dart`, `test/editor_lab_preview_failure_test.dart`, `test/editor_lab_pending_apply_test.dart`, `test/windows_dither_comparison_test.dart`, `test/editor_spectral_dither_test.dart`; add Android method comparison tests.

#### AUI-12 — Consistent canvas gestures and loupe

**Baseline / paths:** `lib/main.dart` (preview), `lib/gallery.dart`, `lib/inspection.dart`, `lib/proof.dart`, `lib/drawer.dart`.

- [x] Define explicit framing versus inspection gesture modes: crop drag/pinch edits framing only when Frame is active; pinch/pan/double-tap inspection never modifies the crop.
- [x] Make fit/reset native-scale zoom, original hold, pin/split and magnification selection discoverable. Provide accessible alternatives for gesture-only actions and preserve calibrated 3:4 proof/native-pixel semantics.
- [x] Handle pointer cancel, multitouch competition, route/back, backgrounding, viewport resize and reference failure. Retain anchor and clamp normalized zoom/pan; never leave original/inspection overlays stuck.

**Acceptance:** Identical recipe and history before/after inspection gestures; crop changes preserve existing undo, Fill and mirror/rotate behavior. Split/loupe work while zoomed as designed, with clear interaction priority and no stuck state. Android changes do not alter Windows mouse/keyboard behavior.

**Regression:** `test/editor_original_hold_done_test.dart`, `test/editor_inspection_resize_zoom_test.dart`, `test/editor_reference_native_zoom_test.dart`, `test/editor_fullscreen_resize_zoom_test.dart`, `test/editor_crop_section_test.dart`, `test/windows_physical_preview_test.dart`; add multitouch/cancellation widget and device tests.

**Scoped follow-up ([claim #1066](https://github.com/Cinnamoni/OpenReflection/issues/1066)).** Android saved artwork comparison identifies the split and side-by-side destinations and Reset zoom with existing localised accessibility names, labels the split slider, and indicates the selected send version in the split controls. The regression checks the real comparison route, full touch targets, Arabic RTL/double text and safe insets, stable selection and transform-only navigation without new native operations. Windows remains unchanged; physical TalkBack and device verification are pending.

**Phase 3 gate:** Specialist tools are usable, current proof remains authoritative, comparison/apply/cancel and original/crop gesture regressions pass. Verify small-screen and large-text behavior.

### Phase 4 — Adaptive Android layouts

AUI-05/06/13/20 are closely coupled. Develop them in compatible small PRs; AUI-05 layout preparation can merge as Partial before AUI-06, AUI-13 and AUI-20; reclaim or retain AUI-05 for final enablement only after those checks pass. Keep existing portrait fallback until lifecycle, insets and layout checks pass. General landscape enablement is the final gate, not merely a manifest change.

#### AUI-05 — Safe landscape and resizing

**Baseline / paths:** `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/java/org/openreflection/handoff/FlutterHome.java`, `android/app/src/main/java/org/openreflection/handoff/ShareImport.java`, `lib/main.dart`, `lib/drawer.dart`, `lib/transfer_motion.dart`.

- [x] Inventory orientation locks and configuration ownership of main/shared editors, native calibration, frame review and reader activities. Keep specialist native portrait locks until independently safe; document and test exceptions.
- [x] Design short-height fallbacks with scrollable, disjoint canvas and control regions. Handle resize during crop, Auto, preview, save, share-import, picker and transfer; never auto-send or rerun native work on rotation.
- [ ] Enable normal Android sensor/user orientation for supported Flutter routes only after AUI-13 and AUI-20 safety checks; maintain user rotation lock and existing native permission/result routing.

**Acceptance:** 844×390 landscape and short split-window sizes expose proof, controls and exit; repeated rotation during edit/save/Auto does not duplicate imports/renders/transfers or lose accepted edits. Unsupported native portrait routes return safely. Test API 31 and current supported device OS; no changes to Windows orientation.

**Regression:** `test/editor_drawer_motion_test.dart`, `test/editor_ready_compact_test.dart`, `test/editor_collage_landscape_test.dart`, `test/editor_audition_wide_layout_test.dart`, `test/transfer_layout_test.dart`, `test/android_shared_import_test.dart`; physical/emulator rotation and pending picker/transfer tests.

#### AUI-06 — Tablet and foldable adaptive layouts

**Baseline / paths:** `lib/desktop_workspace.dart` (adaptiveEditorCanvas), `lib/drawer.dart`, `lib/workbench.dart`, `lib/gallery.dart`, `lib/settings.dart`, `lib/desktop_dialog.dart`.

- [x] Introduce Android-specific geometry selection using available constraints, text scaling and display features (not device model). Suggested starting widths: compact <600 dp, medium 600–839 dp, expanded ≥840 dp; account for height, hinge and large text.
- [x] Compact uses touch bottom controls; medium/expanded supports an anchored touch-sized side inspector with a large canvas. Reuse safe shared controls without setting `_desktop` or pulling in Windows shortcuts/chrome.
- [x] Adapt Home, catalogue and relevant dialogs to available width/height; avoid fixed 700 dp Home cap on expanded devices where additional content is useful. Preserve selected option, scroll, proof identity and route state across breakpoints. Reserve Settings and Library detail refinements for Phase 5.

**Acceptance:** No controls behind hinge/cutout; proof and actions remain usable at 600, 840, 1024 and 1200 dp plus landscape/magnified fallback. Resizing does not create a new project or render for geometry alone. Android has touch targets; Windows layout remains unchanged.

**Regression:** `test/editor_audition_wide_layout_test.dart`, `test/home_grid_state_test.dart`, `test/home_page_continuity_test.dart`, `test/editor_reference_resize_zoom_test.dart`, `test/windows_resize_render_neutrality_test.dart`, `test/windows_desktop_workspace_test.dart`; add breakpoint/hinge fixtures and repeated reflow tests.

#### AUI-13 — Restore editor presentation state

**Baseline / paths:** `lib/main.dart`, `lib/workbench.dart` (saveProject, resumeProject), `lib/project_state.dart`, `android/app/src/main/java/org/openreflection/handoff/FlutterHome.java`.

- [x] Define a bounded, versioned Android-local presentation state separate from shared recipes: project identity, mode/valid section and adjustment, drawer state, inspection zoom/pan, optional scroll anchor. Reuse existing native saved project/approved proof and session preferences.
- [x] Restore only after the correct working source and state are available; validate all fields and fall back safely for missing/old/corrupt state. Never serialize live pointers, pending native transfers, sensitive URI grants or transient overlays as resumable actions.
- [ ] Exercise background/foreground, activity/process recreation, shared-import relaunch, cancelled/retried save and project switching. Retain current debounced project writes/settled crop behavior, avoiding stale writes and double resume/import.

**Acceptance:** Recreate editor while on a non-default adjustment/zoom and restore last committed recipe, history/pin and safe presentation state; unknown/mismatched/corrupt fields fall back without replacing projects. No duplicate send/import or save of incomplete crop. Shared archive/project formats remain compatible.

**Regression:** `test/editor_home_crop_save_test.dart`, `test/editor_home_slider_save_test.dart`, `test/editor_background_crop_save_test.dart`, `test/editor_replace_recovery_test.dart`, `test/android_shared_import_test.dart`, `test/startup_home_continuity_test.dart`; add process/activity restoration and malformed state tests.

#### AUI-20 — Edge-to-edge and system insets

**Baseline / paths:** `lib/main.dart`, `lib/design.dart`, `lib/gallery.dart`, `lib/settings.dart`, `lib/desktop_dialog.dart`, Android manifest/styles and host.

- [ ] Audit Android status/navigation bar colors, contrast, cutouts, SafeArea, IME and gesture navigation across Home, editor, immersive preview, bottom sheets, settings and native handoffs. Establish consistent inset ownership; avoid double padding.
- [x] Implement edge-to-edge where supported by pinned Android/Flutter versions with sensible fallback. Keep interactive targets outside system gesture/cutout zones; restore system chrome after immersive routes; preserve OLED, light/high-contrast and RTL.
- [ ] Validate back navigation and predictive-back compatibility within the current SDK/Flutter API; respect existing PopScope unsaved edit/transfer locks. Do not silently bump SDK/dependencies; defer unsupported system features explicitly.

**Acceptance:** No hidden controls, keyboard-overlap, unreadable system-bar icons, doubled inset or lost exit across gesture/three-button navigation, cutout, rotation and large text. Back cancels/returns according to current safeguards. Actual device/system navigation validation required.

**Regression:** `test/editor_fullscreen_controls_test.dart`, `test/editor_save_keyboard_lock_test.dart`, `test/editor_option_precision_layout_test.dart`, `test/transfer_layout_test.dart`, `test/settings_category_motion_test.dart`; Home title scaling and simulated cutout/navigation-bar geometry are covered by `test/android_home_header_test.dart`. Extend mock viewPadding/viewInsets and PopScope cases beyond Home; device checks for gesture/three-button nav remain pending.

**Scoped follow-up ([claim #1050](https://github.com/Cinnamoni/OpenReflection/issues/1050)).** The Android guided calibration wizard measures the full enlarged title on a separate safe row, below the Back and Restart slots. The standard toolbar is unchanged. The focused widget regression exercises English and Arabic RTL at phone and narrow enlarged-text geometry, plus restart cancellation without draft or measurement changes. Physical cutout, gesture navigation and TalkBack verification remain pending.

**Maintainer decision.** Retain portrait orientation and defer outstanding Phase 4 device checks. Phases 5 and 6 may proceed.

**Phase 4 gate.** Verify portrait resizing, process recreation, share, picker and transfer safety on a device. General rotation remains deferred until a separate maintainer decision.

### Phase 5 — Library, Settings and Android integration

#### AUI-15 — Library browsing and thumbnail density

**Baseline / paths:** `lib/workbench.dart`, `lib/gallery.dart`, `lib/library.dart`, `lib/organise.dart`.

- [x] Strengthen Home's create/resume/shelf entry versus full Library navigation. Surface clear collection, query/filter and action state; make open-on-tap and multi-selection behavior predictable.
- [x] Offer Android compact/standard/large thumbnails with width-based lazy reflow and optional per-collection device-local preference. Keep stable selected IDs, sort, scroll anchor and accessibility order when reflowing or switching collection.
- [x] Retain favourites/sent/recent/trash, albums, carousel/museum, project actions, sync and storage semantics. Recover from unavailable thumbnails or empty collections with existing retry and no data deletion.

**Acceptance:** Density change preserves selection and approximate visible record anchor; on phones and tablets Home and Library entry/actions are clear. Large libraries remain lazy with bounded decoded memory; offline access and all record operations work unchanged.

**Regression:** `test/home_library_test.dart`, `test/home_grid_state_test.dart`, `test/library_workflow_test.dart`, `test/library_selection_motion_test.dart`, `test/library_gallery_browse_continuity_test.dart`, `test/library_records_test.dart`, `test/windows_library_thumbnail_size_test.dart`.

#### AUI-16 — Contextual and adaptive Settings

**Baseline / paths:** `lib/settings.dart`, `lib/main.dart` (studio), `lib/navigation.dart`, `lib/help_ui.dart`.

- [x] Add a discoverable current-editor Settings entry with explicit relevant destinations (editing/rendering, colour/calibration, motion, transfer) while preserving project save and return semantics.
- [x] Refine index grouping for appearance/motion, accessibility/interaction, editor/rendering, frame/transfer, storage and existing specialized categories. Keep search labels, recent settings, deep links and existing preference keys; move rather than duplicate options.
- [x] Use two-pane touch navigation on expanded Android views with single-pane fallback; preserve search anchors, pending save/profile selection, error/retry, back behavior and existing startup animation setting.

**Acceptance:** From either editor open relevant category and return to the same project without losing edits; settings search finds old and new terms; tablet and 200% text fallback usable. Updating a preference applies once and only changes recipe when explicitly applying an editing preset/calibration. Preserve Android/Windows settings isolation.

**Regression:** `test/editor_settings_navigation_test.dart`, `test/editor_settings_foreground_test.dart`, `test/settings_category_motion_test.dart`, `test/animation_settings_test.dart`, `test/settings_profile_menu_motion_test.dart`, `test/windows_preferences_test.dart`, `test/windows_settings_search_test.dart`.

#### AUI-17 — System theme and optional dynamic colours

**Baseline / paths:** `lib/design.dart`, `lib/desktop_visual.dart`, `lib/settings.dart`, `lib/main.dart`, native host if needed.

- [x] Add Android-local System theme based on platform brightness, updating on system changes and resume. Preserve existing explicit Dark/Light/OLED preferences and shared values; migrate unknown/malformed preferences safely.
- [x] Add opt-in dynamic Android system accent when supported using a safely reviewed platform API/bridge; fallback to existing lilac/teal and retain distinguishable mode states. Do not change default visual identity, artwork color or Windows Fluent settings.
- [ ] Audit contrast (target WCAG AA for text, distinguish controls with labels/focus/state), system bars, selected/disabled/error colors and high contrast. Respect reduced motion.

**Acceptance:** Theme selection persists independently of editing recipe, survives restart and responds to system brightness when selected. Unsupported dynamic colour falls back; opt-out restores identity. High contrast remains legible and Quick/Pro identifiable by text. No native rendering or extra save calls.

**Regression:** `test/design_test.dart`, `test/settings_theme_handoff_motion_test.dart`, `test/editor_mode_handoff_motion_test.dart`, `test/windows_system_motion_test.dart`, `test/windows_desktop_visual_test.dart`; add Android platform-brightness, fallback and preference persistence tests.

#### AUI-18 — Handedness and independent haptics

**Baseline / paths:** `lib/navigation.dart`, `lib/drawer.dart`, `lib/controls.dart`, `lib/main.dart`, `lib/settings.dart`, `lib/animation_policy.dart`.

- [x] Add optional Android-local left/right/default handedness for controls where placement matters; keep navigation reading direction/RTL independent and do not mirror image/crop geometry.
- [x] Introduce separate haptic preference (system/default, off; optional explicit on only within platform accessibility/system policy). Centralize decorative selection feedback without changing renderer budgets or visual-motion preference; retain meaningful accessible feedback.
- [ ] Audit 48 dp action targets, label, order, selected/disabled state and reachability with TalkBack, large text, reduced motion, high contrast and RTL.

**Acceptance:** Preference changes apply and persist without changing edit or Windows controls; haptic off prevents app-generated optional vibration; system settings respected. Both handedness choices remain usable and no gesture overlap or inaccessible primary actions.

**Regression:** `test/editor_accessibility_test.dart`, `test/editor_rail_motion_test.dart`, `test/animation_settings_test.dart`, `test/editor_mode_handoff_motion_test.dart`, `test/home_language_test.dart`; add captured platform haptic call and handedness/RTL geometry tests.

**Scoped follow-up ([claim #897](https://github.com/Cinnamoni/OpenReflection/issues/897)).** The Android editor Auto command measures its localised label against the available header width; its icon-only fallback retains the localised accessible name and a 48 dp command target. The Japanese and Arabic RTL widget regression `test/android_auto_header_accessibility_test.dart` exercises regular and enlarged text with resize and no edit/render side effects. Windows header geometry is unchanged. Physical TalkBack and device geometry remain pending.

#### AUI-19 — Android Photo Picker alongside document selection

**Baseline / paths:** `android/app/src/main/java/org/openreflection/handoff/FlutterHome.java`, `android/app/src/main/java/org/openreflection/handoff/ShareImport.java`, `lib/workbench.dart`, `lib/gallery.dart`, `lib/collage.dart`.

- [x] Use the platform Photo Picker when available for single image and supported collage selection; retain an explicit Files/document source using ACTION_OPEN_DOCUMENT and fallback for unsupported platform/provider. No broad storage permissions.
- [x] Route selected content through existing bounded/oriented decode and import validation, guarded pending picker result and shared selection semantics; preserve multi-select limits, cancellation, URI permission lifetime and native restoration.
- [x] Keep file export, book/CBZ/PDF, camera/measurement, imported LUT and external share paths unchanged. Provide actionable unavailable/cancelled/error behavior, and test a revoked or inaccessible URI.

**Acceptance:** Choose one photo or supported 2–12 collage photos on eligible Android devices; Files remains available on all supported devices; cancellation leaves prior project unchanged, no duplicate callback or URI leak, no destructive replacement. Geometry/pixel parity for the same source through either picker.

**Regression:** `test/android_shared_import_test.dart`, `test/editor_collage_picker_handoff_motion_test.dart`, `test/editor_replace_recovery_test.dart`, `test/editor_collage_cleanup_recovery_test.dart`; add native picker results/fallback fixtures and real API 31/current Android picker/provider tests.

**Phase 5 gate:** Settings, theme/handedness/haptics persistence; Library density continuity; both import paths and revocation/cancel verified. Native behavior verified on supported devices or clearly deferred with approval.

### Phase 6 — Performance and final polish

#### AUI-14 — Refresh-aware rendering and final polish

**Baseline / paths:** `lib/editor_render_budget.dart`, `lib/animation_policy.dart`, `lib/main.dart`, `lib/motion.dart`, `lib/options.dart`, `lib/gallery.dart`, native Flutter host only if measurement requires it.

- [ ] Capture repeatable Phase 1 baseline and final measurements using synthetic non-identifying photos (portrait, landscape, illustration, high detail), Skipper Balanced and e-ink preview on/off, cold/warm cache, all three render budget modes. Record device, OS, refresh, build mode, thermal/battery conditions, sample count and exact commit; distinguish CPU draft latency, approved proof latency, frame timings and touch feedback.
- [x] Replace fixed 16.67 ms pressure assumption with refresh-period-aware policy on Android, using bounded validated refresh rate and hysteresis, fallback to 60 Hz. Preserve Power saving/Balanced/Performance and thermal/memory caps, coalescing, latest-only request generation, final proof and transfer output. Avoid altering Windows policy unless separately coordinated and measured.
- [ ] Profile expensive UI rebuilds, offscreen/hidden animations, thumbnail decoding/cache churn and transitions. Reuse existing motion policy (Off/Minimal/Adaptive/Full and startup toggle), respect refresh and accessibility. Do not degrade final quality for UI speed or introduce background work when hidden; document evidence for each optimization.
- [ ] Run whole-app QA: Home/import, Quick/Pro adjust, Auto, compare, Lab, mixer, selective, history, collage, reader, Library, calibration, Settings, export/share and transfer. Resolve UI regressions in a claimed follow-up or mark physical gate pending rather than declaring unsupported completion.

**Acceptance:** Deterministic unit tests show correct 60/90/120 Hz pressure/fallback and hysteresis, no oscillation or extra work on geometry/theme/navigation alone. Targets (not hardware-independent promises): touch feedback ≤50 ms p95 for ordinary taps; animation p95 frame time within display period where practical (~16.67/11.11/8.33 ms); improve or at least do not regress p95 interaction latency and dropped-frame rate against matched baseline; aim for ≥30 fps interactive preview where hardware allows. Report median/p95, failed cases, final latency, peak memory and thermal conditions. If device cannot sustain targets, prove responsive UI/appropriate quality fallback and propose reviewed revised budgets, not fabricated results. Rendered pixel and wire bytes match baseline for unchanged recipes; no memory leak across repeated open/edit/close and cancellation.

**Regression:** `test/editor_render_budget_test.dart`, `test/animation_policy_test.dart`, `test/editor_preview_performance_test.dart`, `test/editor_render_fallback_test.dart`, `test/editor_byte_proof_continuity_test.dart`, `test/editor_cached_proof_continuity_test.dart`, `test/default_profile_test.dart`, `test/editor_derivative_base_test.dart`, `test/windows_cache_budget_test.dart`, `test/windows_resize_render_neutrality_test.dart`; full Flutter and Java suite, Android profile-mode benchmark and physical Windows regression smoke test.

**Automated evidence.** The offline comparison also matched all three tables against the Phase 1 merge `0a1294ee`. Run `bash scripts/ideal-parity/check-ui-parity.sh 0a1294ee` to repeat it. The deterministic budget tests exercise 16,667 / 11,111 / 8,333 µs frame periods, trigger after three consecutive misses and recover after four healthy frames from that point. These are policy inputs, not measured device latencies. Physical median/p95, peak memory, thermals and end-to-end hardware parity remain pending. Portrait remains enabled.

**Phase 6 gate:** All 20 items accounted for with PR/CI evidence, all blocking device checks resolved, benchmark report and parity results documented, remaining physical limitations explicit. No quality/transfer regressions and no unsupported claim of Adobe-equivalent polish.

## 6. Cross-phase regression and acceptance matrix

Run relevant focused tests during development, plus all applicable CI for exact PR head. A change to shared code must exercise both mobile and Windows branches; use the existing Windows platform-override fixtures where appropriate. Do not weaken tests to accommodate regressions.

| Dimension | Minimum coverage |
|---|---|
| Portrait/small | 320×780, 360×740, 390×844 dp; default and 200% text |
| Landscape/short | 844×390, short split-screen height; keyboard open, rotation during pending actions |
| Expanded | 600/840/1024/1200 dp widths, tablet portrait/landscape, simulated hinge and resized split pane |
| Accessibility | TalkBack, 48 dp effective interactive targets, focus/semantic labels/order, high contrast, reduced motion, Arabic RTL and long labels. Gesture-only operations have alternatives. |
| Appearance | Dark, Light, OLED; System/dynamic fallback when implemented; Quick lilac/Pro teal, readable system bars; Windows Shared/Fluent modes unchanged |
| Real Android | Android 12 / API 31 baseline, device OS at current supported target and a modern OS; gesture and three-button navigation, supported picker and Files fallback; include low-memory device and 60/90/120 Hz where available, explicitly record gaps |
| Rendering | Deterministic synthetic fixture, identical source/recipe/calibration; Skipper Balanced/Quality/Legacy, imported/derivative tables, uncalibrated, monochrome and relevant supported dither methods; E Ink preview on/off; full-resolution 1200×1600 canonical raster and packed six-pigment transfer byte equality; preview-only changes do not mutate transfer |
| Editor safety | No-op edits, one-step undo, redo, reset, history, original hold, pin/split, Auto and async previews, stale/failed response, interrupted gesture, project replacement/retry, background/recreation |
| Native integration | Permission denial, offline, picker cancel/revoked URI, share import, project archive/import/export, Bluetooth/NFC confirmation and interrupted transfer; use synthetic protocol fixtures; physical frame smoke when relevant with explicit user-controlled send |
| Windows | Compact/mobile fallback and wide desktop, keyboard/mouse, settings/preferences, editor/Auto/compare/export, shared project/colour/renderer tests; no Android styling or preferences leaking into Windows |

### Required checks

Use the repository's pinned toolchain and current CI workflow rather than changing it to get a green result. Current baseline workflow [release.yml](.github/workflows/release.yml) includes sharded Java/Flutter tests with aggregate `java-tests`/`flutter-tests` gates, Android `build` and `windows-build`. Release signing/publishing follows repository rules; do not trigger a release as part of roadmap implementation.

From the repository root, when the tools are available:

```sh
python3 scripts/audit.py
bash scripts/test-java.sh
flutter test test/<focused_regression_test>.dart
flutter test
flutter build apk --release --no-shrink --target-platform android-arm64
git diff --check
```

Use the Windows CI/build instructions in [docs/windows.md](docs/windows.md) for the Windows target. Report actual commands, exact head SHA, passing/failing/skipped results and reasons; if local execution isn't possible, rely on required CI for the exact head and do not claim local results. Maintain tests rather than introducing conflicting baseline snapshots. When changing public facing labels/workflows, update help and translations using [docs/localization.md](docs/localization.md). Use synthetic fixtures only; never commit user photos, device identifiers, APKs, signing keys or vendor-extracted assets.

### Evidence template for every implementation PR

- Roadmap items and claim link; dependencies verified against main.
- Summary of changes and source paths; explicit Windows isolation strategy.
- Before/after screenshots or geometry and interaction traces (synthetic content) for affected modes/sizes; identify simulated versus physical evidence.
- Focused regression test names, full CI run links and exact head SHA; byte-parity evidence for UI-only changes, or explicit reason not applicable.
- Accessibility/RTL/large-text and lifecycle verification, including failed/cancelled operations.
- Device/OS/refresh and physical testing status; note untested configurations and risks.
- Status row updates with PR and remaining work, no unsupported completion claim.

## 7. Review decision

Keep portrait mode and the existing platform and rendering contracts. The remaining device pass covers TalkBack, gesture and three-button navigation, fold and cutout hardware, keyboard and back handling, process recreation, real picker grants and cancellation, theme contrast, haptics and physical Windows smoke tests. Measure matched performance runs before recording latency, memory or thermal results. A transfer requires explicit user confirmation.
