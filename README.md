# OpenReflection

**Turn photos, illustrations and book pages into pictures for your Reflection Frame.** OpenReflection is a free, open-source Android app. Choose a picture, preview how it will look on six-colour E Ink, then tap your phone against the frame to send it.

[**Download the Android app**](https://github.com/Cinnamoni/OpenReflection/releases/latest) · [Send your first photo](#send-your-first-photo) · [Use Official settings](#use-official-settings) · [What’s new](CHANGELOG.md)

[![Android build](https://github.com/Cinnamoni/OpenReflection/actions/workflows/release.yml/badge.svg)](https://github.com/Cinnamoni/OpenReflection/actions/workflows/release.yml)

Your images are processed on your phone. You can edit and send local photos offline. **The official Reflection Frame app is optional.** To use its default colour table, install a compatible version and turn on **Settings → Official support**.

> This guide covers the 2.00 code on GitHub. The latest published APK may have fewer features. Check the version on the [Releases page](https://github.com/Cinnamoni/OpenReflection/releases).

## What you can do

- **Get a quick recommendation.** Compare Natural, Vibrant and Smooth previews of your photo, or let **Auto** pick settings for you.
- **Make the picture fit.** Keep the entire image, fill the frame, or pinch and drag to choose the crop.
- **Choose a look for the subject.** Choose **Default** for a balanced starting point, **People** for portraits, **Nature** for outdoor photos, **Anime** for illustrations, **Cel Shade** for smooth fills and sharp outlines, or **Manga** for black-and-white artwork. Older projects and saved looks still use their original profiles.
- **See the difference.** Compare edits side by side, magnify fine details and switch on an optional E Ink preview.
- **Create a collage.** Arrange 2–12 photos in a grid, an asymmetric layout or a collection of instant prints. Drag each photo inside its space to reframe it.
- **Display a book page.** Open an EPUB, CBZ or PDF and send a page to the frame.
- **Keep your favourite edits.** Resume a project, undo changes or save a look to reuse on another picture. Your original gallery photo stays unchanged.

## Install on Android

You’ll need a **13.3-inch Skipper or 10-inch Ringlet** with a 1200 × 1600 Spectra 6 display and an **ARM64 Android phone running Android 12 or later** with NFC and Bluetooth Low Energy. Ringlet transfers are experimental and have not been verified on physical hardware. There is no iPhone version.

On first launch choose the screen size. Change it later under **Settings → Frame hardware**. Both models use the same image dimensions. The selected model controls viewing-distance simulation and camera calibration. Existing measurements stay with Skipper. Tap the matching frame to send via NFC. The choice does not pair a specific serial number.

1. On your phone, open the [latest release](https://github.com/Cinnamoni/OpenReflection/releases/latest).
2. Under **Assets**, download the file ending in **.apk**. The ZIP files contain source code.
3. Open the APK and follow Android’s installation prompts.
4. Turn on **NFC** and **Bluetooth**, then open OpenReflection.

You can replay the introduction from **Settings → Getting started**. Tap **Norsk** on the home screen for Norwegian controls.

## Send your first photo

1. Tap **Choose photo** and select a picture.
2. Open **Frame**. Choose **Fit** to show the whole picture or **Fill** to cover the screen. Pinch to zoom and drag to reposition.
3. Tap **Auto** to apply a recommendation. If you prefer to choose, open **Looks** and tap a preview. The star marks a suggestion.
4. Turn on **E Ink preview** to estimate the result. This switch only changes the preview.
5. Tap **Send**. Allow **Nearby devices** access if Android asks. If you see a review screen, tap **Send to frame**.
6. Hold the back of your phone against the frame’s NFC corner until the app detects it. Move the phone away from the corner and keep it nearby until the transfer finishes.

**Each new picture needs a fresh tap.** NFC identifies the frame. Bluetooth transfers the image. The display may take a little longer to refresh after the phone says **Photo sent**.

## Choose a colour style

Open **Colours** in Quick Edit or **Color** in Pro Edit. Hold a thumbnail for a description. Select **Off** to bypass colour calibration.

| Style | Try it with | What changes |
|---|---|---|
| **Standard** | Everyday images | The original Prism 6 colours, with deep shadows and rich reds |
| **Portrait Soft** | Faces and family photos | Softer contrast and gentler skin tones |
| **Landscape** | Forests, coastline and sky | More separation between dark and light areas and stronger greens and blues |
| **Cel Colour** | Anime and graphic art | Bolder pinks, violets and reds |
| **Pastel Wash** | Watercolours and soft illustrations | Lighter midtones and muted colours |
| **Adaptive** | Mixed scenes | Blends the six local styles using neighbourhood colour, brightness and detail |
| **Night Glow** | City lights and dark illustrations | More visible shadow detail and brighter coloured lights |

Standard is the base colour table for the Default profile. New photos normally start with Skipper Balanced. Change this in **Settings → Editor & rendering → Default profile**. Your choice is saved for future photos; existing projects and saved looks keep their settings. Older explicit startup colour choices remain active until you select a default profile. Saved looks using Prism 6 or a retired local table open with Standard. The five new styles use Standard as their starting point and incorporate optional camera correction. Standard itself stays fixed.

### Sharpen line art

In **Adjust**, choose **Adaptive sharpening**. Start around 40 for soft outlines. The control defaults to zero and works independently of Sharpness. It acts after optional Kuwahara smoothing and before colour calibration. It limits contrast changes to the local tonal range.

### Fingerprint

Choose **Image finish → Fingerprint** (or **Dither → Fingerprint** in Pro Edit). Use **Pattern size** in the sliders menu to change ridge spacing. Try 16 for flowing loops or 24 for a bolder print. Midtones show the pattern most clearly. It works in colour and monochrome.

### Adjust dithering while you edit

Open **Image finish** (Quick Edit) or **Dither** (Pro Edit). Tap the method name to choose a pattern. Drag the percentage slider to see a fast preview. Release it for the full-resolution result. Double-tap the percentage to restore 100%. At 0% the editor uses solid inks.

For anime or drawn artwork, choose **Kuwahara + Jarvis**. Open the sliders beside the method and choose **Smoothing**. Start at 65% for light texture, lower it for fine pencil strokes, or set it to zero for ordinary Serpentine Jarvis. Smoothing happens before colour calibration. The strength slider separately controls how much dithering is applied.

Try **Serpentine Jarvis** for broad gradients, **Serpentine Sierra** for fine contours, or **Spectra Ostromoukhov** for tone-dependent diffusion. The latter interpolates sampled weights from [Ostromoukhov’s variable-coefficient method](https://www.iro.umontreal.ca/~ostrom/publications/pdf/SIGGRAPH01_varcoeffED.pdf) and uses the target luminance to share one kernel across the colour channels. All three use the selected calibration before diffusion and support Manga in black and white.

## Paperless profile

Choose **Profile → Paperless** for the 13.3-inch DKE Spectra 6 calibration. The built-in table uses [six camera-measured solids and 45 mixtures](https://docs.paperlesspaper.de/panels/dke-13-3-inch). The Official dithering option runs serpentine Floyd–Steinberg with the DKE palette and selectors. No external app or LUT is required.

The preset uses saturation 99, contrast 100, table brightness +1 and full diffusion without sharpening or edge damping. These settings were selected by comparing rendered ink proportions against the measured two-ink recipes. Physical appearance depends on panel and lighting.

## Skipper colour table

**Skipper** is a standalone table derived from a real Skipper panel camera calibration, independent of Standard, My Frame, Imported and Official. Select it under **Color calibration → Skipper**, start at table brightness 0%, and try **Adaptive regional** dithering. It uses exact trilinear interpolation, bounded OKLab residual regularisation, soft colour compression, a monotonic neutral curve and a limited simulator-validated correction for pigment averages. The original six ink anchors and all selectors are unchanged. The LUT is not a vendor table or a new pigment model. Physical colour accuracy still depends on panel and light; the simulator is not a fresh physical measurement.

The bundled resource is an ordinary OpenReflection camera EI41 snapshot (64³, ORC1 flags 7). To regenerate it from your own original Skipper Pro export, with NumPy and SciPy installed:

```sh
out=$(mktemp -d)
javac -sourcepath android/app/src/main/java -d "$out" tests/SkipperBench.java
java -cp "$out" org.openreflection.handoff.SkipperBench standard "$out/standard.bin"
python3 scripts/generate-skipper.py OpenReflection-Skipper-Pro.bin "$out/standard.bin" Skipper.bin --work "$out/fit" --bench-classpath "$out"
```

The source camera export is not bundled. See `scripts/skipper-metrics.md` for the original generation's numerical checks and simulator results.

## Skipper Anime

Choose **Profile → Skipper Anime** for Anime processing with Adaptive dithering at strength 100. It selects the built-in Skipper colour table, or keeps **Imported** if you already selected a compatible OpenReflection camera LUT. Framing and existing image adjustments are preserved.

Three more **Profile** shortcuts use Skipper (or keep a compatible selected Imported table):

- **Skipper Balanced**: the general-purpose hybrid with light, flat-only dot breakup.
- **Skipper Stronger Fills**: stronger dot breakup for broad, flat colours.
- **Skipper Stock Approx**: the existing ErrorDiffusion Approx renderer, useful for mist and fine detail.

All three start at 100% with Smart strength, edge damping and sharpening off. The two hybrids automatically taper the green-only screen in dark teal based on the source colour; strong green ramps retain the existing screen. The hybrids also avoid paper-white ink inside deep shadows while leaving highlights, their edges, and grayscale interiors eligible. The hybrids can also reopen compressed shadow detail and replace unwanted blue clusters in muted shadows with a feathered, luminance-matched mix. Strong source blues are left alone. Other profiles and saved option IDs are unchanged.

## Imported colour table

In Settings, choose **Import .bin LUT** and select a Spectra 6 EI41 v1 binary table (1,048,626 bytes). The format contains a 32-byte header, six RGB inks, 64³ RGB targets and 64³ ink selectors. OpenReflection interpolates the targets trilinearly. Other binary formats and previous packed tables are unsupported.

The app validates the file before replacing the active table and saves it privately outside Android backups. Import again to replace it. No LUT file is bundled.

To export a camera calibration, open **Settings → Camera calibration → Calibration profiles → Export active LUT (.bin)**, or select **Export LUT (.bin)** from the menu of a saved calibration profile (it does not need to be active). The Android file picker lets you choose a location/name. The file is a 1,048,626-byte EI41 v1 snapshot of the generated **My Frame** LUT, including the six-pigment palette, 64³ colour targets and selectors. The two normally reserved header words carry an OpenReflection marker and sampling flags so reimport preserves the LUT mapping and neutral-guard policy rather than forcing interpolation. Ordinary third-party EI41 imports are unchanged. Other readers that require zero reserved words may not accept this extension.

Use **Settings → Colour tables → Import .bin LUT** to reopen the file, then select **Imported** in the editor. Supported for six-, 51- and 96-colour calibrations. The file captures the fitted table, not the raw measurement set, the active profile, or editing controls. Match the table brightness and dithering settings when comparing; importing does not replace My Frame measurements or change the derivative-table base. A new imported file replaces the previous Imported table.

Select **Colour calibration → Imported** to use the table with your chosen dithering method. The table has its own brightness control, initially neutral. **Remove imported LUT** deletes the private copy. Standard+ always uses the built-in table and its profile retains Adaptive.

## Official dithering

Choose **Dither → Official** with any colour table, including Off. This runs serpentine Floyd–Steinberg at 100% with edge damping and sharpening disabled. Switching methods restores your previous controls. The standalone method works without the Reflection Frame app. **Profile → Official** also selects the verified table and requires Official support.

For other methods, use **Sharpening** in the Dither menu to bypass both sharpening sliders. **Edge damping** appears for methods that support it. Both switches retain the slider amounts when turned off.

## Use Official settings

Already have [Reflection Frame](https://play.google.com/store/apps/details?id=com.feibi.frame) installed? Turn on **Settings → Official support** and return to the editor. This switch is off by default. If it recognises the official app’s Spectra 6 Default v2 colour table, you’ll see **Official** and **Enhanced Official** in the editor. Enhanced Official blends the eight surrounding RGB targets using trilinear interpolation. It retains the original ink references and selector and has a separate brightness control.

| What you want | Where to tap |
| --- | --- |
| Apply the verified table and Official dithering preset while keeping framing | **Profile → Official** |
| Start over with the full Official preset | **Looks → sliders icon → Official** |
| Keep your crop and edits and change only the colour table | **Colours → Official** in Quick Edit, or **Color → Official** in Pro Edit |
| Smooth gradients while keeping your current dithering method | **Colours → Enhanced Official** |
| Start new photos with Official | Choose **Official** under **Settings → Editor & rendering → Default profile**. The startup colour toggles still apply to profiles that use the startup colour table. |
| Use the manufacturer’s own image processing | **Tools → Open Reflection Frame**, then choose the original photo there |

**The full preset resets your crop and edits.** It centres the whole image, resets rotation and zoom, clears filters and local edits, and restores neutral brightness, contrast and saturation. Tap **Undo** to return to your previous edit.

OpenReflection reads the verified table from the installed app and keeps it in memory. It uses its own resizing and dithering, so the result can differ from the manufacturer’s app. The shortcut opens that app without sharing your picture or edits.

OpenReflection builds each table once and applies one lookup per pixel. Turning Official support on or off leaves these colours unchanged. **Off** bypasses colour calibration.

**Can’t find Official?** Check that support is on and the installed app has the supported table. Switching support off hides both Official tables and the app shortcut, clears **Start with Official** and switches active Official edits to **Off**. Saved looks retain their settings for later use.

## Get more out of the editor

The frame has six inks — black, white, red, yellow, blue and green. It creates the appearance of other colours by placing tiny dots next to each other. This is called **dithering**. In Quick Edit, **Image finish** controls the dot pattern and **Colours** controls how the photo’s colours are mapped to the frame.

| If you want to… | Try this |
| --- | --- |
| Smooth out gradients | Start with **Image finish → Clean**. In Pro Edit this is **Adaptive ordered**. |
| Keep outlines crisp | Try **Detailed**, called **Adaptive** in Pro Edit. Below Shadow cutoff (64/255 by default), edge damping and sharpening are disabled. |
| Bring out pinks and purples | Pair **Cel Shade** with **Cel Colour**. |
| Compare two versions | Tap **Pin A**, make a change, then tap **A/B** and drag the divider. |
| Check the original | Hold the eye button. Release it to see your edits again. |
| Save or reuse a look | Open **Looks → sliders icon → Saved looks**. Save the current look or tap a saved thumbnail to apply it. |
| Recover an earlier edit | Open **Tools → History** to compare, restore or continue in a new project. |

For more control, open **Tools** (three dots) and select **Switch to Pro Edit**. Switching modes keeps your edits. Pro Edit adds a colour mixer, selective adjustments, textures and **Lab**, where you can compare four versions of the same picture.

### Beyond a single photo

- **Create collage** is on the home screen. Once opened in the editor, the collage is saved as one combined picture.
- **Settings → Open book** lets you choose a page to review and send. Each page needs its own NFC tap.
- **Settings → Camera calibration → Start calibration wizard** guides you through Standard or Professional measurement and saving. Resume an unfinished session on the same frame type. Manual calibration remains available.
- **Settings → Camera calibration** offers Standard (one V2 sheet, 60 patches, 51 saved colours) and Professional (two V2 sheets, 120 patches, 96 saved colours, including 45 three-pigment mixtures).
- Review and send sheet 1, wait for the display to finish refreshing, then photograph it in diffuse light with all four coded rings visible. The review shows measured swatches, sampling locations and heuristic quality scores; retake if lighting, clipping or patch consistency is poor.
- In Professional mode, accept the first sheet, send sheet 2 and repeat in the same lighting. The active calibration is not changed until both sheets are accepted and their neutral endpoints and ink colours agree. Incomplete Professional sessions are not persisted when leaving Settings. Existing six- and 51-colour profiles are still supported.
- The new sheet is packed directly into pigment codes and uses spatially distributed neutral references, linear-light region sampling and a bounded local illumination correction. Camera readings are estimates, not certified colourimeter measurements. The Classic Studio can use the Standard sheet; the two-sheet flow is in the main Settings.
- **Manage** lets you search and organise projects. Uninstalling the app or clearing its storage removes local projects. Export any looks you want to keep before reinstalling.

### Performance

- **Settings → Editor & rendering → Performance** controls draft size and background work. Power saving limits workers, cache size and speculative suggestions. Balanced adapts to rendering latency. Performance favours larger settled previews. Battery saver, low RAM and thermal pressure can limit all three modes. Final output remains 1200 × 1600.
- **Tools → Auto preferences → Search depth** selects Fast (up to 40 initial drafts, 12 shortlisted, 6 detailed and 3 native), Balanced (up to 72, 18, 10 and 6, reduced under load), or Thorough (original search, default). Smaller searches may choose different edits. Scoring retains native artifact checks.
- Full screen and the inspection lens reuse the editor texture when available. Pinned images, transfer snapshots and portable files still use independent bytes.

### Preview and Auto controls

- Use **Tools → Auto preferences** to choose a scoring preference and lock the selected colour table, dithering/profile, brightness, saturation or framing. Framing is locked by default. Unlocking it allows centred Fit and Fill drafts.
- **Compare colours** lets you choose either table independently and inspect the same crop, adjustments and dithering. Only the chosen table is applied to the editor.
- With Advanced adjustments enabled and Adaptive selected on a colour image, **Tools → Shadow inspection** shows the actual regional fallback in a 600-pixel preview. Blue denotes shadow fallback, yellow denotes pixels just above the threshold, and green denotes normal Adaptive processing. Optional red marks mapped black/white endpoints; these are indicators, not a physical clipping measurement. The inspection is temporary and never changes the transfer raster.
- Recent completed rasters are kept within a bounded per-render-lane cache and evicted on memory pressure. Returning to a previous crop can reuse its six-pigment raster.

## Troubleshooting

| Problem | What to try |
| --- | --- |
| The phone doesn’t detect the frame | Wait for the tap prompt. Check NFC is on and slowly move the back of the phone over the NFC corner. |
| The tap works but sending stalls | Check Bluetooth and the **Nearby devices** permission. Start a new send and tap again. |
| The previous picture is still visible | Wait for the transfer and the frame’s refresh to finish before sending another picture. |
| Android won’t install an update | Check the [signing and upgrade notes](docs/signing.md). Version 1.00 used a different signing key. Back up your work before uninstalling. |

Still stuck? [Report a problem](https://github.com/Cinnamoni/OpenReflection/issues/new/choose) with your phone model, Android version, app version and the last message you saw. Leave out personal photos and device identifiers.

## For developers

<details>
<summary>Build, test and explore the source</summary>

Use Flutter 3.24.5, JDK 17 and Android SDK 34. Run these commands from the repository root.

```sh
python3 scripts/audit.py
bash scripts/test-java.sh
flutter pub get
flutter test
flutter build apk --release --no-shrink --target-platform android-arm64
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Local builds use a debug key unless release signing is configured. See [signing and upgrades](docs/signing.md).

The [Flutter editor](lib/) calls the [Android implementation](android/app/src/main/java/org/openreflection/handoff/) for rendering and transfers. The [Flutter tests](test/) simulate the Android connection. The [Java tests](tests/) use synthetic images and protocol fixtures. Physical frame comparisons are still needed to judge colour accuracy.

The Official preset uses Lanczos3 resizing, the verified 64³ RGB transform, six ink references and the ink selection table. OpenReflection uses serpentine Floyd–Steinberg at full strength with edge damping, sharpening and clarity boosts disabled. These are compatibility choices. The manufacturer’s exact processing settings are unverified.

[Transfer design](docs/transfer.md) · [Interoperability](INTEROPERABILITY.md) · [Provenance](PROVENANCE.md) · [Contributing](CONTRIBUTING.md)

</details>

## Licence

OpenReflection is an independent project unaffiliated with the frame manufacturer. It is licensed under [GPL-3.0-only](LICENSE). See the [third-party licences](THIRD_PARTY.txt), [Gradle Wrapper notice](docs/Gradle-NOTICE.txt) and [project notices](NOTICE.md).

### Software updates

Open **Settings → Software updates** to check for stable GitHub releases, read release notes and download the ARM64 APK. Automatic checks are enabled by default and occur at most once per day when the app is opened or resumed. They can be switched off; manual checks remain available. No account or access token is needed. Download and installation require user action. The updater verifies the release version code, package name, current signing certificate, download length and any SHA-256 digest supplied by GitHub. Android validates the APK during its normal installation confirmation. The update installs over the existing app and keeps its data. A differently signed build is refused; do not uninstall the app to bypass this check.
