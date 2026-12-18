# OpenReflection

[![Android build](https://github.com/Cinnamoni/OpenReflection/actions/workflows/release.yml/badge.svg)](https://github.com/Cinnamoni/OpenReflection/actions/workflows/release.yml) · [Download](https://github.com/Cinnamoni/OpenReflection/releases/latest) · [Changes](CHANGELOG.md) · [Contribute](CONTRIBUTING.md)

**2.00 development build** · Android · Spectra 6 · GPL-3.0-only


OpenReflection is an independent Android app for putting photos, illustrations and book pages on the **13.3-inch Reflection Frame**. Choose an image on your phone, preview how it will look on the colour E Ink display, then tap the frame to send it.

The frame’s Spectra 6 display uses six pigments — black, white, red, yellow, blue and green. To show a colour like purple, OpenReflection places tiny red and blue dots next to each other. From a normal viewing distance, your eyes blend them together. This technique is called **dithering**. The app lets you compare different patterns before you update the frame.

**New here?** Start with **Auto**. It tries several ways to render your image and applies its highest-rated result. You can send that version or compare it with two alternatives.

## Compatibility

| Component | Supported target | Other configurations |
| --- | --- | --- |
| Frame | 13.3-inch Reflection Frame, 1200 × 1600 | Other panels unverified |
| Phone | Android 12 or later, ARM64 | No iOS build |
| Transfer | NFC and Bluetooth LE | One fresh tap per photo |

## What you need

- A 13.3-inch Reflection Frame with a 1200 × 1600 Spectra 6 display. Compatibility with other models is unconfirmed.
- An Android phone running Android 12 or later with NFC and Bluetooth Low Energy. The build instructions below target ARM64 phones.
- OpenReflection installed on your phone. [Download the latest APK and checksums](https://github.com/Cinnamoni/OpenReflection/releases/latest). If you don’t have an APK, [build the app from source](#build-the-app-from-source).

Image processing happens on your phone. You can edit and send pictures without an internet connection or the official Frame app. There is currently no iOS version.

## Projects and editing

Skip the five-step tour at any time or replay it from **Settings → Getting started**. Tap **Choose photo** or **Create collage** on the home screen. The dashboard lists local projects. **Continue editing** opens the latest one. Use the menu on its thumbnail to duplicate or delete it. Each project stores a lossless copy of the imported working image (up to 3200 pixels on the long side), settings, the pinned comparison and up to 30 undo steps. Collages reopen as a single composite image. Gallery originals stay unchanged. Clearing app storage or uninstalling removes projects.

- **Ideas** previews Natural, Vibrant and Smooth in Quick Edit. A star highlights the highest scoring preview for your image. Tap one to apply it. **Auto** still ranks alternatives separately.
- **Selective** applies a soft brush, linear gradient or radial mask in frame coordinates. Changing tools replaces the current mask. History retains earlier versions.
- **Simulation** changes the preview lighting and distance without changing the image sent to the frame.
- **History** lets you compare, restore or branch into a separate project. Hold the eye button for the source image with the current framing.
- **Norsk** switches the main controls to Norwegian. Some technical labels and specialist screens remain in English.

## Compare and organise

- Under **Manage**, search projects, set album names, favourite projects and sort by name, date or storage size. Long-press to select several for deletion.
- In **Lab**, select A, B, C or D and choose its profile, calibration and dithering method independently. Pinch or pan any panel to inspect all four. Double-tap for pixel scale. **Test sheet** combines the same 600 × 800 region from each panel in reading order. Pan to choose the centre. Use the review menu to export a PNG, or send the sheet to the frame.
- In **Studio**, export a saved look or import an `.orlook` file. The file includes a name and rendering parameters, excluding the image, crop, brush mask and camera measurements. Use matching app versions because option indices can change.
- Save a named calibration profile after applying a chart photo. The new chart adds 30 narrow eighth-step samples to refine the existing 51-colour model. Samples inconsistent with their neighbours are ignored. Repeated white patches estimate vertical lighting drift. The consistency score estimates capture quality, not physical colour accuracy.

## Rendering controls

Switch to **Pro Edit**. Try **Color → OLED lift** on luminous artwork and **Dither → Smart strength** with Adaptive regional or Adaptive ordered. Both default to off. Auto can test these options alongside conventional dithers and rank the three highest-scoring previews. Scores use local colour, grain, contrast, edge and gradient estimates.

The **Report** tool shows a source-crop warning map, nominal pigment counts, neighbouring dot changes, estimated colour error and stage timings. The map does not change the transmitted image. Disk caching is limited to thumbnail rasters. Each full transfer still requires a full render in the current session.

The Java checks run seven synthetic scenes on every build. Their minimum scores guard against regressions in the test renderer. They do not predict a particular panel's colour accuracy.

## Send your first photo

1. Turn on NFC and Bluetooth. Open OpenReflection and tap **Choose photo**.
2. Open **Frame**. Choose **Fit** to keep the entire picture visible or **Fill** to cover the frame. Pinch to zoom and drag to reposition the picture.
3. Tap **Auto** and wait for the preview. Tap **Compare** in the message that appears if you want to see the other suggestions.
4. Tap **Done**, then **Continue to send**. Review the image and tap **Send to frame**. Allow **Nearby devices** access if Android asks.
5. When prompted, hold the back of your phone against the frame’s NFC corner. Once the app confirms the tap, move the phone away and keep it nearby while Bluetooth transfers the picture.
6. Wait for the transfer to finish and the frame to refresh.

**Each new picture needs a fresh NFC tap.** NFC identifies the frame. Bluetooth carries the image. Editing a picture or opening the review screen leaves the current picture on the frame untouched.

## Use the Reflection Frame defaults

For the manufacturer’s own processing, use **Tools → Open Reflection Frame**, then select the original there. This shortcut opens the other app without sending it your image or edits.

OpenReflection also supports a local compatibility preset. Install [Reflection Frame](https://play.google.com/store/apps/details?id=com.feibi.frame) and restart OpenReflection. Only a matching six-colour Default v2 table enables these options.

- **Looks → sliders → Official** resets the whole editor in one undoable step, including crop, rotation, masks, mixer and effects. It uses centred Fit, 1× zoom, Lanczos3, neutral brightness, 100% contrast and saturation, no sharpening or clarity boost, and full-strength serpentine Floyd–Steinberg with no edge damping.
- **Colours → Official** changes just the calibration. Other settings remain active.
- **Settings → Start with Official** uses the preset for new photos. Disable **Start with calibration Off** first. Existing projects keep their saved edits.

The verified asset supplies the 64³ RGB transform, ink selector and six diffusion references. It stays in memory. OpenReflection implements the other processing steps independently. The settings above are compatibility choices and have not been verified as the manufacturer's internal defaults. Different cropping, decoding, resizing or diffusion may change the pixels. If the file is absent or differs from the known fingerprint, the preset is hidden. Local projects with a missing calibration reopen with calibration Off.

## Fine-tune the result

Quick Edit groups controls under **Frame**, **Looks**, **Colours**, **Image finish** and **Adjust**. Detailed and Clean correspond to Adaptive regional and Adaptive ordered in Pro Edit. The Smooth suggestion uses Adaptive ordered. Older projects and looks using the retired Perceptual finish open with Profile default. Search accepts either name. Favourites stay first. Tap the sliders icon beside the current control to see the section’s options. Unavailable controls explain which settings they need.

Use **Tools** (the three dots) to switch between **Quick Edit** and **Pro Edit**. The choice persists and switching keeps all edits. Pro adds the mixer, selective editing, filters, textures and advanced sliders. Both modes include **Tools → History**. Select a step to compare, restore or create a separate version. Pro adds Lab and Simulation. Report requires Advanced adjustments in Studio.

Tap **Send** in the editor to start waiting for the NFC tap. Enable **Settings → Confirm editor sends** to review first. You can also use **Done → Continue to send** at any time.

Tap an option to apply it or hold its thumbnail to inspect a larger preview. The star marks a suggestion. Use the heart to pin a favourite.

Double-tap a slider to restore its default. Choose **Reset section** in a section menu to reset its controls together. Undo restores the previous settings. Hold the eye button to compare the original while editing.

| If you want to… | Try this |
| --- | --- |
| Keep a portrait natural | Start with **Profile → People**. Use **Mixer → Skin** for small changes to warm tones. |
| Bring out purples and pinks | Try **Profile → Orchid** and **Color → Amethyst 6**. |
| Keep line art sharp | Start with **Anime** for colour illustrations or **Manga** for monochrome artwork. |
| Find a favourite | Tap a profile, calibration or dithering name below the preview. Tap the heart on a thumbnail to pin it to the top. **Recent** shows the last eight choices in that category. |
| See more of the image | Tap the down arrow next to **E Ink preview** to collapse the dock. Tap the up arrow to bring it back. |
| Compare dot patterns | In **Dither**, try **Adaptive regional** for smooth transitions or **Adaptive ordered** for a regular pattern. |
| Inspect individual dots | Hold and drag on the preview. Use the magnifier menu for 2×, 4× or 8×. Turn on **E Ink preview** to see simulated pigments. |
| Compare two edits up close | Tap **Pin A**, change the settings, then tap **A/B**. Drag the divider, pinch to zoom, double-tap for 1:1 pixels and choose **Use A** or **Use B**. |
| Reuse your settings | Open **Looks → sliders → Saved looks → Save current look**. On another photo, open **Looks** and tap the saved thumbnail. Your new crop stays in place. |

**How accurate is the preview?** The optional **E Ink preview** simulates the appearance of the pigments on paper. It affects only the phone preview. Room lighting and individual panels can change how the physical picture looks. Auto’s scores estimate colour accuracy, detail and grain from smaller drafts. The final image is rendered at 1200 × 1600.

## More things to try in Studio

Tap the **Settings** gear on the home screen or **Open Studio** after editing. If you’re editing, tap **Done** first.

- **Create a layout** combines 2–12 photos into a collage. Reposition each photo within its own space.
- **Open book** lets you send a page from an EPUB, CBZ or PDF. Each page needs its own send and tap.
- **Camera calibration** lets you adjust colour rendering for your panel. Send the test chart, wait for the display to refresh, then photograph it in even light with all four corner rings visible. Check the detected colours before applying them.
- **Favourites** and **Sent photos** let you revisit earlier images. Turn off **Keep sent photos** if you don’t want a local history.

## If a transfer stalls

- **The tap isn’t detected.** Wait for the NFC prompt, then slowly move the back of your phone over the frame’s NFC corner. If prompted, lift the phone before tapping again.
- **The tap works but the transfer doesn’t start.** Check that Bluetooth is on and OpenReflection has the Android **Nearby devices** permission. Keep the phone close and start a new send.
- **The previous picture is still visible.** Let the transfer finish and give the display time to refresh before sending another image.

## Changes on main since version 1.00

In **Color**, choose **OpenInk 3** for OKLab colour correction. It uses the existing six reference inks and any saved camera calibration, including the 45 mixture patches when available. To compare it with the original Spectra 6 setting, tap the split icon beside the colour name. Drag the divider, pinch to zoom, double-tap for 1:1 pixels and choose A or B. Other edits stay the same. The default colour setting is unchanged.

During edits, draft size adapts to recent render times. Repeated settings can reuse cached image data. The final transfer always requires the 1200 × 1600 render. Long-press Auto to inspect draft and final timings on your phone.

See [release signing and upgrades](docs/signing.md) for the one-time setup and release workflow.

## Build the app from source

The project uses Flutter 3.24.5, JDK 17 and Android SDK 34. With the Flutter and Android tools configured, run these commands from the repository root.

```sh
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm64
```

The expected APK path is `build/app/outputs/flutter-apk/app-release.apk`. If Gradle can’t locate your SDKs, set `flutter.sdk` and `sdk.dir` in `android/local.properties`.

**Signing and upgrades.** Local builds use your debug key unless you set OR_STORE to a keystore path and OR_PASSWORD to its password with alias openreflection. The public 1.00 build uses a one-time signing key. Android may reject installation over another build. Back up local photos, presets and calibration data before uninstalling. Uninstalling deletes app data.

**Testing status.** Version 1.00 changes the packet encoder and calibration model. The Java tests use synthetic images and replies. Physical transfers and colour accuracy on the revised build are unverified. Use a frame you own or have permission to update.

### How transfers work

Both editors use the same Android NFC and Bluetooth implementation. Each tap selects a frame for one image. The app checks that the frame permits open access before sending any image data. See the [transfer design and verification notes](docs/transfer.md) for the protocol background and testing checklist.

### Where the code lives

| Directory | Contents |
| --- | --- |
| [lib](lib/) | Flutter editor, previews, collage layouts and Studio screens |
| [Android implementation](android/app/src/main/java/org/openreflection/handoff/) | Java image processing, calibration, NFC and Bluetooth transfers |
| [test](test/) | Flutter tests with a simulated Android connection |
| [tests](tests/) | Java checks for image rendering, colour handling and transfer data |

For details on the rendering algorithms and earlier versions, see the [original Alpha 15 technical notes](https://github.com/Cinnamoni/OpenReflection/blob/24918c6d9700a169bacbae77912d2dc0b01a00a0/README.md).

## Licence and affiliation

OpenReflection is an independent project unaffiliated with the frame manufacturer. OpenReflection is licensed under the [GNU General Public License, version 3 only](LICENSE) (GPL-3.0-only). Third-party components retain their own licences. See the [third-party licences and notices](THIRD_PARTY.txt) and [Gradle Wrapper notice](docs/Gradle-NOTICE.txt).

## Project records

See [provenance](PROVENANCE.md), [interoperability](INTEROPERABILITY.md), [licence notices](NOTICE.md) and [contributor guidance](CONTRIBUTING.md).
