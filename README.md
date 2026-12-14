# OpenReflection Flutter • Android alpha 15

Install over Flutter Alpha 1 through 14 or beside Studio 0.66. The app ID is org.openreflection.hybrid and its settings, saved photos and camera measurements are independent. Android 12 or later, ARM64 for the supplied APK. No iOS target.

## Alpha 15 · Perceptual and ranked Auto

Choose Dither → Perceptual for an optional refinement of Adaptive regional. The selected calibration runs once. A local search tests pigment substitutions against four overlapping 4 × 4 windows. The objective combines OKLab mixture distance, a point contrast penalty and a threshold for changing a dot. The search skips high-contrast boundaries and extreme luminance. Neutral regions and Manga use black and white. The nominal RGB model approximates spatial averaging. A physical frame can look different. The default renderer and existing saved dither indices remain unchanged.

Auto analyses the visible crop, then renders a shortlist of configurations at 300 × 400 using the native preview engine. It compares the suggested profile with an alternative for colour images and considers the profile default, Perceptual, Adaptive regional, Adaptive ordered and Gradient when suggested. It honours an explicit calibration Off. Cost varies with image and device.

Scores combine 55% pooled OKLab colour fidelity, 32% local luminance structural similarity and 13% residual grain suppression. The reference is the unedited crop without the border. Scores are relative estimates using nominal ink colours. Paper simulation only changes the display of the proof. Draft resolution, panel differences and viewing distance can affect which result you prefer.

Auto applies the highest score. Tap Compare in the confirmation to see the three highest ranked configurations with 600 × 800 previews and their estimated scores. Tap an alternative to apply it. Undo restores the state before Auto. The editor generates the selected result at 1200 × 1600 for sending. Use Pin A and A/B for closer inspection.

## Alpha 14 · Adaptive ordered

Choose Dither → Adaptive ordered next to Adaptive regional. Both share local contrast, neutral and warm-colour detection. Adaptive ordered uses fixed Bayer thresholds, so quantisation errors do not travel to neighbouring pixels. Gradients and warm midtones use a 16 × 16 threshold tile. More strongly textured areas use 8 × 8. The renderer calculates pigment proportions from each calibrated, gamut-mapped RGB target. These proportions use a nominal six-ink model. The real panel can differ.

Strength controls how much pigment mixing is allowed. Start at 100 for smooth tonal transitions. Edges controls local sharpening and the reduction of screening on extreme light or dark strokes. The existing Adaptive regional option keeps its diffusion algorithm. Both options support monochrome Manga. Saved dither indices and the default remain unchanged. Use Pin A and A/B to compare at full resolution.

## Alpha 13 editing controls

**Adaptive regional** is an optional entry in Dither. It uses local contrast, luminance, chroma and neighbouring pixels to vary sharpening and error diffusion. The renderer reduces colour errors on warm midtones, protects near-neutrals and high-contrast strokes, and limits diffusion across boundaries. Manga stays monochrome. Selecting this dither switches off PC-98. Turning PC-98 on again overrides regular dithering. Previous dither identifiers and the default renderer are unchanged.

**Mixer** is on the horizontal editing toolbar. Swipe to reveal it. Tap a swatch or tap the picture to sample the colour before the mixer, profile, calibration and dithering. Adjust hue, saturation and luminance. Purple and magenta have separate controls. Skin is a feathered mask of warm midtones that may also affect other objects. The reset arrow clears one range. Apply commits the mixer in one undo step. The sliders are stored with Looks. Existing looks without mixer values start with neutral mixer settings.

The Mixer proof renders at 600 × 800. Gamut marks estimated out-of-range areas with pink stripes based on the nominal RGB hull before the selected calibration. It does not measure physical panel gamut. The warning only affects this temporary preview. The full editor recomputes the final output after Apply.

**Full-resolution comparison** starts with Pin A. Change any settings for B, then tap A/B on the photo. Drag the divider and pinch or pan either side to inspect both 1200 × 1600 proofs together. Swap and edit A pins the current B and returns the original A to the editor. Use A or Use B keeps one configuration and exits comparison. Back returns without committing a choice. Zoom in comparison does not change framing. Both snapshots include their own paper simulation setting. Keep it the same on both for colour comparisons.

The tests use generated images and a mocked Flutter platform channel. Physical print appearance, Bluetooth transfer and on-device performance still need confirmation.

## Looks in Alpha 12

Tap Looks between Profile and Color to preview saved looks on your current photo. Tap a tile to apply, or hold it to zoom and inspect before applying. Undo restores the previous settings. Use Save current look in the same sheet to add a named look. Search appears when there are ten or more looks.

Studio and Looks share the same saved settings. Delete a look in Studio. Both entry points preserve the current photo’s framing, border and paper simulation, including when loading older looks with a stored border. Selecting a look restores its colour calibration and adjustments.

## Auto in Alpha 11

Frame the photo and let the preview finish. Tap Auto at the top to apply a recommendation. Tap Compare in the confirmation to see three previews. The first is already applied. Choose a different look or dismiss the sheet to keep the first one. Undo restores the entire pre-Auto edit in one step. Auto never initiates a transfer.

SmartImage samples the visible source on the phone before filters, excluding the border and blank margins. Deterministic sampling measures luminance percentiles, colour spread, hue groups, estimated gamut pressure, edges and gradients. Warm colours are a heuristic for portraits. No face recognition or network service is used. The recommendations are starting points and can be edited manually.

Auto preserves rotation, mirror, zoom, position, Fit or Fill, border, paper simulation and an explicit colour Off choice. It starts the other controls from defaults, so previous creative filters, PC-98 and textures are cleared. Profile, calibration, diffusion, edge protection, strength, contrast, saturation, brightness, sharpening, clarity and selected colour bands are chosen from the analysis. Advanced text protection is only enabled when advanced controls are available. All previews use the existing renderer. Colour accuracy and visual preference still require physical testing.

## Live previews

Pan and zoom use a source texture. Brightness, contrast and saturation use a Flutter colour matrix during interaction. This is an approximation. Dithering, sharpening, ink calibration and profile-specific processing settle in the native preview. Slider changes request 300 × 400 drafts. Released gestures and option changes request 600 × 800 drafts. Only a finished 1200 × 1600 image can enable Done and send.

The draft and full-size workers use separate resize and preparation caches. The latest edit supersedes earlier requests. Expensive loops check cancellation at intervals. Full rendering starts after 55 ms of quiet. Android surfaces supply external textures. PNG is retained for snapshots, pinned comparisons, export and fallback.

Long press Auto or OpenReflection in the title bar for recent request timings including dispatch and queueing. These exclude physical screen refresh. On-device timing, external texture behaviour and transfer still require hardware validation.

## Try it

Choose photo, drag or pinch the preview, then select a profile. Scroll the bottom row for more tools. Tap the option above it to browse. Changing profiles resets the dither choice. Off disables the panel lookup. Default restores baseline settings while retaining framing and an explicit Off choice. All colour tables are generated locally.

Done returns to the photo preview. Continue to send opens Flutter review. Send to frame starts the transfer. The overflow menu exports a PNG or saves the raster to Favourites. Pin A holds a reference for a draggable comparison.

Open Studio offers books, layouts, history, favourites, camera calibration and settings. With a photo loaded, save a named look or build a six-tile comparison. Long press a gallery image to remove it. The book reader prepares the next page after an accepted transfer and Done. Every page requires a fresh send and NFC tap.

To calibrate, send the chart and allow the panel to refresh. Take a picture showing all four rings. Check the swatches and apply. Use four ring positions or the six solid inks for manual recovery. Dawn 6 stays fixed as a reference. Off disables colour tables. The optional paper proof still simulates the measured inks.

Classic Studio remains for older presets, captions, smart framing, custom backgrounds and other specialist controls. Android share intents and launcher shortcuts still open Classic Studio. It uses a separate editing session. The Flutter draft is kept in memory. Creating a new layout replaces the current edit. Restarting the process discards unsaved edits.

## Components

- lib/main.dart manages editor state, undo, previews and side-by-side comparisons.
- lib/studio.dart contains the Flutter workspace, book controls, layout editor, calibration, library and transfer screens.
- FlutterHome.java bridges platform pickers and rendering to Dart. It caches the current photo raster separately from the latest book, chart, saved image or test sheet.
- TransferHost.java runs the Android NFC and BLE workflow. Flutter polls progress while a transfer is active and can stop it. Photo encoding consumes the reviewed raster without a second calibration pass.
- Main.java retains the classic Android workflows and shares rendering functions with Flutter.

## Build and test

Use Flutter 3.24.5, Java 17 and Android SDK 34. Configure android/local.properties with flutter.sdk and sdk.dir for your machine if needed.

    flutter pub get
    flutter test
    flutter build apk --release --target-platform android-arm64

Gradle uses the local debug key for development. Configure your own release signing before distribution. No private keys are included. The supplied APK was built with the offline Flutter AOT compiler, Android packaging tools and the existing Alpha 1 engine, dependency and resource artifacts, independently of Gradle. The Gradle path was not tested here.

The Flutter widget test uses a mocked Android channel. The tests directory contains the native 0.66 JVM regression suite. Device testing is still needed for document access, app switching, NFC, BLE and panel output. First compare a known photo using Default, then try Manga and a manual colour dither. Confirm that no transfer begins during editing and verify the physical display after the native transfer completes.

## Orchid in Alpha 5

Choose Orchid, Profile default dithering and strength 100. Selecting Orchid sets that strength so a previous full-palette profile cannot leave it at 85. The tone mask preserves neutral, cyan and near-black colours, shifts blue-violet midtones toward lavender, and reserves more coverage for colour in bright pinks. After the single selected table lookup, the ordered screen reallocates some blue to red in luminous magenta. Pure magenta keeps a 50/50 checkerboard. A manual dither uses the new source tone adjustments with its own ink selection.

For reproducible previews without external calibration data use Off. The frame's physical appearance depends on the panel and ambient light.

## Fill positioning

Release a drag or pinch in Fill to settle at the nearest position that covers the inside of the border. Zoom below 1× returns to 1×. Fit remains free. Source dimensions come from the decoded image even when external textures are unavailable.

## Collage

Open Studio and select Create a layout. The sample board previews the template before you choose 2–12 photos. Swipe the template strip to see Grid, Columns, Cover, Offset, Mosaic, Cascade, Triptych, Film, Pinned, Hanging and Scatter. The last three support Shuffle. Select Cork under Paper for a pinboard backing.

Drag inside a photo to adjust its visible area. Pinch or use the Photo slider for more room to pan. Tap a photo for controls to move it in the order, replace it, remove it or reset its crop. The top photo button adds pictures or replaces the entire set. The current board stays in memory while the Flutter session remains open. Return to Create a layout to make changes. Opening a collage in the editor replaces the current edit.

The board and thumbnail rail preview every collage adjustment in colour. Open in editor creates the 1200 × 1600 image for the Spectra 6 rendering pipeline. The crop reader uses the originals for output. Preview selection outlines are omitted from the finished collage. The older Android Classic Studio keeps its basic collage tool for shared photos.

## Option previews

In Edit photo choose Profile, Color, Dither, Filter or Texture, then tap the current value. The sheet uses your active photo, crop and settings to render 120 × 160 thumbnails. Hold an option for a zoomable 600 × 800 preview, then choose Apply or Back. Tap a thumbnail for immediate selection. Dismiss the sheet to cancel. Search appears for longer lists.

The option worker uses a separate cache and returns small PNGs without publishing to editor surfaces or the transfer buffer. Preview sizes approximate fine patterns. The settled 1200 × 1600 proof remains authoritative for transfer. Widget tests use a mocked Android channel.

## Alpha 10 · OpenInk

Open Edit photo → Color. Spectra 6 is now an independent balanced preset. Saved slots 2 and 3 in the colour picker after Off now select Chroma 6 and Silk 6. Previous vendor-based looks will render differently. Chroma increases colour intensity and Silk lifts midtones. Dawn 6 is a fixed baseline. Soft Anime and Vivid start with Silk. All variants below use the three independent targets.

| Variant | Spectra 6 | Chroma 6 | Silk 6 | Intended use |
| --- | ---: | ---: | ---: | --- |
| Chrome 6 | 50% | 30% | 20% | Punchy colour and contrast |
| Velvet 6 | 68% | 20% | 12% | Darker, richer midtones |
| Shadow 6 | 65% | 10% | 25% | Open shadows in dark photographs |
| Porcelain 6 | 35% | 15% | 50% | Soft, bright portraits |
| Sakura 6 | 25% | 15% | 60% | Pink and pastel illustration |
| Amethyst 6 | 30% | 20% | 50% | Violet, lavender and magenta |
| Lagoon 6 | 25% | 55% | 20% | Water, sky and foliage |
| Ember 6 | 45% | 40% | 15% | Golden light and warm reds |

OpenInk.java normalises chart samples to panel black and white. A full chart contains six solids and 15 ink pairs at 25%, 50% and 75% coverage. The solver compares the observations with a linear RGB reference model and limits the impact of outliers. A 17³ correction grid uses inverse-distance weights. Trilinear interpolation, neutral protection and tone curves generate 64³ lookup tables. Multiple looks are blended at matching input coordinates before use. Only one table is applied to the photo. The built-in reference uses simulated inks. Six-swatch recovery has no measured mixture data.

Use diffuse, even lighting without glare for the chart. Phone exposure and colour processing affect the result. This is a relative calibration without a certified reference target. No physical output measurements were available during development.

Alpha 11 recompiles the Flutter AOT interface and the native Android code. Java tests use synthetic measurements. Android installation, transfer and physical colour accuracy still require device testing.
