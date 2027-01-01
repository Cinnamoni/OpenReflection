# OpenReflection

OpenReflection is a free, open-source app for preparing photos, artwork and book pages for a Reflection Frame. Crop and preview on Android, then tap the frame to send. On Windows, edit your artwork and send it with the help of a paired Android phone. On Android, local photos can be edited and sent offline; you don’t need the manufacturer’s app.

[**Download for Android**](https://github.com/Cinnamoni/OpenReflection/releases/latest) · [Send your first photo](#send-your-first-photo) · [Troubleshooting](#troubleshooting) · [Release notes](https://github.com/Cinnamoni/OpenReflection/releases)

**Windows x64 (3.63 or later):** on Windows 10/11 x64, open the [latest release](https://github.com/Cinnamoni/OpenReflection/releases/latest). If the repository is private, sign in to a GitHub account that has access. Choose **Windows-x64-Setup.exe** (3.67 or later), or the **Windows-x64 ZIP** for portable use. Extract the whole ZIP and launch **OpenReflection.exe**; close any running copy first. Java is bundled and Windows downloads are unsigned; use **SHA256SUMS** in Assets to verify download integrity. Choose photo → Done → Save to file, then review and save a 1200 × 1600 PNG. From 3.77, use the View and Image menus or right-click the canvas for preview tools. On 3.91 or later, Windows has one **Editor** with **Profile** and **Adjust** together; use the Tools rail for Frame, Looks, Colour and Dither. On 3.77–3.90, **Tools → Options** opens the active Pro Edit section’s options. By default, separate ZIP folders share the same local workspace. If you enable Portable mode in Settings, keep the old app folder until the new copy shows your projects and Favourites.

Installed Windows builds can check releases in **Settings → Software updates**. Turn off **Automatic updates** for manual control; portable ZIP copies update manually. When an update is ready to install on exit (3.73 or later), close all OpenReflection windows and wait for Setup to finish before reopening. For private releases, older installed copies may need one manual update using the official Setup. From 3.76, **Set up private release access** lets you use a fine-grained GitHub token limited to this repository with read-only Contents permission. Windows Credential Manager stores it.

With matching Android and Windows builds (3.71 or later), choose **File → Send to Skipper via phone NFC** on the PC (or **Send to Skipper** next to the finished preview from 3.73), then **Pair and wait for tap**. On Android Home, open **Windows NFC remote**, scan the private QR code on the same trusted Wi-Fi network, choose **Start NFC** and tap Skipper. The PC sends the photo over Bluetooth. Wait for **Photo accepted**, then check the physical frame. On 3.72 or later, **Send again** repeats the same photo with a new phone tap. See [Windows usage and hardware testing](docs/windows.md).

**Use the phone’s Bluetooth (3.96 or later)** — With both apps updated, open **Transfer options → Use phone Bluetooth** in the Windows send dialog before waiting for the tap. Tap Skipper once and grant Bluetooth access on Android if prompted. Windows sends the finished photo over paired Wi-Fi. Keep the remote open, the phone near Skipper and both devices connected until the frame accepts the photo. Android uses its own Bluetooth settings and keeps no extra Library copy. Windows Bluetooth remains the default each time you open the dialog. If the connection drops, check the display before retrying.

**With both apps on 3.82 or later:** After pairing, **Wait for tap** on Windows automatically opens the NFC remote when the Android app is open. For screen-off alerts, enable **Listen while locked** in the Android remote and allow notifications. Tap the alert, unlock and tap Skipper. Deep sleep may delay alerts; open the app and restart the Windows request if needed. When Windows handles Bluetooth, you can close the remote after the tap is confirmed. Windows saves accepted photos in **Exported** when **Keep exported photos** is enabled; Library sync exchanges these records with **Sent** on Android. On matching 3.73–3.81 builds, keep the Android remote open until it confirms the finished copy instead.

[![Android build](https://github.com/Cinnamoni/OpenReflection/actions/workflows/release.yml/badge.svg)](https://github.com/Cinnamoni/OpenReflection/actions/workflows/release.yml)

## Install on Android

- **Phone:** ARM64 Android 12 or later, with NFC and Bluetooth Low Energy. There is no iPhone version.
- **Frame:** 13.3-inch Reflection Frame Skipper. The 10-inch Ringlet option is experimental; transfers have not been verified on a physical Ringlet.

1. On your phone, open the [latest release](https://github.com/Cinnamoni/OpenReflection/releases/latest) and download the **ARM64 APK** under **Assets**. If the repository is private, sign in to a GitHub account that has access. You don’t need the source ZIP.
2. Open the APK and follow Android’s prompts. Turn on **NFC** and **Bluetooth**.
3. Open OpenReflection and pick your frame model. You can change it later in Settings. On 2.77 or later, tap the globe on Home to choose your language. Language packs work offline. From 3.86, English (UK) is the default English variant and English (US) is also available.

Already installed? Open **Settings → Software updates**, then tap **Check for updates**. If there’s a new release, tap **Download update**, then **Install update** and confirm in Android. For private releases, use **Read-only GitHub access** in **Software updates** on 2.75 or later, or sign in to the repository in GitHub and install the matching signed ARM64 APK over your existing app. A normal update keeps your projects and calibrations. If Android refuses the update, don’t uninstall to get around it; see the [signing and upgrade notes](docs/signing.md).

## Send your first photo

1. Tap **Choose photo**. In **Frame**, pick **Fit** to keep the whole picture or **Fill** to cover the screen. On 3.30 or later, tap **Smart framing** (the focus icon) to suggest a Fill crop. Check the edges, then pinch or drag to adjust.
2. Tap **Auto** for a suggested look, or leave the current look as it is. Wait for the results, then keep the best look, choose another suggestion, or tap **Compare any two** (on older releases, tap **Compare** first). **E Ink preview** is optional: it shows an estimate and doesn’t change what gets sent.
3. Tap **Done** (or the checkmark), then tap **Send to Skipper** (or the button named for your frame). If **Review photo** appears instead, tap it. On Android 3.89 or later, double-tap the Review image to inspect it at 2×; Back first returns it to fit, and a second Back leaves Review. Confirm the send. Allow **Nearby devices** if asked.
4. Hold the back of your phone against the frame’s NFC corner. Once it detects the frame, move the phone away from the corner but keep it nearby until sending finishes. When the app says **Your frame is refreshing**, wait for the frame to finish before sending another photo.

Each frame transfer needs a new tap. NFC finds the frame; Bluetooth sends the image. Your original photo stays unchanged. On Android from 3.79, **Settings → Frame & transfer → NFC tap vibration** lets you choose the feedback strength or turn it off. The vibration confirms the tap, not delivery.

**On 3.30 or later:** After sending from the editor, use **Add to Favorites** to keep the finished image and protect its linked editable project, or **Save as Profile** to reuse the look on another photo. Saved profiles can also be selected as the default for new photos.

On 3.14 or later, you can also tap **Share → OpenReflection** in your Android gallery or another app. Share one photo to open the current editor, or 2–12 to create a collage. Older releases open Classic Studio. If a shared photo fails to open, update to 3.53 or later and try again.

On 2.76 or later, choose **Other device** as the frame model to export instead. In the review screen, tap **Share image** and use Android’s share sheet to send the prepared PNG to another app. OpenReflection does not transfer it directly to another device.

On 3.26 or later, to apply the same look to several photos, tap **Done → ⋮ → Batch export**, choose up to 12 photos, then save the ZIP of PNGs. Fit or Fill is applied separately to each image; manual zoom, pan, rotation, flip and local masks are not copied. On Android from 3.96, after choosing the ZIP destination, you can follow progress, retry a failed photo, or cancel before ZIP writing begins. On Windows (3.98 or later), you can also open a photo’s Ready screen and use **File → Import image folder**. Choose **Batch export** for 2–12 photos; folders with 13–256 open the separate Windows Batch workspace.

## What to try next

- **Choose the look new photos start with.** On 2.62 or later, open **Settings → Editor & rendering → Default profile**. On 3.46 or later, new installs start with the new **Skipper Balanced** (formerly Skipper Refined); the original Balanced is now **Skipper Legacy**. Your saved default and projects keep their existing recipes.
- **Try a different look.** Open **Looks** to compare presets. On 3.54 or later, choose **Photos** for realistic photographs, **Anime** for fine-grain illustrations, **Art** for a warm museum-gallery finish, or **Grayscale** for neutral monochrome images. On 3.54–3.91, the **1-bit Colour** profile uses white paper plus one ink. On 3.92 or later, the renamed **Retro 1-bit** profile uses Retro 1-Bit dithering for chunky pixels. Choose black, red, yellow, green or blue under **Dithering → Options → 1-bit ink**. Use **1-bit Colour** dithering to access **1-bit threshold** (Photo, Manga or Line art) and **Invert 1-bit**. For warmer portraits and scenes, try **Skipper Warm** (called Skipper Smooth in 3.89–3.90); neutral colours may look warmer too.
- **Refine an Auto result (3.31 or later).** In **Auto suggestions**, tap a thumbnail, use **Refine** to explore an adjustment or **Combine** to mix compatible options (under **More options** on 3.54 or later), then **Apply**. On Windows from 3.95, **Auto** and its settings sit at the top of the right options panel; use the header if the panel is hidden. Apply or **Use A / Use B** returns to the editor; Back from Compare returns to suggestions. On Android from 3.96, tap **Score breakdown** in the Auto header for details. Scores are relative estimates, not physical measurements. On 3.53 or later, turn on **Tools → Auto preferences → Review before applying** to keep the current edit until you tap **Apply** (or choose **Keep current edit**). If **Learn from my choices** is enabled, use **Rate frame result** after the frame refreshes, directly on the success screen from 3.53 or in **Library → Sent** from 3.30.
- **Create a museum-style look.** On 3.54 or later, choose **Profile → Art** for the Skipper Balanced colour table, warm Gallery filter and 100% Calibrated Floyd–Steinberg, without edge damping or sharpening. On 2.97–3.53, or to adjust the effect manually in later builds, start with Skipper Legacy (Skipper Balanced before 3.46), then choose **Looks → Filter → Gallery** in Android Pro Edit or the Windows Editor (3.91 or later) for softer colours and warm ivory highlights. Select **Natural** to remove the tint. For bolder graphic art, choose **Profile → Skipper Vivid** (3.57 or later). It combines the Skipper Quality colour table with Calibrated Floyd–Steinberg without extra saturation.
- **Return to a saved project.** Tap **Home** in the editor, then choose **Continue editing** for the latest one. From 3.53, tap the frame name beside **Create** to choose a frame, or **Last sent** in the Android Sent shelf to reopen the most recent sent photo. Windows uses the Exported shelf (with **Last export** from 3.92). On 3.40 or later, **Manage** beside Recent opens **Library → All projects**: tap any saved project and choose **Edit**. Search by project or album name, even without accents. On older versions, tap a project in **Recent** to reopen it. On 2.68–3.39, **Manage** shows the 24 most recent projects first; **View all** reveals older ones, and search is available from 2.82.
- **Keep a project easy to find.** On 3.40 or later, tap the heart on a project in **All projects**. Use **Sort and filter → Favourites** to find starred editable projects. On 2.71–3.39, choose **Favourite** in a project’s **⋮** menu in **Recent** and use the **Favourites** filter in **Manage**.
- **Manage the whole library (3.30 or later).** Tap the **Library** heading with the chevron to browse projects, Favourites and Sent together. On 3.40 or later, **View all** opens the matching collection; tap an image for **Preview**, **Edit** or **Send** when available. Hold to select several, or use **Sort and filter**. On Android from 3.77, **Size** offers Compact, Standard and Large thumbnails. On 3.53 or later, enable **⋮ → Open on tap** to open projects or saved previews directly; use each photo’s options button for other actions. Select several editable projects and choose **Prepare favourites** to save new rendered favourites with a shared profile while preserving their framing. On 3.35 or later, tap several hearts without waiting; an hourglass means that favourite is saving. To restore removed items for seven days, open **Recently deleted** in the Library’s **⋮** menu (trash icon on 3.30–3.39).
- **Group images in the Library (3.95 or later).** Open a group of **Variations** to choose an individual edit of the same original. Drag one image onto another to create a stack, or select several and choose **Actions → Stack images**. On Windows, and on Android 3.95–3.97, tap a stack to expand it. Clear search and filters, and leave Smart collections to see your stacks. Each edit is preserved. From 3.97, the same groups appear on Home in Recent, Favourites and Sent (Exported on Windows). On Android from 3.98, tap the stack cover or count on Home or in the Library to open a scrollable folder. Choose a photo or use its options to remove it from the stack or unstack the group. Drag the stack control on Android or a tile on Windows, or use the stack control to choose its destination.
- **Choose your browsing preview (3.99 or later).** **Settings → Photo library → E Ink preview** (on by default) uses saved E Ink previews on Home and in the Library when available. Turn it off to browse original project photos instead; saved Favourites and Sent (Exported on Windows) remain rendered images.
- **Browse favourite photos in a gallery (3.46 or later).** In **Library → Favourites**, tap **Gallery view** (carousel icon), swipe through the photos and tap the centre photo for actions. On 3.53 or later, tap **Full screen** to browse without Library controls; tap the centre photo to preview it or **Send** to review a transfer. Close full screen, then tap **Grid view** to return. From 3.54, tap the museum icon for **Gallery room**. On 3.55–3.57, swipe along rows of framed art; from 3.58, drag the staggered Museum layout in any direction. From 3.59, tap any Museum print to enlarge it, use **Project options** for actions or Back to return to the same spot. Use **Cover Flow** (through 3.56) or **Focus Carousel** (3.57 or later) to return to one large photo with neighbouring previews.
- **Try another format.** Select **Create collage** on the home screen, or use **Settings → Reading → Open book** to send a page from an EPUB, CBZ or PDF.
- **Opening older projects?** From 3.93, older choices such as Anime Classic, Portrait, Landscape, Skipper Illustration and Amber Boost are archived, not offered for new selections. Existing editable recipes and saved rendered images are retained. If an archived profile was your opening default, new photos use Skipper Balanced instead. Colour tables and presets removed in the earlier 2.73 manufacturer-calibration cleanup are different: they may reopen with Skipper Legacy and look different.
- **Go further when you need to.** On Android (or Windows through 3.90), use **Tools → Switch to Pro Edit** for more controls. On Android from 3.78, expand the bottom controls and tap **Switch to Pro Edit** directly. On 3.54 or later, Pro Edit uses a teal accent. In the Windows Editor from 3.91, expand **Advanced adjustments** or choose a tool in the rail instead. You don’t need to import a colour table or calibrate your camera to send your first photo.

**Optional storage limit (2.72 or later):** **Settings → Photo library → Auto-delete old projects** is off by default. If enabled, saving or duplicating a project removes the oldest unstarred projects above the limit. On 3.29 or earlier this is permanent; 3.30 or later moves them to **Recently deleted** for seven days. Protect an editable project by tapping its heart in **Library → All projects** (3.40 or later), or choose **Favourite** in its **⋮** menu in **Recent** (2.72–3.39); starred projects don’t count toward the limit. On 3.29 or earlier, **Save to Favourites** on the Send screen saves only a separate rendered image. On 3.30 or later, a rendered favourite linked to an editable project also protects that project. Original photos, rendered favourites and sent copies aren’t touched by project cleanup.

On 3.30 or later, **Settings → Photo library → Sent history limit** controls how many local Sent records are kept (24 by default, or choose another limit). Older records move to Recently deleted after a new successful recorded transfer.

**Back up your library (3.53 or later):** From Home, open **Settings → Photo library → Back up workspace** to save a ZIP containing your projects, favourites, sent photos, calibration and settings. The ZIP is unencrypted; keep it somewhere private and secure. **Restore workspace** lets you select which groups to restore, refuses conflicting files or settings, and asks you to restart the app afterward. Only restore your own backups. From 3.96, include **Saved collages** in the backup and restore checklists to carry editable boards; restore does not overwrite existing boards. In 3.95, editable boards were local only. Library sync still excludes editable collages and manual stack groups; manual stack membership is local, while the underlying Library projects remain part of the backup. On Windows, a relocated or portable workspace folder alone does not carry editable collages.

**Optional paired Library sync (3.74 or later, preview feature):** With matching Android and Windows builds, pair using the Windows NFC remote first. On the same trusted private Wi-Fi network, open **Library → Project options → Library sync** on both devices, start Sync on Windows, then **Sync now** on Android. Deletions remain local; conflicting versions are kept and logged. From 3.75, **Settings → Photo library → Automatic Library sync** is off by default. Enable it on both paired devices to sync periodically over Wi-Fi while OpenReflection is running on Windows; Android may defer background work. Keep separate backups and see the [Library sync guide](docs/library-sync.md) for limitations and physical testing.

## Troubleshooting

On 3.74 or later, skip the intro on future launches by turning off **Settings → Editor & rendering → Animations → Startup animation**. Other animations and rendering quality are unchanged.

On 2.74 or later, open **Settings → Help** and use **Search help** to find offline illustrated guides, or choose **Getting started** for the interactive tour.

| Problem | What to try |
| --- | --- |
| The phone doesn’t detect the frame | Wait for the tap prompt, check NFC, and move the back of the phone slowly over the frame’s NFC corner. |
| The tap works but sending stalls | Check Bluetooth and **Nearby devices** permission. On 3.82 or later, turn off **Adaptive pacing (experimental)** or **Fast Bluetooth transfer** in Settings → Frame & transfer → Transfer if enabled. Tap **Retry**, then tap the frame again. |
| The previous photo is still visible | Wait for the transfer and the display refresh to finish. |
| Android’s photo picker doesn’t show the file you want (3.77 or later) | In **Settings → Appearance**, turn off **Prefer Android Photo Picker** to use Files instead. |
| Windows is low on disk space (3.85 or later) | In **Settings → Editor & rendering → Disk cache**, reduce the 32 GiB default limit, choose **Clear disk cache**, or select **Off**. This removes generated previews, not your originals. |
| Android won’t install an update | See [signing and upgrades](docs/signing.md). A different signing key can prevent an in-place update. Uninstalling or clearing app storage can erase local work. |

Still stuck? [Report a problem](https://github.com/Cinnamoni/OpenReflection/issues/new/choose) with your app version, Android phone model or Windows version, and the last message you saw. Leave out personal photos and device identifiers.

## Advanced guide

<details>
<summary>Colour tables, dithering, calibration and editor settings</summary>

## Choose a colour style

Profiles, colour tables and dithering methods have distinct names in Android Quick and Pro Edit and in the Windows Editor. The following Skipper names apply from 3.46: Legacy (previously Balanced profile / Skipper Calibrated table), Balanced (previously Refined) and Quality (previously Ideal). Search using the current or previous labels. Existing saved projects, looks and favourites keep their original identifiers.

Open **Colours** in Quick Edit or **Color** in Pro Edit; in the unified Windows Editor, use the Colour and dithering group or the Colour tool. Hold a thumbnail to see its features, best uses, strengths and trade-offs alongside a rendered preview of your image. Select **Uncalibrated** to bypass colour calibration.

| Style | Try it with | What changes |
|---|---|---|
| **Skipper Legacy** | Everyday images | Independent camera-calibrated colour table |
| **Warm Portrait** | Faces and family photos | Softer contrast and gentler skin tones |
| **Natural Vivid** | Forests, coastline and sky | More separation between dark and light areas and stronger greens and blues |
| **Illustration Vivid** | Anime and graphic art | Bolder pinks, violets and reds |
| **Soft Pastel** | Watercolours and soft illustrations | Lighter midtones and muted colours |
| **Adaptive Blend** | Mixed scenes | Blends the six local styles using neighbourhood colour, brightness and detail |
| **Night Lift** | City lights and dark illustrations | More visible shadow detail and brighter coloured lights |

New photos normally start with Skipper Balanced (the former Skipper Refined profile, using LUT 42). Skipper Legacy is the independent camera-calibrated base, still used for the Classic baseline and automatic derivative base when no personal calibration is available. Change the default profile in **Settings → Editor & rendering → Default profile**. Existing projects retain their numeric settings. From 3.93, profiles and colour tables archived from new choices retain their IDs and saved recipes; an archived opening default falls back to Skipper Balanced. Older unavailable IDs from the 2.73 calibration cleanup may migrate to Skipper Legacy. On 3.12 or later, use **Settings → Colour tables → Derivative base** to select the LUT used by all creative colour tables. On 3.74 or later, Skipper Balanced is the default if no preference was saved; explicit choices are retained. **Automatic** uses My Calibration when available, otherwise Skipper Legacy. You can also choose Skipper Legacy, Skipper Quality, Skipper Balanced, My Calibration or an imported LUT when available. Creative tables are reusable adjustments to that base, so a changed base changes their next render; the picker shows the effective base. Standalone tables and saved rendered copies are unchanged. Quality- and Balanced-based styles inherit their respective LUTs, not their separate rendering algorithms.

On 3.53 or later, use **Settings → Frame & transfer → Frame workspaces → Save current workspace** to name a set of frame, calibration, default-profile and transfer settings. Selecting a workspace and tapping **Apply** replaces the active frame settings and calibration. Save the current workspace first if you want to return to it.

The **Experimental** collection in Colours or Color includes **Skipper Quality** (formerly Ideal, a datasheet-based optical model) and **Skipper Balanced** (formerly Skipper Refined). Choose **Profile → Skipper Balanced** and keep its default settings to try the independent spectral LUT with compact six-pigment error diffusion designed for fine grain and fewer stray pigments. Through 3.52, other compatible rendering modes can use its portable spectral LUT with Floyd–Steinberg diffusion. On 3.53 or later, choose another **Image finish** (Quick Edit) or **Dither** (Pro Edit) method with either spectral profile without changing its selected colour table. Keep the profile’s selected finish for its usual result. From 3.92, the shared Hybrid method displays **Six-pigment coverage** for compatible Balanced recipes or **Scene-aware diffusion** for Skipper Quality when their specialised settings are active. Both spectral tables are bypassed in Manga and PC-98. These spectral models are not fresh physical panel measurements. Use Skipper Quality for its scene-aware optical recipe or Skipper Legacy for the original camera-calibrated hybrid recipe.

### Sharpen line art

In **Adjust**, choose **Adaptive sharpening**. Start around 40 for soft outlines. The control defaults to zero and works independently of Sharpness. It acts after optional Kuwahara smoothing and before colour calibration. It limits contrast changes to the local tonal range.

### Fingerprint

Choose **Image finish → Fingerprint Ridges** (or **Dither → Fingerprint Ridges** in Pro Edit). Use **Pattern size** in the sliders menu to change ridge spacing. Try 16 for flowing loops or 24 for a bolder print. Midtones show the pattern most clearly. It works in colour and monochrome.

### Adjust dithering while you edit

Open **Image finish** (Quick Edit) or **Dither** (Pro Edit). Tap the method name to choose a pattern. Drag the percentage slider to see a fast preview. Release it for the full-resolution result. Double-tap the percentage to restore 100%. At 0% the editor uses solid inks.

For anime or drawn artwork, choose **Kuwahara + Jarvis**. Open the sliders beside the method and choose **Smoothing**. Start at 65% for light texture, lower it for fine pencil strokes, or set it to zero for ordinary Jarvis–Judice–Ninke. Smoothing happens before colour calibration. The strength slider separately controls how much dithering is applied.

Try **Jarvis–Judice–Ninke** for broad gradients, **Sierra · Serpentine** for fine contours, or **Ostromoukhov · Spectra** for tone-dependent diffusion. The latter interpolates sampled weights from [Ostromoukhov’s variable-coefficient method](https://www.iro.umontreal.ca/~ostrom/publications/pdf/SIGGRAPH01_varcoeffED.pdf) and uses the target luminance to share one kernel across the colour channels. All three use the selected calibration before diffusion.

## Skipper Legacy colour table

**Skipper Legacy** is a standalone table derived from a real Skipper panel camera calibration, independent of My Calibration and Imported LUT. Select it under **Color calibration → Skipper Legacy**, start at table brightness 0%, and try **Regional Diffusion** in both Quick and Pro Edit. It uses exact trilinear interpolation, bounded OKLab residual regularisation, soft colour compression, a monotonic neutral curve and a limited simulator-validated correction for pigment averages. The original six ink anchors and all selectors are unchanged. The LUT is not a vendor table or a new pigment model. Physical colour accuracy still depends on panel and light; the simulator is not a fresh physical measurement.

The bundled resource is an ordinary OpenReflection camera EI41 snapshot (64³, ORC1 flags 7). To regenerate it from your own original Skipper Pro export, with NumPy and SciPy installed:

```sh
out=$(mktemp -d)
javac -sourcepath android/app/src/main/java -d "$out" tests/SkipperBench.java
java -cp "$out" org.openreflection.handoff.SkipperBench standard "$out/standard.bin"
python3 scripts/generate-skipper.py OpenReflection-Skipper-Pro.bin "$out/standard.bin" Skipper.bin --work "$out/fit" --bench-classpath "$out"
```

The source camera export is not bundled. See `scripts/skipper-metrics.md` for the original generation's numerical checks and simulator results.

## Profiles for photographs and illustrations

On 3.54 or later, choose **Profile → Photos** for natural photographic preparation and the Skipper Balanced six-pigment coverage finish, with modest detail sharpening and no anime-specific contour enhancement or cel smoothing. Choose **Profile → Anime** for a dedicated illustration recipe using the Skipper Balanced spectral table and Hybrid Diffusion at 100% (**Six-pigment coverage** from 3.92 at default settings), with restrained colour/detail adjustments.

From 3.93, hold a profile's thumbnail or row to see its recipe's colour table, finish and settings. Selecting a new profile resets the previous profile's own tone, sharpening and texture settings to its recipe; framing and local edits are retained. On Windows, the confirmation lets you keep compatible tone adjustments or apply the entire profile. Older profile and table choices are archived rather than renumbered, so saved edits retain their recipes.

## Imported colour table

In Settings, choose **Import .bin LUT** and select a Spectra 6 EI41 v1 binary table (1,048,626 bytes). The format contains a 32-byte header, six RGB inks, 64³ RGB targets and 64³ ink selectors. OpenReflection interpolates the targets trilinearly. Other binary formats and previous packed tables are unsupported.

The app validates the file before replacing the active table and saves it privately outside Android backups. Import again to replace it. You do not need an external file to use a built-in colour table.

To export a camera calibration, open **Settings → Camera calibration → Calibration profiles → Export active LUT (.bin)**, or select **Export LUT (.bin)** from the menu of a saved calibration profile (it does not need to be active). The Android file picker lets you choose a location/name. The file is a 1,048,626-byte EI41 v1 snapshot of the generated **My Calibration** LUT, including the six-pigment palette, 64³ colour targets and selectors. The two normally reserved header words carry an OpenReflection marker and sampling flags so reimport preserves the LUT mapping and neutral-guard policy rather than forcing interpolation. Ordinary third-party EI41 imports are unchanged. Other readers that require zero reserved words may not accept this extension.

Use **Settings → Colour tables → Import .bin LUT** to reopen the file, then select **Imported LUT** in the editor. Supported for six-, 51- and 96-colour calibrations. The file captures the fitted table, not the raw measurement set, the active profile, or editing controls. Match the table brightness and dithering settings when comparing; importing does not replace My Calibration measurements or change the derivative-table base. A new imported file replaces the previous Imported LUT.

Select **Colour calibration → Imported LUT** to use the table with your chosen dithering method. The table has its own brightness control, initially neutral. **Remove imported LUT** deletes the private copy.

## Calibrated Floyd–Steinberg

Choose **Dither → Calibrated Floyd–Steinberg** with any colour table, including Uncalibrated. This runs serpentine Floyd–Steinberg at 100% with edge damping and sharpening disabled. Switching methods restores your previous controls. The standalone method works without the Reflection Frame app.

For other methods, use **Sharpening** in the Dither menu to bypass both sharpening sliders. **Edge damping** appears for methods that support it. Both switches retain the slider amounts when turned off.

## Phase 1 calibration cleanup

Manufacturer-app extraction and built-in third-party calibration tables have been retired. The Skipper LUT and generic camera calibration and LUT import/export are retained. Saved projects using unavailable calibration IDs resolve to Skipper without renumbering surviving IDs; existing explicit dithering and framing settings are preserved. Three-Tap Diffusion and Calibrated Floyd–Steinberg remain independently available.

## Get more out of the editor

The frame has six inks — black, white, red, yellow, blue and green. It creates the appearance of other colours by placing tiny dots next to each other. This is called **dithering**. In Quick Edit, **Image finish** controls the dot pattern and **Colours** controls how the photo’s colours are mapped to the frame.

| If you want to… | Try this |
| --- | --- |
| Smooth out gradients | Start with **Image finish → Adaptive Screen**. |
| Keep outlines crisp | Try **Regional Diffusion**. Below Shadow cutoff (64/255 by default), edge damping and sharpening are disabled. |
| Bring out pinks and purples | Try **Anime** with the **Illustration Vivid** colour table. |
| Compare two versions | Tap **Pin A**, make a change, then tap **A/B** and drag the divider. |
| Check the original | Hold the eye button. Release it to see your edits again. |
| Save or reuse a look | Open **Looks → sliders icon → Saved looks**. Save the current look or tap a saved thumbnail to apply it. On 3.53 or later, **Settings → Saved looks → Profile options** lets you rename, duplicate, describe, reorder or set a saved look as the default. To reproduce a shared creative look (.orlook) on another device, match the derivative base and custom LUT file, if used. Share the finished PNG for the rendered result. |
| Recover an earlier edit | Open **Tools → History** to compare, restore or continue in a new project. |

For more control on Android or Windows through 3.90, open **Tools** (three dots) and select **Switch to Pro Edit**. Switching modes keeps your edits. The full Windows Editor from 3.91 already provides these tools: a colour mixer, selective adjustments, textures and **Lab**, where you can compare four versions of the same picture.

### Beyond a single photo

- **Create collage** is on the home screen. On 3.95 or later, select 2–12 photos from your device or **Library**, add or replace them, and use **Save collage** to keep an editable board on this device. On Windows (3.98 or later), if all the photos are together in one folder, use **File → Import image folder** from Home and choose **Create collage** for 2–12 photos. From 3.96, Save collage updates the current board, and **Save as** keeps a separate editable copy. Reopen a board through **Saved collages** in the Library options or collage Tools. **Open in editor** creates one combined image to render, send or export; that finished image cannot reopen as an editable collage. On 3.94 and earlier, choose photos from your device and open the combined picture in the editor.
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

- **Settings → Editor & rendering → Rendering budget** controls draft size and background work. Power saving limits workers, cache size and speculative suggestions. Balanced adapts to rendering latency. Performance favours larger settled previews. Battery saver, low RAM and thermal pressure can limit all three modes. Final output remains 1200 × 1600.
- **Animations** is a separate setting: Off disables custom motion; Minimal retains lightweight progress; Adaptive reduces effects under sustained frame-timing or device pressure and restores them when healthy; Full enables visual effects even with Power saving selected. System reduced-motion and accessibility settings take precedence.
- **Tools → Auto preferences → Search depth** selects Fast (up to 40 initial drafts, 12 shortlisted, 6 detailed and 3 native), Balanced (up to 72, 18, 10 and 6, reduced under load), or Thorough (original search, default). Smaller searches may choose different edits. Scoring retains native artifact checks.
- Full screen and the inspection lens reuse the editor texture when available. Pinned images, transfer snapshots and portable files still use independent bytes.

### Preview and Auto controls

- Use **Tools → Auto preferences** to choose a scoring preference and lock the selected colour table, dithering/profile, brightness, saturation or framing. Framing is locked by default. Unlocking it allows centred Fit and Fill drafts.
- **Compare colours** lets you choose either table independently and inspect the same crop, adjustments and dithering. Only the chosen table is applied to the editor.
- With Advanced adjustments enabled and Regional Diffusion selected on a colour image, **Tools → Shadow inspection** shows the actual regional fallback in a 600-pixel preview. Blue denotes shadow fallback, yellow denotes pixels just above the threshold, and green denotes normal Regional Diffusion processing. Optional red marks mapped black/white endpoints; these are indicators, not a physical clipping measurement. The inspection is temporary and never changes the transfer raster.
- Recent completed rasters are kept within a bounded per-render-lane cache and evicted on memory pressure. Returning to a previous crop can reuse its six-pigment raster.

### Software updates

Open **Settings → Software updates** to check for stable GitHub releases, read release notes and download the ARM64 APK. Automatic checks are enabled by default and occur at most once per day when the app is opened or resumed. They can be switched off; manual checks remain available. Public release checks need no account or token. For private releases, set up **Read-only GitHub access** on your phone, or download the matching signed ARM64 APK from Releases while signed into an account with access. Download and installation require user action. The updater verifies the release version code, package name, current signing certificate, download length and any SHA-256 digest supplied by GitHub. Android validates the APK during its normal installation confirmation. The update installs over the existing app and keeps its data. A differently signed build is refused; do not uninstall the app to bypass this check.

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

[Transfer design](docs/transfer.md) · [Interoperability](INTEROPERABILITY.md) · [Provenance](PROVENANCE.md) · [Contributing](CONTRIBUTING.md) · [Language packs](docs/localization.md)

</details>

## Licence

OpenReflection is an independent project unaffiliated with the frame manufacturer. It is licensed under [GPL-3.0-only](LICENSE). See the [third-party licences](THIRD_PARTY.txt), [Gradle Wrapper notice](docs/Gradle-NOTICE.txt) and [project notices](NOTICE.md).
