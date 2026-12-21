# Changelog

## Unreleased

- Separate photo framing from non-destructive inspection zoom and panning; double-tap for native pixels, with an optional composition grid in Frame.
- Try profiles, colour tables and dithering methods in a live preview strip; browse the full catalogue, then apply once or cancel without an undo entry.
- Compare any two Auto candidates with synchronized full-resolution proofs, raw ink/E Ink views and scene-weighted criterion scores.
- Guide Standard and Professional camera calibration through transfer, capture, independent validation and saving, with resumable hardware-specific sessions. Retain manual calibration.
- Search currently available settings with synonyms, recent in-session destinations and highlighted deep links; open calibration settings directly from the editor's Colour menu.

- Cache fitted camera models and generated local LUT grids across app restarts, with versioned keys, integrity checks and bounded storage. No installed vendor LUT derivatives are persisted.
- Auto now screens at 150 × 200, shortlists up to 24 at 300 × 400, and checks up to 12 at 600 × 800 while keeping visual and algorithm diversity.
- Accelerate physical proofs with exact sliding pigment counts, recipe memoization and separable blur; reuse the prepared proof for light changes. Parallelize independent pixel operations with a bounded worker pool and use packed exact trilinear LUT arithmetic; error-diffusion order and rounding are unchanged.

- Fit a nonlinear pigment interaction model from Standard/Professional camera measurements, with an OKLab chroma-compression knee and a portable inverse RGB grid. Existing six-solid profiles retain their original correction.
- Added a third coded independent validation sheet with 45 held-out recipes, camera-relative CIEDE2000 metrics, reference/saved-calibration comparisons and matched swatches. Validation cannot overwrite a calibration.
- Realistic preview estimates local mixed-ink reflectance from measured recipes and averages in linear light. Auto V2 uses scene-weighted colour, detail, contrast, gradient, grain and neutral metrics, and includes My Frame candidates.
- Reuse mapped colour targets on pre-mapped dither paths when only dithering settings change; invalidate on crop, colour, local edit, sharpening or calibration changes.

- Camera-calibrated tables now use exact trilinear interpolation across their RGB target grids, including My Frame derivatives and older saved measurements. Camera LUT exports preserve the new sampling policy; previous exports remain compatible.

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
