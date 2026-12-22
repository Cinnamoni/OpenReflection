# OpenReflection

OpenReflection is a free, open-source Android app for sending photos, artwork and book pages to a Reflection Frame. Crop and preview your picture on your phone, then tap the frame to send it. Local photos can be edited and sent offline; the manufacturer’s app is optional.

[**Download for Android**](https://github.com/Cinnamoni/OpenReflection/releases/latest) · [Send your first photo](#send-your-first-photo) · [Troubleshooting](#troubleshooting) · [Release notes](https://github.com/Cinnamoni/OpenReflection/releases)

[![Android build](https://github.com/Cinnamoni/OpenReflection/actions/workflows/release.yml/badge.svg)](https://github.com/Cinnamoni/OpenReflection/actions/workflows/release.yml)

## Install on Android

- **Phone:** ARM64 Android 12 or later, with NFC and Bluetooth Low Energy. There is no iPhone version.
- **Frame:** 13.3-inch Reflection Frame Skipper. The 10-inch Ringlet option is experimental; transfers have not been verified on a physical Ringlet.

1. On your phone, open the [latest release](https://github.com/Cinnamoni/OpenReflection/releases/latest) and download the **ARM64 APK** under **Assets**. You don’t need the source ZIP.
2. Open the APK and follow Android’s prompts. Turn on **NFC** and **Bluetooth**.
3. Open OpenReflection and pick your frame model. You can change it later in Settings. Tap **Norsk** on the home screen for Norwegian controls.

Already installed? Open **Settings → Software updates**, then tap **Check for updates**. If there’s a new release, tap **Download update**, then **Install update** and confirm in Android. A normal update keeps your projects and calibrations. If Android refuses the update, don’t uninstall to get around it; see the [signing and upgrade notes](docs/signing.md).

## Send your first photo

1. Tap **Choose photo**. In **Frame**, pick **Fit** to keep the whole picture or **Fill** to cover the screen. Pinch or drag to adjust the crop.
2. Tap **Auto** for a suggested look, or leave the current look as it is. **E Ink preview** is optional: it shows an estimate and doesn’t change what gets sent.
3. Tap **Send**, allow **Nearby devices** if asked, and confirm with **Send to frame** if a review appears.
4. Hold the back of your phone against the frame’s NFC corner. Once it detects the frame, move the phone away from the corner but keep it nearby until sending finishes. When the app says **Your frame is refreshing**, wait for the frame to finish before sending another photo.

Each picture needs a new tap. NFC finds the frame; Bluetooth sends the image. Your original photo stays unchanged.

## What to try next

- **Choose the look new photos start with.** On 2.62 or later, open **Settings → Editor & rendering → Default profile**. New installs start with **Skipper Balanced**; changing the default won’t affect saved projects.
- **Try a different look.** Open **Looks** to compare presets. For an illustration on a Skipper, try **Profile → Skipper Illustration** (called **Skipper Anime** before 2.63).
- **Return to a saved project.** Tap **Home** in the editor, then open **Library → Recent**. Tap a project to reopen it, or choose **Continue editing** for the latest one. In **Manage**, version 2.68 or later shows your 24 most recent projects first. Tap **View all** to see older saved projects.
- **Keep a project easy to find.** On 2.71 or later, open a project’s **⋮** menu in **Recent** and choose **Favourite**. Use the **Favourites** filter in **Manage** to find starred projects.
- **Try another format.** Select **Create collage** on the home screen, or open a book from Settings to send a single page.
- **Already use the Reflection Frame app?** Turn on **Settings → Reflection Frame support**. If OpenReflection recognises the installed app’s colour table, try **Profile → Reflection Original**. See [Use Reflection Frame calibrations](#use-reflection-frame-calibrations).
- **Go further when you need to.** Use **Tools → Switch to Pro Edit** for more controls. You don’t need to import a colour table or calibrate your camera to send your first photo.

**Optional storage limit (2.72 or later):** **Settings → Photo library → Auto-delete old projects** is off by default. If you set a limit, saving a new project can permanently delete the oldest non-favourite projects above that limit. Favourites don’t count toward the limit. Original photos and sent copies aren’t touched by this setting.

## Troubleshooting

| Problem | What to try |
| --- | --- |
| The phone doesn’t detect the frame | Wait for the tap prompt, check NFC, and move the back of the phone slowly over the frame’s NFC corner. |
| The tap works but sending stalls | Check Bluetooth and **Nearby devices** permission. Tap **Retry**, then tap the frame again. |
| The previous photo is still visible | Wait for the transfer and the display refresh to finish. |
| Android won’t install an update | See [signing and upgrades](docs/signing.md). A different signing key can prevent an in-place update. Uninstalling or clearing app storage can erase local work. |

Still stuck? [Report a problem](https://github.com/Cinnamoni/OpenReflection/issues/new/choose) with your phone model, Android and app versions, and the last message you saw. Leave out personal photos and device identifiers.

## Advanced guide

<details>
<summary>Colour tables, dithering, calibration and editor settings</summary>

## Choose a colour style

Profiles, colour tables and dithering methods have distinct names in both Quick and Pro Edit. Search using the current or previous labels. Existing saved projects, looks and favourites keep their original identifiers.

Open **Colours** in Quick Edit or **Color** in Pro Edit. Hold a thumbnail for a description. Select **Uncalibrated** to bypass colour calibration.

| Style | Try it with | What changes |
|---|---|---|
| **Prism 6** | Everyday images | The original Prism 6 colours, with deep shadows and rich reds |
| **Warm Portrait** | Faces and family photos | Softer contrast and gentler skin tones |
| **Natural Vivid** | Forests, coastline and sky | More separation between dark and light areas and stronger greens and blues |
| **Illustration Vivid** | Anime and graphic art | Bolder pinks, violets and reds |
| **Soft Pastel** | Watercolours and soft illustrations | Lighter midtones and muted colours |
| **Adaptive Blend** | Mixed scenes | Blends the six local styles using neighbourhood colour, brightness and detail |
| **Night Lift** | City lights and dark illustrations | More visible shadow detail and brighter coloured lights |

Prism 6 is the base colour table for the Classic profile. New photos normally start with Skipper Balanced. Change this in **Settings → Editor & rendering → Default profile**. Your choice is saved for future photos; existing projects and saved looks keep their settings. Older explicit startup colour choices remain active until you select a default profile. Saved looks using retired local table IDs open with Prism 6. Most creative styles inherit the active derivative base in this order: Reflection Default v2, My Calibration, then Prism 6. The picker shows the current base below each derivative. Prism 6 itself stays fixed.

### Sharpen line art

In **Adjust**, choose **Adaptive sharpening**. Start around 40 for soft outlines. The control defaults to zero and works independently of Sharpness. It acts after optional Kuwahara smoothing and before colour calibration. It limits contrast changes to the local tonal range.

### Fingerprint

Choose **Image finish → Fingerprint Ridges** (or **Dither → Fingerprint Ridges** in Pro Edit). Use **Pattern size** in the sliders menu to change ridge spacing. Try 16 for flowing loops or 24 for a bolder print. Midtones show the pattern most clearly. It works in colour and monochrome.

### Adjust dithering while you edit

Open **Image finish** (Quick Edit) or **Dither** (Pro Edit). Tap the method name to choose a pattern. Drag the percentage slider to see a fast preview. Release it for the full-resolution result. Double-tap the percentage to restore 100%. At 0% the editor uses solid inks.

For anime or drawn artwork, choose **Kuwahara + Jarvis**. Open the sliders beside the method and choose **Smoothing**. Start at 65% for light texture, lower it for fine pencil strokes, or set it to zero for ordinary Jarvis–Judice–Ninke. Smoothing happens before colour calibration. The strength slider separately controls how much dithering is applied.

Try **Jarvis–Judice–Ninke** for broad gradients, **Sierra · Serpentine** for fine contours, or **Ostromoukhov · Spectra** for tone-dependent diffusion. The latter interpolates sampled weights from [Ostromoukhov’s variable-coefficient method](https://www.iro.umontreal.ca/~ostrom/publications/pdf/SIGGRAPH01_varcoeffED.pdf) and uses the target luminance to share one kernel across the colour channels. All three use the selected calibration before diffusion and support Manga Mono in black and white.

## Paperless DKE profile

Choose **Profile → Paperless DKE** for the 13.3-inch DKE Spectra 6 calibration. The built-in table uses [six camera-measured solids and 45 mixtures](https://docs.paperlesspaper.de/panels/dke-13-3-inch). The Calibrated Floyd–Steinberg option runs serpentine Floyd–Steinberg with the DKE palette and selectors. No external app or LUT is required.

The preset uses saturation 99, contrast 100, table brightness +1 and full diffusion without sharpening or edge damping. These settings were selected by comparing rendered ink proportions against the measured two-ink recipes. Physical appearance depends on panel and lighting.

## Skipper Calibrated colour table

**Skipper Calibrated** is a standalone table derived from a real Skipper panel camera calibration, independent of Prism 6, My Calibration, Imported LUT and Reflection Default v2. Select it under **Color calibration → Skipper Calibrated**, start at table brightness 0%, and try **Regional Diffusion** in both Quick and Pro Edit. It uses exact trilinear interpolation, bounded OKLab residual regularisation, soft colour compression, a monotonic neutral curve and a limited simulator-validated correction for pigment averages. The original six ink anchors and all selectors are unchanged. The LUT is not a vendor table or a new pigment model. Physical colour accuracy still depends on panel and light; the simulator is not a fresh physical measurement.

The bundled resource is an ordinary OpenReflection camera EI41 snapshot (64³, ORC1 flags 7). To regenerate it from your own original Skipper Pro export, with NumPy and SciPy installed:

```sh
out=$(mktemp -d)
javac -sourcepath android/app/src/main/java -d "$out" tests/SkipperBench.java
java -cp "$out" org.openreflection.handoff.SkipperBench standard "$out/standard.bin"
python3 scripts/generate-skipper.py OpenReflection-Skipper-Pro.bin "$out/standard.bin" Skipper.bin --work "$out/fit" --bench-classpath "$out"
```

The source camera export is not bundled. See `scripts/skipper-metrics.md` for the original generation's numerical checks and simulator results.

## Skipper Illustration

Choose **Profile → Skipper Illustration** for Anime Classic processing with Regional Diffusion at strength 100. It selects the built-in Skipper Calibrated colour table, or keeps **Imported LUT** if you already selected a compatible OpenReflection camera LUT. Framing and existing image adjustments are preserved.

Ten more **Profile** shortcuts use Skipper Calibrated (or keep a compatible selected Imported LUT):

- **Skipper Balanced**: the general-purpose Hybrid Diffusion with light, flat-only dot breakup.
- **Skipper Textured**: Hybrid Diffusion Plus for stronger dot breakup across broad, flat colours.
- **Skipper Fast**: the Three-Tap Diffusion renderer, useful for mist and fine detail.
- **Skipper Night Portrait**: an opt-in Balanced variant that recovers overly red, compressed skin tones in cool night scenes, without changing the calibrated LUT.
- **Violet Fidelity**: source-hue preserving gamut projection for extreme purple and magenta scenes.
- **Neon Balance**: blends 60% hue-preserving and 40% nearest perceptual pigment mixtures.
- **Neon Pop**: favors nearest perceptual colour (80%) and dispersed pigment fractions for a punchier look.
- **Pastel Fidelity**: preserves hue in light lavender, pink and cyan artwork with paper-first pigment mixtures.
- **Pastel Balance**: blends same-lightness hue preservation (75%) and nearest pigment mixture (25%).
- **Pastel Silk**: blends the Pastel Balance mixture and an 80/20 linear/arithmetic RGB mixture model; prioritized for softer gradients.

All ten start at 100% with Smart strength, edge damping and sharpening off. The calibrated hybrids automatically taper the green-only screen in dark teal based on the source colour; strong green ramps retain the existing screen. The hybrids also avoid paper-white ink inside deep shadows while leaving highlights, their edges, and grayscale interiors eligible. The hybrids can also reopen compressed shadow detail and replace unwanted blue clusters in muted shadows with a feathered, luminance-matched mix. When a large coherent cool shadow is detected, Guarded Shadow Recovery instead blends five non-white pigment fractions at calibrated luminance, preserves source hue and discourages isolated white dots without removing real glints. Warm scenes retain the original blue-free recovery, including the protected basket-shadow behavior. When coherent near-neutral charcoal shadows are present, the hybrids additionally feather a source-hue-aware calibrated pigment mixture with bounded luminance recovery. Small quantities of white may be used for brighter charcoal highlights only when the five non-white pigments cannot match the desired colour; deep shadows do not intentionally introduce white. The cool-scene guard retains priority. Night Portrait adds a separate, opt-in skin-tone recovery and is not automatically proposed by Auto. These changes were tested in a simulated panel, not measured on a physical frame. Other profiles and saved option IDs are unchanged.

The three opt-in violet recipes use the same Skipper Balanced base and modify only eligible purple/magenta pixels in scenes with substantial highly chromatic violet content. They fit feasible pigment fractions in a linear-light OKLab gamut model, then diffuse those fractions. Outside eligible scenes they are byte-identical to Balanced. They are not automatically proposed by Auto; no purple ink or emitted neon brightness is added. The experimental results were simulations of the calibrated palette, not physical panel measurements.

The three opt-in pastel recipes activate for high-key artwork with substantial cool or pink pastel chroma. They preserve local colour averages using lower-variance feasible ink mixtures, then diffuse pigment counts across 2×2 microtiles; strong edges and pure black/white glints retain ordinary fraction diffusion. Other scenes fall back to Skipper Balanced. These profiles are not automatically proposed by Auto. As with Neon, simulated colour differences do not establish physical panel accuracy.

## Imported colour table

In Settings, choose **Import .bin LUT** and select a Spectra 6 EI41 v1 binary table (1,048,626 bytes). The format contains a 32-byte header, six RGB inks, 64³ RGB targets and 64³ ink selectors. OpenReflection interpolates the targets trilinearly. Other binary formats and previous packed tables are unsupported.

The app validates the file before replacing the active table and saves it privately outside Android backups. Import again to replace it. You do not need an external file to use a built-in colour table.

To export a camera calibration, open **Settings → Camera calibration → Calibration profiles → Export active LUT (.bin)**, or select **Export LUT (.bin)** from the menu of a saved calibration profile (it does not need to be active). The Android file picker lets you choose a location/name. The file is a 1,048,626-byte EI41 v1 snapshot of the generated **My Calibration** LUT, including the six-pigment palette, 64³ colour targets and selectors. The two normally reserved header words carry an OpenReflection marker and sampling flags so reimport preserves the LUT mapping and neutral-guard policy rather than forcing interpolation. Ordinary third-party EI41 imports are unchanged. Other readers that require zero reserved words may not accept this extension.

Use **Settings → Colour tables → Import .bin LUT** to reopen the file, then select **Imported LUT** in the editor. Supported for six-, 51- and 96-colour calibrations. The file captures the fitted table, not the raw measurement set, the active profile, or editing controls. Match the table brightness and dithering settings when comparing; importing does not replace My Calibration measurements or change the derivative-table base. A new imported file replaces the previous Imported LUT.

Select **Colour calibration → Imported LUT** to use the table with your chosen dithering method. The table has its own brightness control, initially neutral. **Remove imported LUT** deletes the private copy. Prism Enhanced always uses Prism 6 Plus and Regional Diffusion.

## Calibrated Floyd–Steinberg

Choose **Dither → Calibrated Floyd–Steinberg** with any colour table, including Uncalibrated. This runs serpentine Floyd–Steinberg at 100% with edge damping and sharpening disabled. Switching methods restores your previous controls. The standalone method works without the Reflection Frame app. **Profile → Reflection Original** also selects the verified table and requires Reflection Frame support.

For other methods, use **Sharpening** in the Dither menu to bypass both sharpening sliders. **Edge damping** appears for methods that support it. Both switches retain the slider amounts when turned off.

## Use Reflection Frame calibrations

Already have [Reflection Frame](https://play.google.com/store/apps/details?id=com.feibi.frame) installed? Turn on **Settings → Reflection Frame support** and return to the editor. This switch is off by default. If it recognises the official app’s Spectra 6 Default v2 colour table, you’ll see **Reflection Default v2** and **Reflection Trilinear** in the editor. Reflection Trilinear blends the eight surrounding RGB targets using trilinear interpolation. It retains the original ink references and selector and has a separate brightness control.

| What you want | Where to tap |
| --- | --- |
| Apply the verified table and Calibrated Floyd–Steinberg preset while keeping framing | **Profile → Reflection Original** |
| Start over with the full Reflection Original preset | **Looks → sliders icon → Reflection Original** |
| Keep your crop and edits and change only the colour table | **Colours → Reflection Default v2** in Quick Edit, or **Color → Reflection Default v2** in Pro Edit |
| Smooth gradients while keeping your current dithering method | **Colours → Reflection Trilinear** |
| Start new photos with Reflection Original | Choose **Reflection Original** under **Settings → Editor & rendering → Default profile**. The startup colour toggles still apply to profiles that use the startup colour table. |
| Use the manufacturer’s own image processing | **Tools → Open Reflection Frame**, then choose the original photo there |

**The full preset resets your crop and edits.** It centres the whole image, resets rotation and zoom, clears filters and local edits, and restores neutral brightness, contrast and saturation. Tap **Undo** to return to your previous edit.

OpenReflection reads the verified table from the installed app and keeps it in memory. It uses its own resizing and dithering, so the result can differ from the manufacturer’s app. The shortcut opens that app without sharing your picture or edits.

OpenReflection builds each table once and applies one lookup per pixel. Turning Reflection Frame support on or off leaves these colours unchanged. **Uncalibrated** bypasses colour calibration.

**Can’t find Reflection Default v2?** Check that support is on and the installed app has the supported table. Switching support off hides both Reflection tables and the app shortcut, clears **Start with Reflection Default v2** and switches active Reflection table edits to **Uncalibrated**. Saved looks retain their settings for later use.

## Get more out of the editor

The frame has six inks — black, white, red, yellow, blue and green. It creates the appearance of other colours by placing tiny dots next to each other. This is called **dithering**. In Quick Edit, **Image finish** controls the dot pattern and **Colours** controls how the photo’s colours are mapped to the frame.

| If you want to… | Try this |
| --- | --- |
| Smooth out gradients | Start with **Image finish → Adaptive Screen**. |
| Keep outlines crisp | Try **Regional Diffusion**. Below Shadow cutoff (64/255 by default), edge damping and sharpening are disabled. |
| Bring out pinks and purples | Pair **Cel Animation** with **Illustration Vivid**. |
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
- In Professional mode, accept the first sheet, send sheet 2 and repeat in the same lighting. The active calibration is not changed until both sheets are accepted and their neutral endpoints and ink colours agree. In **Manual calibration mode**, unfinished Professional sessions are discarded when you leave Settings. Use the wizard to pause and resume later. Existing six- and 51-colour profiles are still supported.
- The new sheet is packed directly into pigment codes and uses spatially distributed neutral references, linear-light region sampling and a bounded local illumination correction. Camera readings are estimates, not certified colourimeter measurements. The Classic Studio can use the Standard sheet; the two-sheet flow is in the main Settings.
- **Manage** lets you search and organise projects. Uninstalling the app or clearing its storage removes local projects. Export any looks you want to keep before reinstalling.

### Experimental dithering

The Dither picker contains an Experimental collection: Riemersma, Heckbert, Burkes, Sierra-2, Arithmetic ADD, Arithmetic XOR, Interleaved Gradient Noise, Dot Diffusion, Direct Search and TPDF. These opt-in six-pigment adaptations use the selected colour table and do not change opening profiles or the automatic candidate list. Direct Search is a bounded toggle-only adaptation of iterative halftone search; TPDF is a color experiment inspired by audio dithering. Results vary with calibration and are not tuned or verified on physical panels.

### Performance

- **Settings → Editor & rendering → Performance** controls draft size and background work. Power saving limits workers, cache size and speculative suggestions. Balanced adapts to rendering latency. Performance favours larger settled previews. Battery saver, low RAM and thermal pressure can limit all three modes. Final output remains 1200 × 1600.
- **Tools → Auto preferences → Search depth** selects Fast (up to 40 initial drafts, 12 shortlisted, 6 detailed and 3 native), Balanced (up to 72, 18, 10 and 6, reduced under load), or Thorough (original search, default). Smaller searches may choose different edits. Scoring retains native artifact checks.
- Full screen and the inspection lens reuse the editor texture when available. Pinned images, transfer snapshots and portable files still use independent bytes.

### Preview and Auto controls

- Use **Tools → Auto preferences** to choose a scoring preference and lock the selected colour table, dithering/profile, brightness, saturation or framing. Framing is locked by default. Unlocking it allows centred Fit and Fill drafts.
- **Compare colours** lets you choose either table independently and inspect the same crop, adjustments and dithering. Only the chosen table is applied to the editor.
- With Advanced adjustments enabled and Regional Diffusion selected on a colour image, **Tools → Shadow inspection** shows the actual regional fallback in a 600-pixel preview. Blue denotes shadow fallback, yellow denotes pixels just above the threshold, and green denotes normal Regional Diffusion processing. Optional red marks mapped black/white endpoints; these are indicators, not a physical clipping measurement. The inspection is temporary and never changes the transfer raster.
- Recent completed rasters are kept within a bounded per-render-lane cache and evicted on memory pressure. Returning to a previous crop can reuse its six-pigment raster.

### Software updates

Open **Settings → Software updates** to check for stable GitHub releases, read release notes and download the ARM64 APK. Automatic checks are enabled by default and occur at most once per day when the app is opened or resumed. They can be switched off; manual checks remain available. No account or access token is needed. Download and installation require user action. The updater verifies the release version code, package name, current signing certificate, download length and any SHA-256 digest supplied by GitHub. Android validates the APK during its normal installation confirmation. The update installs over the existing app and keeps its data. A differently signed build is refused; do not uninstall the app to bypass this check.

</details>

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

The Reflection Original preset uses Lanczos3 resizing, the verified 64³ RGB transform, six ink references and the ink selection table. OpenReflection uses serpentine Floyd–Steinberg at full strength with edge damping, sharpening and clarity boosts disabled. These are compatibility choices. The manufacturer’s exact processing settings are unverified.

[Transfer design](docs/transfer.md) · [Interoperability](INTEROPERABILITY.md) · [Provenance](PROVENANCE.md) · [Contributing](CONTRIBUTING.md)

</details>

## Licence

OpenReflection is an independent project unaffiliated with the frame manufacturer. It is licensed under [GPL-3.0-only](LICENSE). See the [third-party licences](THIRD_PARTY.txt), [Gradle Wrapper notice](docs/Gradle-NOTICE.txt) and [project notices](NOTICE.md).
