# Windows x64

OpenReflection for Windows 10/11 x64 defaults to local file export.
The Send to Skipper command requires a matching Android build and a
Bluetooth LE adapter on the PC.

## Editor and startup preferences

- **Settings → Colour tables → Derivative base** defaults to **Skipper Balanced**
  when no preference was saved. Explicit choices (including Automatic) are retained.
- **Settings → Editor & rendering → Animations → Startup animation** is enabled
  by default. Turn it off to skip the intro on the next launch without changing
  the general animation mode or preview rendering quality. System reduced-motion
  preferences still take precedence.

## Test a phone tap with Skipper

1. Use a replaceable picture and a trusted private Wi-Fi network. Keep the
   PC in Bluetooth range of the frame. Turn on phone NFC and PC Bluetooth.
   To isolate the transfer path, turn off Bluetooth on the phone.
2. On Windows, choose **Send to Skipper** next to the preview after
   editing, or use **File → Send to Skipper via phone NFC**. **Save to file**
   remains available for a local PNG without pairing. Check the
   PC address under **Transfer options** if multiple networks are available.
   Choose **Pair and wait for tap**. Allow the Java worker on the private
   network only if prompted. Keep the QR code private.
3. On Android, select the **Windows NFC remote** icon on Home. Choose **Scan QR code**, allow camera access and scan the PC
   screen. Check the address and choose **Start NFC**. For manual setup use
   **Enter manually** on both devices. Tap the NFC corner of Skipper.
   For later photos choose **Wait for tap** on Windows, then **Start NFC**
   on Android. Use **Show QR code** to reconnect after an address change.
4. Expect one short vibration at frame detection. Move the phone away. Check Windows for progress, final acceptance and
   disconnection. The written-byte and speed estimates show transfer activity,
   not panel refresh. After **Photo accepted**, choose **Done** to finish or
   **Send again** to repeat the same photo with a new phone tap. Check the
   physical panel separately against the preview.
   Close the remote after the tap. Windows records accepted photos in **Exported**
   if **Keep exported photos** is enabled. The tap or transfer does not copy a photo
   to the phone; Library sync can exchange these records with Android's **Sent**.

   To receive requests with the screen off, enable **Listen while locked**
   in the paired Android remote. Allow notifications and keep Wi-Fi connected.
   Tap the alert and unlock the phone before scanning. The listener checks
   the paired PC every five seconds while the app is in the background.
   Android deep sleep and battery restrictions can delay alerts beyond the
   90-second window. If needed, open the app and restart the Windows request.
   Choose **Stop** on the ongoing notification to stop background checks.

   Windows sends to Skipper over BLE
   with the independent open-mode checks. Reliable writes are the default.
   Only after successful physical reliable-mode tests, optionally enable
   **Fast Bluetooth transfer** in **Settings → Frame & transfer → Transfer**
   or in the send dialog's **Transfer options**. Both controls store the same
   preference, which is retained for future sends and app restarts. Fast mode uses
   writes without response for interior image fragments on supported frames.
   The first, every eighth and last fragment of each block, plus all control
   commands, still require acknowledgement. Compare the same photo with
   the switch on and off. Record the reported KiB/s and write counts.
   Unsupported frames should report zero fast writes. If a send stalls,
   close the dialog and retry with the switch off.
5. Repeat with a second image using the saved pairing. Test cancellation
   during the wait and upload, a second tap, Bluetooth disabled, an unrelated
   advertising frame, and a refused session. A failure must never report
   acceptance. Verify that ordinary Android sends and Windows export still work.

The PC listens on TCP 43873 on the selected private IPv4 interface for one
selection, for roughly 90 seconds. There is no background discovery.
Use **Forget pairing** on both devices and repeat setup if the address
changes or the code is exposed. The code is a reusable shared secret kept
in Android private preferences and in the Windows user's local application
data (OpenReflection/phone.key). It is not protected by a hardware keystore.
Keep it out of screenshots and reports. Forgetting on Windows revokes it.
Record only OS builds, adapter model, firmware, timings and outcome.

## Using the portable build

Extract the whole Windows x64 ZIP into a folder and start
`OpenReflection.exe`. Keep the `data`, `backend` and DLL files alongside it.
Java is included; a separately installed JDK is unnecessary. If Windows
reports missing MSVC runtime DLLs, install Microsoft's x64 Visual C++ runtime.
Windows releases are unsigned; the release SHA256SUMS can verify download integrity.

Choose a photo, edit using Quick or Pro, choose Done, review and select
**Save to file**. Choose a destination for the full 1200 × 1600 six-ink PNG.
The original image is never overwritten implicitly. Cancelling the dialog
keeps the approved edit. The export history stores a local copy if enabled.
Recent projects, Favourites, profiles, LUTs and preferences use the usual
workspace formats in `%LOCALAPPDATA%\OpenReflection`.
The existing workspace backup/restore feature can move work between editions.
Restore refuses conflicting saved settings or existing projects rather than
overwriting them. A fresh Windows installation uses the Skipper simulation
until you select a paper model or restore your own settings. To restore
nonconflicting media into an existing workspace without replacing its
preferences, leave Settings unchecked in the restore group picker.

PNG, JPEG, BMP and GIF (first frame) import are supported. Open and save
dialogs are native Windows dialogs owned by the application window. Android-only
camera capture, book reader, Classic Studio and APK updater are not included.
Windows Settings → Software updates shows the current version. New installer
copies automatically check official stable GitHub releases on startup and
daily while open. Turn off Automatic updates to cancel a pending installation
and use manual checks. Portable ZIP copies and earlier installations without
the update registration remain manual. Install this release once using Setup
to enable unattended upgrades.

ZIP copies normally share a workspace. Check Settings → Photo library →
Desktop storage locations before replacing a portable copy. If Portable mode
is active, keep the old app folder until the new copy shows your projects and
Favourites.

Downloads require the versioned x64 installer and a SHA-256 digest from
GitHub's release API. OpenReflection checks the size and digest, then checks
the digest again with the file locked on normal exit. Setup waits for other
installed copies to close and skips a stale version or changed destination.
No forced close, restart or administrator prompt is requested. Open the app
normally after installation. If setup fails, check again in Settings.
The download uses public HTTPS without a token. Private or inaccessible
releases require the browser fallback. The digest checks integrity against
GitHub metadata, not an independent publisher signature. For portable copies,
verify SHA256SUMS and extract the complete ZIP into a fresh folder.
Camera-derived LUTs can be imported as files. The desktop help/settings omit
hardware-only workflows; frame choice remains useful for paper simulation.

## Build and test

Install Flutter 3.24.5, Temurin JDK 17 x64, Python 3.11+ and Visual Studio 2022
with Desktop development with C++. Set JAVA_HOME and put Flutter on PATH.

From repository root:

    python scripts/build_windows.py

This generates the standard Flutter desktop runner, builds the shared
Flutter UI, compiles the desktop Java host and shared rendering sources,
runs an end-to-end headless rendering/storage smoke test, bundles a jlink
runtime and repeats the smoke test against that bundled runtime, then creates
`OpenReflection-Windows-x64.zip`. No Android SDK, frame or radio is needed.
The build stages the generated runner before replacement. Each backend
smoke test has a two-minute timeout. Packaging checks the runtime, AOT
library, Flutter assets and notices and rejects links and junctions.
ZIP entries have fixed timestamps and sorted paths. Identical input bytes
with the same compressor produce repeatable archives. Compiler outputs
can still vary between builds. Keep the ZIP alongside the build tree for
installer generation. Setup verifies the ZIP file list and SHA-256 digests
against the release directory before compiling. Each artifact replaces
its previous file only after its own checks pass. A failed setup build
can therefore leave an older installer beside a newer ZIP.

The normal release workflow builds Windows on each PR/main push; published
releases include the versioned ZIP and SHA-256 alongside the Android APK.

## Architecture and maintenance

The existing Android MethodChannel and transport remain unchanged. Flutter
uses the persistent headless desktop worker over private stdin/stdout on Windows.
The generated native runner owns the Windows file dialogs and passes selected
paths to the worker via Flutter; the renderer never launches a second modal window.
The Java compiler uses the Android tree's platform-independent rendering
classes and original LUT resources directly. To avoid maintaining duplicate
render recipes, the script generates desktop-only entry points from explicitly
bounded methods in Main.java and FlutterHome.java. A missing boundary is a
build error. The small desktop-specific pixel and preference adapters use
Java2D, ImageIO and ordinary files. The same project metadata and library
logic are compiled for both editions. The worker listens only during an explicitly armed phone tap.

For future changes to the Android bridge, update the platform boundary
generator and desktop host if the channel contract changes. The smoke test
checks a full-resolution output, export pixel fidelity, Auto scoring,
project reopen and favourite storage. This is not a claim of pixel-identical
Android decoding/scaling (different platform codecs and bilinear paths)
or desktop GUI testing; those require cross-platform fixtures and real
Windows testing.

The bundled Java runtime is derived from Eclipse Temurin JDK 17 (GPLv2
with Classpath Exception); jlink includes its legal notices.
JSON-java 20240303 (public domain, see
https://github.com/stleary/JSON-java/tree/20240303) adapts the Android
org.json API for the desktop host. Its Maven artifact SHA-256 is pinned in
scripts/build_desktop.py. Neither dependency is included in the Android APK.

## Desktop workspace

At wide logical window sizes (1080px or wider, with sufficient height and
normal text scaling), the editor uses a resizable navigation rail, central
proof, project filmstrip and adjustment inspector. The active adjustment
category can be collapsed, and Focus view hides the panels without leaving
the editor. **F11** enters native full-monitor, borderless editing; the
minimal controls strip lets you exit or show the regular editor controls.
F11 or Escape exits fullscreen and restores the previous window and Focus
view. Full-screen preview remains a separate read-only inspection action.
Closing while fullscreen preserves the last windowed placement. Smaller windows and accessibility text sizes retain the shared
compact Android layout. The same editing callbacks, project library, render
recipes and preview logic run in both layouts.

Panel preferences are local to the Windows profile in
`%LOCALAPPDATA%\OpenReflection\desktop-layout.json` and are not part of
portable workspace archives. Native window placement is recorded in the
user's `HKCU\Software\OpenReflection` registry key; invalid or substantially
off-screen placements fall back to the runner's default size.

Automated tests cover logical layout geometry across desktop resolutions
and local panel preference validation and round-trip. Physical Windows
verification is still needed for mixed DPI, window placement on disconnected
monitors, native focus and actual desktop rendering responsiveness.
See [WINDOWS_ROADMAP.md](../WINDOWS_ROADMAP.md) for the phased checklist.

The Windows appearance settings offer the original shared design or optional
Fluent-inspired light, dark and system-brightness styles. Compact density is
independent of the edit recipe. The optional Windows accent uses the DWM
colourization colour and adjusts its contrast for button text. The opt-in
Fluent accent updates live on a Windows colour-change notification, as well
as on launch, resume and platform-brightness changes. Outdated replies are
ignored, and unavailable native colours fall back to the default Fluent
accent. The Pro Editor keeps its distinct accent. Desktop visual
preferences are saved separately in `desktop-visual.json`; they are not
included in Android workspace archives. The Fluent style uses Segoe UI
Variable where installed. App-authored controls use the actual Microsoft
Fluent UI System Icons in Fluent modes, pinned to
[fluentui_system_icons 1.1.273](https://pub.dev/packages/fluentui_system_icons/versions/1.1.273)
(MIT, Copyright Microsoft Corporation). Shared and Android modes retain
Material icons. The specialized NFC mark and framework-owned controls use
their original glyphs; font shaping and DPI appearance still need a physical
Windows check. Native Mica/Acrylic is not enabled.

The desktop command menu and Ctrl+K command search invoke the same editor
commands as Android buttons. Recent commands keep the last eight distinct
command IDs across launches, excluding commands unavailable in the current
context from the menu and palette. History is stored in the local
`desktop-recent-commands.json` file, not in portable workspace archives.
Open Help → Favourite commands (also searchable with Ctrl+K) to select up
to six quick-access actions. These appear in a compact strip when the window
has room, and at the top of the unfiltered command palette. The actions are
guarded just like the normal commands; unavailable tools cannot run. The
selection persists locally in `desktop-favourite-commands.json`.
Use Help → Customise toolbar to show or hide the quick-access strip, move
actions up or down, or reset its layout. Toolbar order is independent of the
command palette; newly selected favourites are appended and removed
favourites do not retain a toolbar position. Preferences are local in
`desktop-toolbar.json`.
Open Help → Keyboard shortcuts (also searchable through Ctrl+K) to change,
disable or reset a desktop command binding. Conflicting or invalid bindings
are rejected; Ctrl+K remains the recovery route and Escape still exits the
native fullscreen editor. Changes are local to `desktop-shortcuts.json`.
Ctrl+O opens a photo, Ctrl+L opens Library,
Ctrl+Z/Y undo/redo, Ctrl+Enter finishes the edit, Ctrl+S exports on the
Ready screen, F11 toggles native full-screen editing, and Ctrl+0 resets proof
inspection. Wheel zoom, Space-drag and middle-button drag operate on the
inspection viewport, not the underlying crop. The Frame category retains
its shared crop editing. Wheel adjustment steps by five; hold Shift for
single-step adjustments. Library Ctrl-click toggles selection and Shift-click
selects the visible range; right-click opens record actions. On wide Windows Library views, drag with the primary mouse button
from an empty margin or gap to select every visible record intersecting the
rectangle. Hold Ctrl or Shift to add to the selection. Escape, cancellation,
scrolling or resizing discards the drag; normal tile taps and touch gestures
are unchanged. The rectangle never selects hidden records or triggers a
record action by itself.

### Clipboard and Explorer import

The optional Windows installer adds OpenReflection as an **Open with** choice
for PNG, JPEG, BMP and GIF, without making it the default. A portable build
can also be chosen manually as an Open with executable. Opening one photo
launches a fresh editor using the ordinary import pipeline; unsupported or
multiple arguments do not open an image. Uninstall removes the installer’s
own Open with registration without changing existing defaults. Physical
Explorer interaction remains to be verified.

The same installer registers **.orlook** (saved look) and **.orlut**
(compatible EI41 v1 64³ colour table) as distinct Open with file types.
Choose OpenReflection as the default in Windows if you want subsequent
double-clicks to launch it. Opening a look asks you to name and save it;
a colour table asks for confirmation before replacing the prior Imported
LUT. Both use the existing validated importers and return to Home without
applying a recipe or rendering a photo. Cancel leaves stored data intact.
Generic .bin files remain available through the LUT chooser, not associated
with the app.

The Windows taskbar **Recent** Jump List can reopen supported recent files in
OpenReflection, using the same single-file startup flow. Successful single
photo imports, PNG and look exports, and confirmed compatible look/LUT
imports are submitted to Windows. The app does not maintain a separate list
of these paths, add ZIP or generic BIN files, or force Windows to show
recent files when the system setting or policy disables them. Physical
taskbar presentation and pinning remain to be verified.

After a successful PNG export, Home and the Save photo screen offer a
**Drag last exported PNG** icon. Hold the primary mouse button and drag
it into a Windows application that accepts file drops (or an Explorer
folder). This transfers a copy of the saved file, not the working project,
and never moves or deletes the original. The icon is hidden for ZIPs
or before a file has been exported; a missing file cannot be dragged.
Escape cancels the native drag. Physical external-application drop
validation remains pending.

Use **Ctrl+V** (Edit → Paste photo) to import a PNG or a Windows clipboard
bitmap. **Ctrl+C** (Edit → Copy rendered image) copies the approved six-ink
PNG plus a conventional Windows bitmap, without recording a file export.
Text fields keep their usual copy and paste keyboard behaviour.

Drop one supported photo from Explorer onto the app to import it, or drop
2–12 to choose Collage. When an approved image is ready to export, the
same multi-image drop also offers Batch export using its existing recipe.
The normal save confirmation and ZIP destination picker still apply.
Clipboard and drag-and-drop interoperability require physical Windows testing.

### Folder import and direct export

Choose **File → Import image folder** to import supported photos from the
top level of a folder. OpenReflection skips subfolders and links.

- With **1–12 photos**, use the usual import, Collage or Batch workflow.
- With **13–256 photos**, confirm the import and choose an output folder
  to add the photos to the batch queue. Cancel to leave the queue unchanged.

The queue holds up to 256 photos, including existing jobs. If the folder
contains more than 256 supported photos or the queue lacks space for the
whole batch, OpenReflection rejects the import without adding a partial batch.

Use **File → Export settings** to choose an optional default folder and
a safe PNG filename template. The template supports `[date]` and `[time]`;
for example, `Frame-[date]_[time]`. The normal Export PNG command still
opens the save dialog. When a rendered photo is ready, **Export to default
folder** saves directly using a unique name (e.g. `Frame-2.png` when
`Frame.png` already exists). These preferences are local to Windows,
not transferred in a workspace.



## Detached proof windows

Use **View → Detach live preview** to open the currently approved render
in a separate resizable Windows window. **Detach preview to another display**
prefers a connected display other than the main application; if there is only
one, the preview still opens there. The comparison page's detach menu can
instead open the aligned original and rendered images together. The detached
window stays open during editing and refreshes only after a final approved
proof (not intermediate drafts); it closes when the project is replaced or
left. Opening another detached preview replaces the existing window. A pair
from the comparison page is always an explicitly frozen snapshot.

Use the detached window's **View** menu to Fit (F), inspect at native 100%
(1), move to the next display (M), or close (Esc). Scroll to zoom, drag to pan,
and double-click for Fit/100%. Both comparison panes share the same inspection
coordinates. Live refresh preserves the window, zoom, pan and display
placement and does not steal focus. Its title identifies the last approved
proof; it remains visible during rendering or a failed render. Closing the
native window stops refresh without reopening it.

Display selection uses the connected monitors' work areas and responds to
DPI changes. Real multi-monitor placement, DPI and mouse interaction still
require physical Windows verification.


## Editing workflow

- In Frame, pull a corner grip diagonally with the mouse to resize about
  the opposite corner. The 3:4 output and existing Fit/Fill constraints
  remain authoritative; Undo treats the drag as one settled edit.
- **View → Adjustment history** or the inspector's history action shows
  the shared edit timeline. Choose any stage to restore it (including redo
  stages); **History tools** opens the existing bookmarks, comparison and
  branching workflow.
- **Ctrl+T** opens a photo in a new editor tab; **Ctrl+W** closes the active
  tab without deleting its saved project. A tab switch first saves the active
  project and reopens the selected project with its history. Only one native
  working source is retained; tabs are session-only, not a portable preference.
- **Ctrl+Shift+C** copies global adjustments and **Ctrl+Shift+V** applies them
  to another image as one undoable edit. Crop, rotation, border, simulation
  and image-local selective masks belong to the destination and are preserved.
  This clipboard is separate from Windows' photo clipboard.

### Phase 1 display verification

The app stores its normal window rectangle, monitor device name, work area
and effective DPI in the current user's WindowPlacementV2 registry value.
Legacy V1 placement remains readable. Restored bounds fit a single work
area, including when a monitor is disconnected. A spanning window may
therefore reopen on one display.

Physical acceptance checks still required on Windows x64:

1. Move an edited image between 100%, 125%, 150% and 200% displays,
   including a monitor left of the primary. Check text, pointer alignment,
   crop and unchanged adjustments at each transition.
2. Close normally, maximized, minimized and in F11. Restart after changing
   scale or disconnecting a display. Verify reachable title bar, taskbar
   clearance, normal bounds and Escape restoration.
3. Check Home and editor at 1080p, 1440p, 4K, 21:9 and 32:9. Resize panels,
   switch to compact width and back, and confirm saved panel preferences.

### Compare dithering methods

From the editor, choose **View → Compare dithering methods** (also in the
Dither options). Compare two to four different available methods on the
same crop, using the standard ink proof and otherwise fixed current recipe.
The panels identify their methods; select a panel or its A–D button to change its method,
inspect all proofs at the same zoom, or retry its failed preview. Use the
selected panel only after it is decoded to apply that method; Back leaves
the edit unchanged. Turn off PC-98 before comparing named methods because
PC-98 overrides them. Physical Windows comparison validation is pending.

### Snap Layout verification

The Windows runner uses the standard resizable Win32 frame and native maximize button. Full-screen editing temporarily removes that chrome and restores it on exit. On Windows 11, test maximize-button hover, Win+Z, snapping and unsnapping across display scaling and monitors before and after F11. The native style and placement tests verify the flags and geometry only. Actual shell Snap UI requires physical Windows testing.

### Desktop storage locations

Settings → Photo library → Desktop storage locations schedules a change for the next application startup. Choose a parent folder for a **new** OpenReflection-data or OpenReflection-cache child. Existing targets are rejected. Continue saving edits normally before closing the app; the workspace copy is made only at the next startup, with an exclusive storage lock. Files are staged and flushed, then the new directory is moved without replacing an existing directory. The active pointer is changed atomically only after copying. The previous workspace and cache are retained. Back up the workspace first if desired.

Portable mode is explicit and requires write access beside the executable. A marker and OpenReflection-data child travel with the app folder; app data and cache stay there. Native window placement remains a Windows user preference. To leave portable mode, choose a new separate workspace parent.

An unavailable configured workspace/cache fails startup rather than silently opening an empty one. If a pending migration cannot finish, the original remains available where possible and Storage displays the pending destination and failure status. Cancel the intent or choose a different new destination. Inspect any orphaned staging/destination copy manually before removing it. Do not delete your previous workspace until you have verified the new one. Filesystem and power-loss behavior across physical Windows volumes still require testing.

### Desktop CPU utilisation

In Settings → Editor & rendering, choose Automatic or a limit of one to four
render threads. The count includes the caller and is bounded by the processor
count reported to the JVM; the current effective cap is shown in the setting.
Automatic uses up to four threads on small jobs. Large independent stages
(at least 960,000 work units) can use five threads on six logical processors
or six threads on seven or more. Power saving limits work to two threads.
Manual caps remain valid across upgrades. These settings affect only independent
parallel render stages (including batch and previews), not the serial dithering
algorithm, entire JVM, operating-system scheduler, output quality or Android.
The renderer serializes requests; changes apply to subsequent work and are
stored locally outside portable workspace archives. Reducing the cap can lower
peak render CPU use at the cost of throughput. Physical Windows measurements
are still pending.

To benchmark the desktop CPU path, build with `python scripts/build_desktop.py`.
Compile `scripts/benchmarks/DesktopRender.java` with the desktop jar on the
classpath, then run `org.openreflection.handoff.DesktopRender` with the benchmark
classes and both desktop jars. For a comparable Windows PowerShell run use

```powershell
javac -cp build/desktop/openreflection-desktop.jar -d build/bench scripts/benchmarks/DesktopRender.java
java -XX:ActiveProcessorCount=8 -Xms512m -Xmx1g -cp "build/bench;build/desktop/*" org.openreflection.handoff.DesktopRender
```

The benchmark checks each result against single-thread output. It reports
medians for straight ARGB round trips, shadow masks and Skipper Balanced
rasterization on a deterministic 1200 × 1600 input. These timings exclude
file loading, PNG encoding, Flutter drawing and display latency.

### Desktop screen-reader acceptance

Desktop comparison split controls and the in-editor A/B split announce a
percentage and provide bounded increase/decrease actions. The zoomed
comparison navigator exposes directional pan actions, the current normalized
centre and arrow-key navigation. Both inspector divider widths are adjustable
by screen-reader actions, and unavailable/collapsed or continuously adjusting
panels do not expose a stale control. These actions reuse the existing
inspection or layout state; they do not render a new proof or change the
approved image recipe. Crop grips are mouse conveniences; the existing
framing zoom, pan and numeric controls remain the keyboard alternative.

Source and Flutter semantics tests are not physical Windows UI Automation
verification. On Windows x64, test Narrator and NVDA with Tab/Shift+Tab, arrow
keys and the reader's activation/adjustment commands:
- Home photo selection and recent items; Quick/Pro Editor, profile/dither
  search, history, Frame controls, Auto status/results and Cancel.
- A/B and Original/Rendered comparison: announce split percent, change it in
  both orientations, pan the zoomed navigator in both axes, preserve the
  selected artwork and leave without altering the edit.
- Resize both panels, collapse/expand, and verify focus and announcements
  at bounds, high contrast, system reduced motion and 200% text.
- Library Grid/Focus Carousel/Museum, selection/favourites/actions,
  Preferences search, Ready export and native file chooser, and the detached
  native proof window's title/menu/focus. Verify no duplicated/hidden actions
  or lost focus. Artwork remains visual; no automatic image description is
  generated. Physical screen-reader and native shell behavior are pending.

### Interrupted workspace writes

On Windows startup, before loading the project index or copying a workspace,
the host holds the existing exclusive workspace lock and examines its private
`.openreflection-write-journal` directory. A write is eligible only after the
new data and its recovery descriptor were flushed. The descriptor references a
known internal file and same-directory temporary, with SHA-256 fingerprints of
the previous destination (or its absence), the previous modification timestamp, and prepared bytes. Recovery uses an
atomic replacement only when the previous content and timestamp and the staged bytes still match. A previously
committed replacement is recognized without replay. Changed destinations,
malformed or ambiguous descriptors, missing source artwork, and damaged or
missing staged data remain untouched. Anonymous incomplete temporary files are
not guessed or deleted. Recovery never follows links or writes external exports.

If any committed recovery records need review, a notice on startup and in
Settings → Photo library → Desktop storage locations reports it; scheduled
storage migration remains paused. Back up the current workspace and the
recovery directory before investigating it. Do not delete the original or
apply a recovery file manually over a newer edit. The old workspace and
migration intent remain available. Completed normal writes remove their
descriptor; an unsuccessful explicit write attempts to remove its descriptor and temporary. If volume access prevents abort cleanup, a durable prepared write may still be eligible on restart; the recovery notice makes that visible and a changed destination is never replaced. A filesystem
that cannot atomically replace an app-owned file reports failure rather than
falling back to an unsafe replacement.

This is conservative file-level recovery for the desktop AtomicFile adapter:
project PNG/thumbnail/state, library metadata, preferences and Windows local
settings. Existing staged workspace archive and recently-deleted flows retain
their existing validation/rollback behavior. It is not a guarantee of an
entire multi-file transaction or recovery of unsaved in-memory edits. Physical
Windows verification is still required on NTFS and supported removable volumes:
force-close at each prepare/replace stage, restart, check exact last eligible
project/source/preferences, test a newer destination and permission failure,
then confirm a pending workspace/portable migration preserves the original.
Test abrupt power loss separately; filesystem/directory-metadata durability
depends on the actual volume and operating system.

Durability has a measured cost. The optional synthetic benchmark builds the
unchanged desktop backend and compares 40 alternating paired writes of the
same roughly 4 KiB JSON payload, after five warm-up pairs. Both writers flush
the file and replace it; the candidate also validates, fingerprints and flushes
the recovery record. Every written byte is checked. On a local Linux x86-64
OpenJDK 21 host, an initial run gave median 0.190 → 1.761 ms and p95
0.717 → 4.916 ms. The final timestamp-aware candidate rerun while other automated tests were active measured median 0.229 → 2.426 ms, p95 0.707 → 11.526 ms, with exact bytes. These are isolated local filesystem operations, not total
editor latency or Windows measurements. Reproduce after building the backend:

```
python scripts/build_desktop.py
java --class-path "build/desktop/openreflection-desktop.jar:build/desktop/json.jar" scripts/benchmarks/WorkspaceWrite.java
```

On Windows use a semicolon instead of a colon in the classpath. The benchmark
uses disposable synthetic files, not the active workspace. Repeat on Windows
and on a slow supported removable drive before drawing performance conclusions.

### Editor chrome polish

The navigation rail and adjustment panel retain their existing dimensions,
scroll positions and shared controls. Subtle header and status separators
distinguish chrome from content. The active project tab has a full-contrast
title and an accent underline; tab and filmstrip selection feedback and
command/divider hover feedback use the shared fast settle curve. Feedback
is limited to the small chrome surface; it does not animate the artwork.
Reduced motion, disabled decorative animations and continuous edits settle
these feedback effects immediately. Project IDs key tab and filmstrip
items so closing or reordering them does not reuse another project's
highlight. When switching projects remounts the editor, the new active marker
is visible on the first frame and settles without retaining the previous
project's artwork.

Verify on a physical Windows x64 system at 100%, 150% and 200% display
scale in both shared and Windows-specific themes, including high contrast:
- Switch projects, close/reorder tabs, and resize the tab strip; selected
  titles and indicators should remain readable and the close hit areas
  should not move during feedback.
- Move quickly between commands and dividers; change system animation
  settings while feedback is running, and adjust a slider continuously.
  The feedback should settle without a flash, extra render or lost focus.
- Collapse and restore the panels, check the filmstrip and status bar,
  and distinguish full-screen editing from full-screen artwork preview.
- Inspect profile-mode accents (Quick and Pro), keyboard focus and
  Narrator announcements throughout. Measure UI/raster frame timing on the
  target GPU before drawing conclusions about physical smoothness.

These checks supplement the automated widget-level coverage. They are not
claims of physical Windows visual or performance verification.

### Quick and Pro editor navigation

Use the left pane to switch between Quick and Pro, compare colour tables or dithering methods, or detach a preview. Select a section to return from History or reopen a hidden inspector. Alt+1 through Alt+5 select Frame, Looks (Profile in Quick), Colour, Dither and Adjust in order. Existing shortcut assignments take priority. On 3.78 or later, wider editor windows also offer Library, Editor, Batch and Transfer navigation beside Home; the **+** button stays beside the final project tab.

Quick keeps the current image type, colour table and finish visible in the
inspector, with direct selection controls and compact adjustments. Pro uses
a labelled Tools pane and a Properties pane. In 3.77 or later,
**Tools → Options** opens the active section’s options. Filter, texture, Selective, Mixer and Lab remain backed by
the same editor commands and recipe IDs. Frame exposes border and Lanczos
resampling directly, and Dither exposes automatic/on/off edge damping.

F6 and Shift+F6 move focus among the visible tool, canvas and property panes
unless that shortcut is already assigned. Tab and Shift+Tab move between
controls. Inline numeric fields accept Enter, Escape and up/down arrow keys.
The mouse wheel scrolls the inspector normally. Ctrl+wheel changes the hovered
slider by five and Shift+wheel changes it by one, using the numeric range.
Both modes retain the compact layout at small window sizes or large text
scales. Android uses the existing touch editor.

Outside crop mode, Ctrl+plus and Ctrl+minus step through the preview zoom levels. The numeric keypad and the buttons beside the zoom menu work too. Ctrl+0 returns to fit. Zoom keeps the centre of the preview in place and leaves the crop unchanged. In 3.77 or later, use the View and Image menus or right-click the canvas for preview and inspection commands; see [Check an image](windows-editor.md#check-an-image). In 3.76, scroll over the canvas toolbar to reach commands that do not fit.

### Library selection on Windows

Ctrl+F focuses search. Escape returns focus to the collection. Use arrows, Home, End or Page Up/Down to select and scroll. Hold Shift to extend or shrink the range. Ctrl+arrows move the focus outline independently and Space toggles the focused image. Ctrl+A selects the visible collection and Ctrl+I inverts the selection. Search and filters limit the scope of both commands.

Ctrl-click individual images, Shift-click a range, or draw a rectangle from a gap. Right-click a selected image or press Enter for group actions. Drag a selected image to an album in the sidebar to assign the group. The wide selection toolbar includes album assignment, comparison of two to four photos, export and available classification tools. Delete opens confirmation in Projects, Exported and Recently deleted. Escape clears the selection.

### Auto on Windows

From 3.95, **Auto** and its settings are pinned above the scrollable right
options panel. Use the header if the panel is hidden or space is limited.
A successful **Apply**, **Use A** or **Use B** returns to the editor; Back
from Compare returns to suggestions without applying either result.

Wide windows place the comparison controls below the preview. Open score details to inspect the selected result alongside the grid when space permits. Drag the divider to resize the grid or double-click it to reset. Right-click a candidate for pinning, scores, comparison or Apply.

Arrow keys follow the displayed order, including pinned results. Home and End jump to the first and last suggestions. Numbers 1–9 select by position. In grid view, P toggles a pin and D toggles details. R toggles the reference, Ctrl+0 resets zoom, C opens comparison and Ctrl+Enter applies the selected result.

In side-by-side comparison, S swaps the pair, I switches between E Ink preview and ink pixels, and D opens the score breakdown.

## Paired Library synchronization

Use the existing phone pairing and the Library's **Library sync** menu to
exchange editable projects, favourites, Recents and Sent/Exported records over
private Wi-Fi. See [the sync protocol, deletion rules and hardware checklist](library-sync.md).
