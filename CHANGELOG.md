# Changelog

## Unreleased

- Recover texture in dark Skipper shadows and replace unwanted blue clusters with a feathered, blue- and white-free ink mix in Balanced and Stronger Fills.

- Auto tries the selected Skipper table with its calibrated dithering methods, uses repeatable one-control draft variations, and checks finalist rasters at panel resolution for shadow specks, directional banding and missing detail.

- Keep paper-white dots out of deep-shadow interiors in Skipper Balanced and Stronger Fills, while preserving grayscale diffusion and leaving nearby glints and bright contours eligible.
- Add Skipper Balanced, Skipper Stronger Fills, and Skipper Stock Approx quick profiles. The two new hybrids suppress the green screen in dark teal transitions without changing the Skipper LUT.

- Add a Skipper Anime profile that applies the Skipper table and Adaptive at full strength, keeping an already-selected compatible camera LUT.

- Refine Anime with Adaptive and the Skipper or Imported OpenReflection camera table: balance ink across smooth green gradients without row-direction diffusion, and break long runs in flat areas without changing their pigment totals. Older camera imports sample green gradients between their stored LUT nodes; the LUT file and ink codes are unchanged.

- Renamed Adaptive Regional to Adaptive. Below the adjustable shadow cutoff, disable edge damping and sharpening while retaining the selected diffusion strength.

- Export active or saved camera calibration LUTs as EI41 v1 .bin files. Reimport via Imported, preserving the generated palette, targets, selectors and original lookup policy. Replacing an imported LUT also invalidates its cached thumbnails.

- Added V2 coded 60-patch camera calibration, with spatial illumination compensation, linear-light regional sampling, glare checks and measured patch-confidence review. Professional mode combines two sheets into 96 measured colours, including 45 three-pigment recipes, used by My Frame and its derivatives. Existing calibration profiles remain compatible.

- Renamed Prism 6 to Standard. Replaced the other 15 local calibrations with Portrait Soft, Landscape, Cel Colour, Pastel Wash and Night Glow. Updated Auto and colour comparison.

## 2.00 · Build 200

- Tuned Prism 6 against a paired preview comparison to deepen shadows, warm pink midtones and reduce excess red in dark fabric.
- Added Prism 6, a standalone calibration with richer midtones and stronger red ink coverage. Existing calibration selections and defaults are unchanged.

- Based all 15 local colour styles on Prism 6. Official support now requires opting in under Settings and no longer affects local styles.

- Added an optional Official look, a separate colour-only selector and a startup preference when an installed Reflection Frame app supplies the verified Default v2 data. Tools can open Reflection Frame for its own image processing.

- Adaptive regional reduces isolated white dots in smooth coloured areas while preserving neutral ramps and highlights.
- Adaptive ordered uses a continuous 16 × 16 screen and reduces high-contrast white dots in coloured shadows. Dot, halftone, stippling, decorative and Bayer 4 × 4 and 16 × 16 screens can mix more than two inks per shade. Monochrome and fixed-ratio patterns keep their intended limits.

- The home screen follows the device theme. The editing canvas stays dark for consistent colour comparison.
- Browse looks by subject, find the suggested setting by its star and reopen recently previewed options faster.
- Double-tap a slider to reset it. Reset a whole section from its menu or restore an earlier edit from Tools → History.
- Frame controls adapt to small screens. Transfers show smoother progress and guidance after an interruption.
- Removed Perceptual dithering. Projects and looks using it fall back to Profile default. Smooth now uses Adaptive ordered. Other indices, pigment tables and the frame protocol are unchanged.

## 1.01

Introduced the persistent release signing key. Use builds signed with the same key for in-place updates.
