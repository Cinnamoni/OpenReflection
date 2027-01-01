# OpenReflection UI principles

## Shared behaviour

Start with studioTheme in lib/design.dart. Use filled buttons for the main
task, outlined alternatives and text for lower priority actions. Keep command
meaning, availability and translated labels consistent across screens.
Give icons accessible names. Pair colour with text or symbols. Scope the Pro
accent to editing. Keep image pixels and exported data independent of UI colours.

Use 4 logical pixels inside small groups, 8 between related controls, 12 inside
panels, 16 around groups and 24 between sections. Use directional insets.
Keep artwork and action positions stable during loading, saving and undo.
Retain scroll and selection when reopening controls. Respect reduced motion
and never delay work for animation.

## Android

Keep Material touch targets at least 48 dp, primary actions 52–56 dp or
taller, icons 24 dp and cards rounded at 16 dp. Use scalable 16 sp body and
14 sp supporting text. Let labels wrap. Respect dynamic colours, OLED, hand
preference and quiet mode. Keep primary actions in reach above system insets.
Use safe, scrollable bottom sheets with a clear dismissal path. Back dismisses
one layer. Give gesture operations an accessible alternative.

Check Home, Library, Quick, Pro, Auto, Review, Send, Transfer, Settings and
Help. Test small phones and wide layouts, landscape, keyboard insets, long
translations, RTL, 200% text, light, dark, OLED and high contrast. Measure
full hit rectangles. Run flutter test and record physical TalkBack, gesture,
haptic and frame transfer checks separately.

### Android 10 · Clarify primary and secondary Home actions

Reserve the strong accent for Choose photo. Keep collage available with a neutral icon and surface. Keep high-contrast outlines and measure secondary labels with the same style used for painting.

### Android 11 · Use consistent Android component states

Use flat 16 dp cards, outlined dropdown fields and visible two-pixel focus rings. Give enabled switches and checkboxes the active editor accent. Leave disabled and unselected controls to Material. Keep the shared button sizing and selection roles.

### Android 12 · Keep the artwork surround neutral

Use neutral grey around the resting proof and Review frame. Use black in OLED and black or white at high contrast. Preserve the active transfer lighting, image transform and bezel geometry. Reduce the inactive caption gaps.

### Android 13 · Put editor actions on the preferred side

Place Done, the live preview shortcut and adjustment clusters on the chosen physical side. Default follows reading direction. Keep the order of value, Reset and Help, slider direction and translated text independent of hand preference.

### Android 14 · Remember Android editor menu positions

Restore adjustment menu scroll positions per project, editor mode and section. Open the general Tools launcher at the top so its first commands remain visible after a handoff. Clear the in-memory bucket when the project changes. Test reopening Adjust in English and Arabic.

### Android 15 · Match Android button feedback to motion preferences

Use 80 ms feedback on icon, filled, outlined and text actions. Keep the pressed colour but skip ripples and transitions when decorative motion is suppressed. Respect quiet editing and retain the existing single selection haptic.

### Android 16 · Distinguish waiting, empty and failed Library states

Keep existing artwork on refresh and the progress gutter stationary. Announce initial loading and empty results. Offer Clear filters for unmatched items without changing sort. Show Retry on failure instead of claiming the collection is empty.

### Android 17 · Adapt to the usable Android window

Bound the Library header in short windows and retain at least 35% of the content area for browsing. Use available pane width for tablet Settings. Keep the fold-aware single-pane fallback. Exercise Review at 320 × 640, 360 × 780, 480 × 600, 800 × 420 and 1024 × 768.

### Android 18 · Validate Android accents against the surfaces they touch

Check system accents once on import. Require opaque colours and at least 4.5 to 1 contrast on the button, field, surface and tinted selection. Apply the same validated ink to themed and custom controls. Preserve high contrast, OLED and Pro overrides.

### Android 19 · Guard the 360 × 780 Android reference layout

Use synthetic input on the pinned Flutter runner. Compare full RGBA screenshots of Home, Library, Quick, Pro, Auto preferences, Settings, Help, Review and transfer. Inspect changes before updating baselines. Keep geometry and interaction tests alongside the screenshot checks.

### Android 20 · Check real font metrics and translated labels

Load the pinned Flutter SDK’s Roboto family in isolated tests. Check proportional advances, centred labels and containment at double scale. Use shipped English, Norwegian and Arabic strings and a German length fixture. Arabic glyph fallback and OEM fonts still require device review.

### Android 21 · Audit local Android style overrides

Report colour, type, radius, icon and button overrides in the Flutter test logs. Review each match in context. Help illustrations, theme samples and pigment swatches have intentional colours. Use the shared card and tap dimensions on editor tabs and Auto actions.

### Android 22 · Give short Android editors more artwork space

On windows below 700 dp of safe height, halve the bottom inset and tighten the top gap. Use a 48 dp toolbar at ordinary text sizes. Retain enlarged label space and the same Quick and Pro hit areas.

### Android 23 · Use the available Home shelf in landscape

Let short Android windows use up to 1000 dp when both panes fit. Keep creation on its own rail, expose whole portrait cards and preserve a full Library heading target in the two-pane layout.

### Android 24 · Reset Review zoom before leaving the image

Double-tap the artwork to inspect at 2× around the tapped point or return to fit. Preserve pinch and pan. Back first resets zoom and then dismisses Review. Expose Reset zoom as an accessibility action. Keep the existing transfer and file locks.

### Android 25 · Track slow frame streaks and reuse progress paints

Count a frame once when any sampled stage exceeds its refresh budget. Record the longest consecutive overrun. Reuse the track, progress and perimeter paints across animation ticks. Verify 60, 90 and 120 Hz budgets with synthetic timings. Measure actual frame times on hardware separately.

### Android 26 · Preserve the inspected point across Android interruptions

Scale the Review translation with the fitted viewport. Keep the same image point centred through rotation and window changes. Stop old pan inertia on resize and backgrounding. Freeze gestures while preparing an external share and preserve the existing reset on frame transfer.

### Android 27 · Give Review accessible zoom and transfer headings

Expose named Zoom in, Zoom out and Reset zoom actions on the preview. Scale around the current centre and clamp to the image edges. Remove actions while locked or inactive. Identify the live transfer heading independently of colour. Confirm the preview appears once in the semantics tree.

### Android 28 · Refine Android overlay edges and secondary icons

Use restrained elevation for menus and dialogs. Replace shadows with visible outlines in OLED and high contrast. Keep a strong high-contrast divider. Centre smaller secondary Reset and Help glyphs in their existing 48 dp controls so the adjustment value stays prominent.

### Android 29 · Compare Android themes, artwork and workflow states

Keep the original nine phone checks. Run test/android_visual_matrix_test.dart on the same Flutter runner with Roboto and synthetic test-only artwork. Cover portrait, landscape, tablet, RTL, contrast, transfer failure, Library states and progress at 120 and 240 ms. German is a label fixture. Review the diagnostic image before accepting a changed digest. SDK Material icons and themed Roboto text are loaded. Some titles, buttons and Arabic glyphs still use test placeholders. Check their legibility and font fallback on a device.

### Android regression checks

Run `flutter test test/android_ui_principles_test.dart` for Android theme roles
and Review geometry. The Share action must be named, reachable, on screen
and separate from the image. Exercise both directions, portrait and landscape,
normal and double text, Light, Dark, OLED and high contrast. Use a synthetic
fixture. Run the compact Selective, Home heading and Library comparison tests
alongside this matrix when changing shared dimensions.

## Windows

Follow the Windows UI principles and regression matrix below
for desktop dimensions, density, commands, keyboard, pointer and native
windows. Follow the [roadmap claim process](WINDOWS_ROADMAP.md#required-work-declarations)
for Windows work. Check both platforms when changing shared controls.


Read this before changing a Windows screen or a shared widget that runs on
Windows. Start in lib/design.dart (studioTheme) and lib/desktop_visual.dart
(_desktopTheme). Check the Windows roadmap and active claims before editing.

### Audit and decisions · WR-192

The source audit started at 3f9c190. Shared Comfortable skipped desktop
styling. Batch supplied a private button theme. Settings forced Compact at
wide widths. Gallery and its Help example used a 56 px pill for the same
Save action that Review presented as a 44 px rectangle. Desktop forms
overrode the dialog heading with a larger size. Menu types and search fields
inherited different Material defaults.

Use one Windows theme for Home, Library, Editor, Auto, Compare, Batch,
Settings, updates, Help and dialogs. Let screen layout respond to available
space. Changing routes or resizing must preserve the chosen density, visual
style and command meaning. Keep Android touch geometry and native Windows
file pickers independent.

### Choose a component

- Use FilledButton for the main action, OutlinedButton for alternatives and
  TextButton for low-emphasis actions. Give icon-only actions a translated
  tooltip and an accessible name. Use _StudioIcon to respect the icon set.
- Inherit the 38 logical pixel command minimum, 14 px semibold label, 20 px
  icon and 6 px corner radius. Compact density reduces the minimum by 4.
  Let labels wrap and controls grow. Use _desktopSaveStyle for the prominent
  44 px Gallery and Review dock action, including illustrated Help.
- Keep the menu strip, editor toolbar and document tabs compact. Preserve
  their measured hit areas and overflow commands. Station comfort is a
  separate inspector preference. Document new exceptions with a layout test.
- Use the leading-aligned page heading and 48 px default toolbar. Grow
  constrained headers with text scaling. Use titleLarge for dialog headings.
  Use 8 px corners for panels and popups. Keep related controls 8 px apart
  and allow 16 px around groups unless a dense toolbar needs less.
- Use InputDecoration with a translated label. Inherit the outlined field
  and 2 px focus border. Preserve error, disabled and selected states.
  Use the theme surface and outline for both MenuAnchor and popup menus.
- Use DesktopFormDialog for forms and _adaptiveTool for shared tools.
  Keep actions reachable when the keyboard, high text scale or a short
  window removes vertical space. Prefer Wrap or scrolling to clipping.

### Interaction and appearance

Use existing commands and enablement for menus, shortcuts and buttons.
Keep Ctrl+K, Ctrl+F where supported, F6 pane navigation, Tab order, Escape
and focus return working. Keep ordinary wheel scrolling available. Show
focus independently of hover. Provide keyboard access to pointer actions.

Use colorScheme roles and existing appearance helpers. Respect Shared,
Fluent Light/Dark/System, OLED, system accent and high contrast. Keep the
Pro accent scoped to editing. Pair status colours with text or symbols.
Respect reduced motion. Keep image pixels, proof overlays, render requests,
projects and export data independent of chrome changes.

### Review before opening a PR

1. Run flutter test test/windows_ui_principles_test.dart
   test/windows_desktop_visual_test.dart and the affected workflow tests.
   Add coverage for a new local override. Check the Android path too.
2. Compare Home → Library → Editor → Review and reopen Settings,
   Batch and Help. Check narrow and wide layouts, both densities, long
   translations, RTL and 200% text. Check keyboard-only and mouse use.
3. On Windows verify 100%, 125% and 200% display scaling, monitor changes,
   focus return from native dialogs and high contrast. Record which checks
   ran on hardware and which remain pending. Update this file when changing
   a shared rule and link the claim and evidence in the PR.

### Windows spacing review · WR-193

Use _WinSpace in desktop_visual.dart. In logical pixels use 4 for small
internal gaps, 8 between related items and wrapped rows, 12 inside panels,
16 around groups and 24 between major sections. Use a 1 px divider and keep
the 2 px focus outline. Rails use 8 outside, 8 inside, a 20 px leading
column and an 8 px label gap. Use directional insets for asymmetric content.

Keep these exceptions when reviewing changes.

- Station Comfort chooses standard or dense inspector geometry independently
  of app density. Match field and reset minima (38 or 30). Reserve the
  marker and numeric columns even when the reset action is disabled.
- Keep the 36 × 32 compact command strip, 36 high frame tools, 28 high tabs
  and the tested 10 px Compare toolbar inset. Do not add a preview toolbar.
  Compare analysis uses a 300 logical px rail at 100% text, growing up to
  480 at 200%; move below the proof when a 640 px artwork workspace cannot
  be retained. Keep the spatial 3 × 3 pigment grid with 8 px related gaps,
  6 px control corners and cells that grow with text; allow horizontal
  scrolling only if the measured percentage labels cannot fit.
  The saved Library comparison is a separate workflow; its differences rail
  uses the same 300–480 px text-scaled width and 640 px artwork minimum,
  independent of window aspect ratio. Its artwork grid keeps 8 px gutters;
  the difference values keep their identity, selection and 6 px corners.
  Its untouched tool dock may grow to fit the rail and proof when the window
  permits; an explicitly dragged divider and the existing background lane win.
- Save stays at least 44 even in Compact. Completion actions can grow to fit
  stacked labels. Give ordinary form actions 8 between buttons and keep the
  last action reachable in a short window. Library removal confirmations use
  the same bounded form, default keyboard focus on Cancel, with the error
  role reserved for permanent purge. Keep native pickers independent.
- Home and Library use an 8 px artwork gutter on both axes, with 12 at
  exposed grid edges. Update stride, decode, scroll anchoring, reflow and
  marquee together. Spacious Auto result cards require 12 for separation.
  Keep measurement overlays, museum frames and crop coordinates independent.

Run test/windows_spacing_test.dart with the workflow tests above. Compare
rendered rectangles before and after editing, focusing, changing density,
switching Station Comfort and resizing. Check 1, 1.25, 1.5 and 2 device
pixel ratios separately from text scaling. Record hardware results separately.

### Editor placement · WR-194

- Give compact editor header icons the same 36 × 32 target and 18 px glyph,
  including Search, Auto preferences, Tools and document actions. Keep the
  28 px document strip height when tabs move to their own row.
- Pin Auto and its settings above the scrolling Windows inspector, with
  the current choices below the button. Keep the header preferences shortcut
  and restore the header action when space or focus mode hides the panel.
- Keep Redo disabled in its slot while unavailable. Save indicators reserve
  their width. Check the tab, plus button and Auto positions through a change,
  Undo and Redo at both sides of the 960 px destination breakpoint.
- Use one Editor with Profile and Adjust open for new photos. Keep advanced
  adjustments and colour and dithering controls expandable. Keep Legacy profiles
  opt-in. Store group choices in the Windows layout without changing the photo,
  undo stack or Android mode. Align the selector action
  column with the reset column. Put checkbox labels on the same leading edge
  as slider labels. Zoom uses the same 34 px height as the status actions.
- Run test/windows_editor_placement_test.dart and the spacing and workflow
  suites before changing these controls. Measure the whole target rectangle
  as well as the centre so a clipped hit area cannot pass unnoticed.

### Align Windows typography and icon columns · WR-197

Use headlineSmall for 24 px page headings, titleLarge or titleMedium for
18 px sections and dialogs, and titleSmall for 14 px semibold groups.
Use 14 px regular bodyMedium for controls, labelLarge for commands,
labelMedium for 14 px tabular values and 12 px bodySmall for supporting text.
Keep the 20 px leading icon column centred on the text block. Let rows
grow with text scale. Check windows_hierarchy_test.dart with the UI suites.

### Unify Windows interaction colours and list density · WR-198

Reserve a filled action for the primary task. Use outlined alternatives
and plain secondary commands. Use onSurface for essential labels and
onSurfaceVariant for supporting text and idle icons. Pair a selected
surface with a check or selected semantics. Give disabled state priority
over press, focus and hover, in that order. Keep the 2 px focus outline.
Use 8 px between list icons and labels, with 12 px Compact or 16 px
Comfortable edges. Group related rows under one heading and omit redundant
borders and repeated labels. Run windows_interaction_palette_test.dart.

### Stabilise Windows Home loading and editor save feedback · WR-199

Reserve the final tile geometry during loading, including gutters, the
scrollbar lane and the Sent action row. Keep the current artwork through
refresh. Reserve both dimensions of status icons and change only the glyph.
Use the shared settle curve and 80 ms feedback, 140 ms short transitions,
180 ms navigation and 240 ms emphasis. Skip decorative motion under reduced
motion, Off and system restrictions. Never delay input or image work for
a transition. Compare the loaded and waiting rectangles in
windows_loading_geometry_test.dart and run the editor placement suite.

### Enforce Windows visual regression checks · WR-200

Run windows_visual_matrix_test.dart with the hierarchy, interaction,
loading, UI principles, desktop visual, spacing and placement tests.
Verify Home selection geometry at 100%, 125%, 150% and 200% simulated
DPI in Light, Dark, OLED and high contrast, in both densities.
Check a painted selection pixel and the F1 Help layout. Keep workflow
assertions for Library gutters, Editor selector alignment, Auto card size,
Compare panes, Review and Transfer actions, Batch headers and Settings.
Measure text scaling separately. Test RTL and keyboard reachability.
Before release, verify actual Windows monitor transitions, font rendering,
wheel and trackpad use, system contrast and focus return. Record physical
results separately from headless checks.

### Unify Windows pointer and keyboard interactions · WR-201–205

Use click for enabled commands, basic for disabled commands and the existing
grab or directional resize cursor for direct manipulation. Suppress hover
during continuous edits. Keep hover decoration inside the original bounds.
Wait 450 ms for tooltips, prefer below the control and use the current
shortcut binding. Keep translated context labels separate from action IDs.
Preserve task order, align icons and put destructive choices after a divider.
Support right-click, Menu and Shift+F10, arrow navigation, Enter and Escape.
Restore focus on dismissal without overriding text editing or a new route.

### Preserve Windows workflow context · WR-206–210

Remember the unfiltered command row and scroll offset in row units.
Restore both after clearing search, even after an empty result. Reveal
keyboard selection after text scaling. Return focus to the invoking
control on dismissal when still valid. Escape and Cancel dismiss the
current surface without running a command. Back returns one level.
Closing a project retains its save checks. Scope inspector, changes and history positions by project. Keep section
transitions mounted within the same inspector. Preserve
the existing panel sizes and collapse settings. History tooltips show
the target edit alongside the current Undo or Redo shortcut.

### Group Windows commands by task · WR-211–215

Use the shared registry for labels, translations, shortcuts and availability.
Keep section options available throughout the Editor and reveal preview tools there.
Group opening, creation, output and navigation separately. Put Undo and
Redo together before clipboard actions. Separate comparison, simulation
and detached windows. Keep Recent chronological. Use one File menu action
for Save to file on Ready while keeping Export PNG searchable and bound.
In the editor, Save project and Export PNG remain distinct. Suppress a
palette subtitle if it repeats the title. Preserve unclassified commands
at the end and separate only populated groups.

### Make Windows feedback and recovery actionable · WR-216–220

Announce loading and Home status changes as live regions without stealing
focus. Keep empty and error states distinct. Offer Clear search on empty
command results and return focus to the field. Show read failures inline
with Retry and retain previously loaded artwork. Keep recovery accessible
in short windows. Use dismissible floating notices, normally four seconds
for information and eight for explicit errors, subject to accessibility
preferences. Pair error colour with an icon and text. Retry clipboard copy
only on explicit request against the same project and render generation.
Exercise keyboard, selection, loading, retry and dismissal paths in CI.

### Windows · Refine Windows chrome and filmstrip badges · WR-221–225

Centre 16 px status glyphs in 20 px directional slots and keep tabular
values aligned. Use 4 px inset corners, 6 px controls and 8 px panels.
Use one outline colour for workspace separators and menu borders. Round
painted workspace rule thickness to whole device pixels without changing
hit areas. Keep panels flat, menus at elevation 4 and dialogs at 8.
Use strong edges and zero overlay elevation in high contrast.

### Windows · Give artwork priority in Editor and Compare · WR-226–230

Keep the Editor and both Compare panes on the same neutral grey surround.
Use black or white in high contrast. Keep simulation status visible on a
neutral surface. Reserve 4 px outside Compare and 8 px between panes.
Keep Focus view available in the title bar. Hide comparison labels and
the navigator in focus without moving either image. Retain zoom, pan,
analysis, split handles and the navigator preference. Hide filmstrip
commands when the editor filmstrip is absent in focus mode.

### Windows · Adapt Windows panels to monitor geometry · WR-231–235

Use logical dimensions. The snapped workspace starts at 900 × 440 and
the full workspace at 1080 × 420 with scaled 16 px text up to 20.8 px.
Keep the compact fallback for smaller sizes and large text. Navigation
uses 160 / 190 / 260 px and the inspector 320 / 350 / 480 px for minimum,
preferred and maximum widths. Gradually move the preferred width inward
in portrait and outward on ultrawide displays. Keep the endpoints fixed.
Invert the display adjustment for divider input. Resizing and monitor
changes must never write preferences, modify edits or request a render.

### Windows · Enforce Windows visual quality in CI · WR-246–250

Compare a fixed synthetic Windows workspace screenshot with the reviewed
baseline on the pinned Flutter test runner. Review intentional changes
visually before replacing it. Never use personal images for fixtures.
Verify both directions at 100%, 125%, 150% and 200% scale. Check pane
boundaries, aligned controls, containment, hit targets and overlap.
Each Flutter job reports Windows UI results. The first shard lists inline
colour, dimension and type literals in desktop files for manual review.
Keep literal detection advisory for deliberate exceptions. Screenshot
and geometry regressions fail the suite. Physical monitor checks remain
separate from headless rendering.
