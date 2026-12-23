# Skipper colour table: blush and rose correction

The shared Skipper colour table retains the independent calibrated ink anchors,
the exact EI41 selector grid, interpolation policy and monotone neutral axis.
All profiles using the built-in Skipper table (including its derived looks) share
this colour correction. A different imported or camera-calibrated table remains
unchanged.

The 2026-12-23 revision adds a small, smooth RGB-target correction for pale skin,
warm blush, pink/rose fills and excessive red dominance in supported midtones.
It is based on paired rendered-image colour averages, **not vendor LUT values**.
No source illustrations or vendor LUT data are included. Dark regions, the full trilinear neutral corridor,
and saturated genuinely red colours are protected; colours not supported
by the samples retain the existing target. Pink still has the physical six-ink
gamut limitations of Spectra 6.

## Reviewed calibration revisions

The prior independent table was generated with `scripts/generate-skipper.py`.
The new target correction was fitted against rendered patch averages and
regularized with localized, feathered hue and luminance gates. Training images
and intermediate calibration artifacts remain private. The corrected table is
the single reviewed bundled binary LUT; the repository audit pins its exact
checksum.

- Prior Skipper: `8296833add00e824f4abe63a15bbd8311c9aa5bf47082907febba7108562f32c`
- Corrected Skipper: `9967798e663a4819f6a5a4932c69dbc662bf1cfc4c9f5bf73b0e8931a2915d71`

16,392 of the 262,144 RGB target nodes changed (6.25%). All 262,144 ink selectors,
the six anchors and file header are bit-for-bit unchanged. There is no additional
per-pixel work or new profile ID. Existing thumbnails are keyed by the Skipper
table content identity, so previously cached raster thumbnails are invalidated
when this calibration changes.

Validation used the native renderer with the same six-ink preview palette,
including five separate earlier illustration regressions. These are image-space
simulations, not physical colourimeter measurements. The desktop Java check
also measures synthetic pale skin, blush, rose, true red and grey patches
through Skipper Balanced, Official and Adaptive selection.
