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

## Windows

Follow the [Windows UI principles and regression matrix](UIPRINCICPLES)
for desktop dimensions, density, commands, keyboard, pointer and native
windows. Follow the [roadmap claim process](WINDOWS_ROADMAP.md#required-work-declarations)
for Windows work. Check both platforms when changing shared controls.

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
