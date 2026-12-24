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

## Crimson knit and warm midtone revision

The next bounded RGB-target correction improves textured muted crimson and
warm cream/skin midtones from comparisons of independently rendered images,
without reading or copying vendor LUT nodes. The exact preceding reviewed
resource is the sole input to `scripts/tune-skipper-crimson.py`, which reproduces
the new binary. 49,422 target nodes (18.85%) change by at most 12 RGB codes;
mean absolute channel change is 0.908 codes. The header, six ink anchors,
all selectors and exact neutral nodes are identical. Interpolation, genuine
primary red, neutral ramps and the earlier skin/blush/rose checks are retained.

The separate crimson texture post-pass is retired: correcting the target LUT
before the existing diffusion preserves the knit and folds. On the private
red-knit test crop the mean difference from the Official paper simulation
decreases from 4.70 to 3.08 RGB codes; high-pass luminance detail correlation
with the source is 0.880 (previous Balanced 0.861, Official 0.828). Local
simulated pigment grain is 40.27 codes vs 43.56 for Official. These are
software measurements, not physical calibration. The nine earlier visual
regressions were re-rendered; overall score changes range from -0.058 to +0.167,
and the spotlight beam still has zero white dots in deep shadows.

- New reviewed Skipper SHA-256: `2c6885028b229b8fe15fed419bfe480b01a20e07028f6d293c5be92873ca0b2a`

## Muted sage-green revision

Muted sage midtones, including hair, now have a small localized target lift
and chroma relaxation in the shared Skipper table. The old scene-specific full lift is replaced by the shared grid; a half-strength residual remains only in the already validated daylight, spotlight and charcoal scenes to preserve rim-lit detail without a double full correction. Built-in Skipper Balanced also feathers the ordered green screen
and the blue-free shadow mix away from locally muted sage; warm shadows and
strong green fills retain their existing rules. Imported/camera tables are
unmodified. The complete neutral interpolation corridor is preserved, not
just the exact diagonal.

The reproducible generator `scripts/tune-skipper-sage.py` takes the preceding
reviewed independent grid and no vendor data. It changes only 8,884 target
nodes (3.39%), with maximum channel displacement 24 codes. Header, six pigment
anchors and all 262,144 selectors are unchanged. A new cafe portrait improved
from 68.51 to 69.70 in the software simulator; the selected hair crop's
source-relative colour error fell from 9.03 to 4.24 and spatial chromatic
grain from 3.69 to 2.06 (Official+vendor 9.00 and 2.30 respectively).
These are comparisons of simulated native ink patterns, not physical panel
measurements. Thirteen earlier illustrations were re-rendered, including
the basket, purple/neon scenes and previously accepted spotlight and knit.

- New reviewed SHA-256: `94bb1416fefaa8c5b8c32f0876efae3711cf2371262ec217b0b0c8290bbec893`

## Mixed warm/cool illumination revision

A restrained shared-grid brown-shadow, muted warm fabric and red relief
adjustment follows the existing sage correction. The reproducible
`scripts/tune-skipper-mixed-light.py` generator uses only the preceding
independent Skipper grid and changes 14,614 nodes (5.57%, maximum 12 codes
per channel). Neutral interpolation corridor, panel anchors, header and
selectors are unchanged. Imported calibrations and the vendor LUT are not
modified.

Built-in Skipper Balanced distinguishes broad warm backgrounds with sage,
teal, crimson and deep shadows from the earlier warm-light scenes. Its
existing source-aware cool shadow recovery avoids muddy olive cloth; the
teal screening fades locally rather than disabling strong green fills.
No new profile is required. In a mixed-light illustration, the measured
source-relative error on stockings falls 6.10 to 4.12, red upholstery
5.81 to 3.30, and dark brown walls 3.88 to 1.50. Deep-shadow white
pixels drop from 3 to 0. Overall simulated score rises 66.92 to 67.69
(Official + vendor 68.55). Sage remains closer to the source than Official.
These are software paper simulations, not measured panel output.

- New reviewed SHA-256: `eadd4ec8217d9357c1982be40654be7a3543db37ce086b3cb7e734c88bd3ca84`

## Rose-lit midtone revision

The shared independent table now has a bounded copper, rose, mauve and
muted-violet midtone adjustment. The reproducible
`scripts/tune-skipper-rose-light.py` generator uses only the previously
reviewed Skipper resource; it changes 10,666 target nodes (4.07%), at most
19 codes per channel. Six pigment anchors, header, selectors and the
neutral interpolation corridor remain unchanged. The changes fade out in
bright pastels, strong blues and deep shadows to protect previous work.

Built-in Skipper Balanced recognises broad copper/rose/violet/gold lighting,
reuses the existing source-aware shadow recovery, and selectively feathers
shadow lift on real pink midtones. It retains the existing white-speck
protection. In a sunset illustration, simulated score rises 65.62 to 67.87
(Official + vendor 68.53); selected hair, pink fabric and mauve facial
skin source-relative colour errors fall 29%, 45% and 31%, respectively.
Deep-shadow white pixels fall from 1 to 0. The sky retains more violet
than Official. These are native software simulations, not measured panel
output. No vendor LUT or private reference images are distributed.

- New reviewed SHA-256: `2ac4dbd3ec878682a66a317c822816f21bce8cae0655c6b3ad6295532872cb57`

## Low-light navy dusk recovery

When nearly the entire visible image is a dim, low-chroma blue scene,
Skipper Balanced applies a bounded correction to the existing calibrated
target before error diffusion. It steers the muted target partway toward the
calibrated blue anchor while stretching dark luminance separation and
recovering faint source relief at the preview-appropriate scale. Source
hue, brightness and spread gates protect vivid blue, red signal lights,
neutrals and other colours. The original bundled grid remains unchanged:
global navy-grid trials improved the sky but degraded earlier night
portraits, so the correction is deliberately scene-conditioned.

On a dim rural night-sky illustration, software simulation score increases
66.59 to 68.68 (Official + vendor 65.41). Mean source-relative colour error in
the navy cloud region decreases from 5.52 to 2.20, and chromatic error from
4.98 to 1.66. No paper-white dots occur in the measured deep-shadow region.
The broad scene gate keeps all 16 earlier regression rasters byte-identical; physical panel
evaluation remains separate.

## Pastel landscape calibration

The shared independent Skipper grid now has a bounded correction for
high-key blue skies, lavender hills, rose cloud highlights and muted warm
grass. It lifts the softer sky and cloud values toward the better Official
rendered appearance and reduces excess red in moderate warm midtones,
without modifying the six pigment anchors, selectors or neutral
interpolation corridor. The reproducible
`scripts/tune-skipper-pastel-landscape.py` generator uses only the preceding
reviewed independent resource, changes 15,335 target nodes (5.85%) and limits
channel changes to 20 codes.

A scene with broad pastel clouds, visible blue sky and substantial warm
grass uses the existing source-aware cool shadow recovery instead of the
blue-free wicker shadow treatment, which caused isolated olive patches in
this case. Balanced's simulated score increases 67.71 to 69.19
(Official + vendor 71.03), blue sky error relative to Official decreases
3.55 to 1.52 and source-relative grass colour error decreases 7.90 to 5.33.
The bundled LUT remains independent, and physical-panel verification is
separate. No private or third-party artwork or vendor data is distributed.

- New reviewed SHA-256: `4fb5009fb17aa5bc848c6f5303691e073eb39c8c9c914da8b8017bc71a1887fe`

## Mixed violet-blue starlight illustrations

A full-resolution, 1200 × 1600 software proof of a dark mixed violet/blue illustration with sparse warm highlights exposed olive mottling from the warm recovery and regional screen. A bounded, source-referred scene classifier now routes these scenes to the existing cool shadow recovery and skips the ordered green pass. The regular Anime preparation and six calibrated pigments remain unchanged.

| Software proof | Existing Balanced | Starlight guard | Official reference |
| --- | ---: | ---: | ---: |
| Composite score (higher is better) | 65.96 | 67.36 | 68.87 |
| Fidelity component (%) | 69.32 | 72.24 | 72.08 |
| Paper-white pixels under source luma 64 | 384 | 34 | 7 |
| Green ink dots in dark purple (source R-G > 3, B-G > 7, luma < 100) | 78635 | 48577 | 101871 |

Three bounded independent LUT trials (warm red, purple shadows, both) did not improve the composite score; the shared calibrated grid and its audit digest are unchanged. This is a renderer simulation, not a physical panel measurement.

## Golden sunlight and turquoise sky

The independent Skipper table now mildly raises green and luminance in
yellow-gold midtones and blue-green skies, which previously rendered too
orange or dark. The reproducible
`scripts/tune-skipper-golden-sky.py` correction alters 21,923 target nodes
(8.36%), at most 20 channel codes, and retains the selector grid, pigment
anchors and neutral interpolation corridor. It does not use vendor LUT
entries.

For an illustration with substantial golden tones, blue sky, olive foliage
and dim regions, use the existing cool-shadow recovery without the ordered
green screen. Other scene classifications remain unchanged. In the native
1200 × 1600 simulation, Balanced's composite score improves 66.11 → 67.27
(Official + vendor 67.72); the fidelity component improves 70.30 → 71.24
(Official 71.05). Source-relative CIELAB error in sunlit gold falls
9.95 → 8.57, dark gold 9.90 → 8.77, sky 9.72 → 8.36 and warm grey shadows
4.07 → 2.90. Paper-white dots below source luma 64 fall 265 → 6, compared
with 215 for Official. Physical-panel verification remains separate.

- New reviewed SHA-256: `a162b6d25faad34ef3bf74d35f3d920981cdb157b70f3422973e746b1ee20914`

## Deep blue underwater portraits

The independent grid lifts pale cyan highlights using a bounded smooth
green/blue correction in a high-luminance low-chroma cyan corridor
(`scripts/tune-skipper-cyan-highlights.py`). It changes 9,639 target nodes
(3.68%), at most 9 codes, preserving neutral interpolation,
selector bytes and calibrated anchors.

A scene with broad deep and medium blue, pale cyan illumination and sparse
white glints gently projects genuinely blue shadows toward a lightness-
matched mixture of the calibrated blue and black pigments. All six inks
remain available in the diffuser, and dark interiors are protected from
paper-white dots without clipping adjacent real glints. Forced two-ink
choices were rejected after inspection because the displaced colour error
could create reddish contours. The ordered green screen is off in this
scene. Another bounded five-code local cyan lift applies only here; a
stronger global correction failed the existing flat-sky streak test.

In a native 1200 × 1600 software proof, the composite score improves
62.82 → 63.35 (Official + vendor 65.16); smoothness increases 73.02 → 73.71
(Official 71.86). Source-relative CIELAB error in deep navy decreases
11.08 → 9.97, blue midtones 10.02 → 9.00 and cyan hair 7.23 → 6.61.
Competing green ink dots in dark navy fall 57,585 → 31,091; paper-white
dots under source luma 64 fall 8 → 0. Stronger desaturation was rejected
because it was less faithful to the source blue. This remains a software
proof, not a physical panel measurement.

- New reviewed SHA-256: `a438216ba7e6f15abbf52bf8a4780a51e7d814994416a5c6164eb4e02513950f`

## Spring daylight, pale mint and coastal artwork

The independently calibrated grid now uses one bounded, smooth correction
for three disjoint colour corridors: pale pink highlights, warm skin/brown
hair midtones and blue-green daylight. The reproducible
`scripts/tune-skipper-spring-daylight.py` generator changes 46,494 targets
(17.74%), at most 18 channel codes. All six pigment anchors, selector bytes
and the neutral interpolation corridor remain unchanged. It does not use
vendor LUT data.

Five source-evidence gates address common illumination/texture cases:
broad pale-mint fills, blue daylight, coastal portraits, warm-gold
daylight with foliage and pink pastel portraits. They avoid the ordered
green screen where it was introducing colour patches; the mint case
also feathers the quieter approximate diffusion kernel and reduced
ink-choice jitter only in low-chroma mint tones. Coastal midtones get a
small hue-limited turquoise correction. Cold/neutral shadow recovery
replaces warm wicker recovery in the other four cases.

Seven native 1200 × 1600 illustration proofs showed improvements in
composite score: pastel group portrait 71.47 → 72.06, pale-flower portrait
70.00 → 70.09, blue daylight dress 65.20 → 66.45, mint dress 70.57 → 71.93,
sage portrait against black 69.47 → 69.82, sunflower scene 65.91 → 67.36,
coastal portrait 66.97 → 67.78. The mint dress smoothness improves
63.22 → 66.23 (Official 64.38). Source-relative skin colour error in the
sunflower illumination decreases 10.72 → approximately 8.24; blue dress
colour error decreases 11.07 → 8.81. Strong global red/blue shift and
strong local green correction were rejected after crop inspection because
they worsened source colour or overshot teal. The calibrated table remains
independent, and physical-panel testing is separate.

- New reviewed SHA-256: `0519ff34052dec2b37b63b2ed3911c911613fc1894d9c4774a0ede82b0c4c45d`

## Fiery twilight and cool shadow accents

The independent table now lifts the orange midtone corridor while reducing
excess red, based on source-relative proof comparisons and the better
Official orange balance. The reproducible
`scripts/tune-skipper-orange-dusk.py` changes 18,580 targets (7.09%), at
most 8 codes. Calibrated pigment anchors, neutral interpolation and
selectors remain unchanged.

A narrowly gated scene with extensive orange/red illumination and violet
shadows uses the existing cool recovery rather than the ordered green
screen. Local orange/violet target lift and near-black no-white protection retain
snow/silhouette relief. The existing perceptual cyan mixture is reused
only for cyan accents, leaving other colours and the regular dual-neon
path unchanged. A stronger shared violet LUT revision was rejected when
it degraded a previous storm illustration. A stronger shared orange
revision was also rejected for degrading a golden-city test, so the
remaining correction is limited to fiery twilight scenes.

Native 1200 × 1600 simulated proof: score 62.71 → 64.09 (Official 65.42);
smoothness 72.66 → 73.34 (Official 72.70). Source-relative CIELAB errors
fall from 9.77 to 7.02 in orange sunset, 9.93 to 7.84 in violet snow, and
8.73 to 5.69 in dark violet. Green dots in violet shadows decrease
47,720 → 10,544; paper-white pixels below source luma 64 fall 32 → 4.
The cyan accent becomes more luminous, although the six physical inks
cannot reproduce the full saturated source gamut. This is a software
proof, not physical-panel measurement.

- New reviewed SHA-256: `02c8de281b1e3217f33da9d5f8ac798f4f2cfe88cecc21218ff503ea9ea3e46d`

### Warm fabric and autumn foliage refinement

The independent, reproducible `scripts/tune-skipper-warm-fabric.py`
adjusts 17,842 target grid nodes by at most six codes, preserving the
neutral corridor, corner anchors, header and ink selectors. The correction
slightly separates golden foliage and reduces the excessive green/blue
target in low-luminance warm fabric. A stronger global blue correction
was rejected because it degraded previous sky and meadow scenes.

Two scene checks run only after the previously established scene guards:
golden foliage with saturated blue water, and broad warm-neutral cloth
with sage highlights (indoors or in sunlit shadow). They select the
existing cool/neutral shadow mixer and bypass the green ordered screen;
genuine glints still remain eligible for white. The autumn water adds
the existing non-white dark-interior safeguard, without forcing a
blue/black-only mixture.

Native 1200 × 1600 simulated proof: autumn composite 67.63 → 67.89,
smoothness 75.03 → 75.42 (Official 75.40). Across seven independent
portrait samples, composite scores improve from +0.03 to +1.42.
In a measured charcoal textile region, green ink falls from 54,231
to 41,290 dots and isolated white falls from one to zero; the pattern
remains visible. Thirty previous composite scores change −0.063 to
+0.728; the wicker basket improves +0.327. The final widened sunlit
guard changes only one prior scene decision, improving it further.
Software simulation, not a physical-panel measurement.

- New reviewed SHA-256: `3eed9a71ba01cb2fd67848fa1734538c354248ca3615ba4d30c9836c56a8a2f7`

### Crimson starlight and luminous overlays

A strongly crimson overlay against dark neutral/cool space with gold
glints now selects a separate scene gate **after** existing classifiers.
It bypasses the ordered green screen, keeps cool-scene shadow recovery
and the existing dark-interior white guard, and applies the existing
cyan-only luminous mixture where its localized source mask qualifies.
A feathered source-hue mask shifts cool near-neutral shadows away from
olive, and a bounded source-luma-dependent red contrast adjustment
separates crimson shadows from lit detail without changing non-red
features. The corrections scale with user dithering strength.

The independent `scripts/tune-skipper-crimson-glow.py` updates 51,522
target nodes by at most four code values, preserving neutral nodes,
corner anchors, header and selector bytes. A more aggressive dark-blue
table correction was rejected for a previous neon scene.

Simulated native 1200 × 1600: composite 67.71 → 68.83 (Official 68.59);
smoothness 75.92 → 76.41 (Official 73.56). In source luma <40,
green dots fall 40,829 → 7,816 and paper-white falls 141 → 0.
Dark red and brighter red regions retain different luminance levels.
These are six-ink software simulations, not physical measurements.
The scene classifier changes no previous scene decisions. Across 38 previous native proofs, composite changes range −0.084 to +0.203, with basket +0.203.

- New reviewed SHA-256: `26938460034f937c2940e30f4afbe7c672a78cd88553298650ef6c7a5dc00578`

### High-key blossom landscapes

The blossom garden scene requires broad high-key pinks, gold foliage,
mint, lilac and very few dark pixels; it is evaluated after the
established scene checks. Skipper Balanced uses the normal calibrated
diffusion without the ordered green screen in this scene. Bounded
source-based lifts recover pastel color and warm reflected light.
A cool-color guard reduces the light lift in mint areas, avoiding
washed-out water and false white bands. A small saturation-gated red
contrast term retains the shapes of the crimson bridge. All corrections
scale with the dithering strength. A stronger unguarded light lift and
forced Pastel ink recipe were rejected after visual and numeric review.

The reproducible independent `scripts/tune-skipper-muted-crimson.py`
changes 11,531 target nodes by at most three values, preserving the
neutral corridor, corner anchors, selectors and header. A broader
pink/cyan/violet LUT correction was rejected because it hurt a previous
cool mirror portrait; this limited crimson correction moves the red
bridge closer to the reference while leaving the panel palette intact.

Native simulated composite 69.94 → 72.52 (Official 70.23);
smoothness 68.96 → 70.80 (Official 69.53). Block-averaged approximate
panel-range perceptual errors for pink 8.93 → 7.88, mint 6.79 → 5.99,
lilac 8.99 → 7.61, and bridge 10.39 → 9.27. The previous 39 native
proofs stay within the established regression tolerance; no prior
scene decision changes. Simulation, not physical-panel measurement.

- New reviewed SHA-256: `98befb5b8d14604874039ab790ed9a66b5f506e71d7425b199916de8ba4d32cf`

### Warm sunlit interior refinement

A source-conditioned sunlit-interior scene is selected only after all
previous scene checks. It requires substantial warm orange midtones,
dark warm browns, bright areas and saturated blue cloth. The ordered
green screen is bypassed in this scene, but the established warm-shadow
recovery remains in use. Feathered, strength-aware source masks deepen
warm brown shadows, retain blonde/gold highlights and restore saturated
blue fabric without applying the same adjustment to skin or gray ramps.

The reproducible independent `scripts/tune-skipper-sunlit-interiors.py`
adjusts 19,619 target grid nodes by at most four code values, preserving
the neutral corridor, corner anchors, header and ink selectors. A stronger
shared adjustment was rejected because it degraded the prior basket.

Native software proof: composite 67.84 → 68.62 (Official 68.33);
smoothness 73.43 → 74.65 (Official 74.39). In the warm-brown source
shadow mask, paper-white counts fall 353 → 96 and blue dots
39,745 → 15,668. The actual source-luma <40 region has no paper-white
on either Skipper result; green dots there fall 29,309 → 14,103.
The blue garment uses more blue ink and fewer green/white dots.
All 40 earlier scene classifications remain unchanged; previous composite
score differences range −0.0803 to +0.1761. This is a software proof,
not an actual panel measurement.

- New reviewed SHA-256: `3c7035d4b70e8c70a8eb9f85480707b234d480088e79084392bd7561515ea6a7`

### Backlit steel and rose-haze refinement

The backlit-armour scene gate follows the established scene checks and
requires cool mid-dark blue, rose haze, warm illuminated midtones,
and both dark and bright source areas. It uses pure serpentine
Floyd–Steinberg diffusion instead of approximate diffusion/jitter in
this scene and bypasses the ordered green screen. Feathered source
masks darken cool shadows while preserving warm highlights and
separate muted rose/violet cloud detail; shadow paper protection
preserves genuine highlights and the neutral recovery retains cool detail.

The independent `scripts/tune-skipper-steel-shadows.py` lowers 11,388
cool-shadow target grid nodes by at most two code values, preserving
neutral nodes, anchors, header and selectors. A broader four-code
correction was rejected after the meadow and cool mirror regressions.

Native proof composite 67.71 → 69.36 (Official 69.53); smoothness
70.71 → 74.46 (Official 74.56). Interior dark source pixels (luma
12–65) have 95 → 1 paper-white dots and 95,746 → 69,410 green dots;
the Official proof has 2 paper-white dots. No new pigment is assumed.
All 41 previous native composite scores remain within −0.100 to +0.523;
no earlier scene classification changes. The basket and cool mirror
were also inspected at viewing distance, with no visible shadow loss.
These are software proof measurements, not a physical panel reading.

- Reviewed SHA-256: `61f69f76d945a975c141bb3e82247c710131dcbe852363ce5ee91d26da874ae3`

### Dark forest canopy and wildflower texture refinement

The wildflower-forest scene gate requires extensive olive and green
leaves, dark blue-green canopy, deep shadows and bright highlights,
after all earlier scene gates. In this high-detail scene the ordered
green screen and flat-only jitter are bypassed, using serpentine
Floyd–Steinberg diffusion instead. Feathered source masks deepen
cool forest shadows and expand leaf tonal separation around the
midtones, preserving the blue and pink flowers and pale petals.
Dark paper protection and cool-shadow recovery keep the shade clean.

The independent `scripts/tune-skipper-forest-canopy.py` changes 3,728
dark green target grid nodes by at most four code values, with
smooth bounds preserving neutral nodes, pigment anchors, header
and selectors. It is distinct from the brighter sage correction.

Native software proof composite 64.65 → 68.79 (Official 67.79);
smoothness 70.26 → 72.43 (Official 72.73). In dark source pixels
(luma <65), white dots fall 79 → 0 and green dots 224,105 → 125,104.
The source's cool canopy hue and green leaf detail are retained rather
than turning the forest indiscriminately brown, as in the reference
proof. All 42 previous native composite scores remain within −0.081
to +0.225, and no earlier scene classification changes. The lowest
scoring prior portrait was visually inspected without loss of detail.
This is a software simulation, not a physical panel reading.

- Reviewed SHA-256: `56c74fbc4816d0ad4dc0d2e74f4ec5d0f5e358ce5a254170bdc13066e457cb7e`

### Cool sunrise and smooth blue-sky refinement

A scene with pale blue sky, violet tones, navy shadows and broad white
glints uses serpentine Floyd–Steinberg rather than approximate diffusion
or the green screen. Flat-only, source-hue-limited threshold jitter
decorrelates the vertical blue/white chains without changing the
unperturbed error residual. Feathered colour and tonal correction
deepens navy garments and separates violet midtones. Dark protection
prevents paper-white dots in deep chromatic shadows.

The shared independently calibrated LUT is deliberately unchanged:
both a cyan/violet candidate and a blue-only candidate reduced the
previous meadow proof's score. The scene-conditioned adjustment
instead modifies the mapped target only in this verified context.

Native software proof composite 68.43 → 68.97 (Official 69.27);
smoothness 68.59 → 68.83 (Official 67.36). In a flat 330×145 sky crop,
column-band RMS after Gaussian smoothing (sigma 2 horizontally,
then subtract sigma 14 trend) falls 0.931 → 0.548 (Official 0.427).
In source-luma <65 shadows, white dots fall 20 → 0 and green
dots 17,971 → 10,568. All these values relate to software proofs,
not measured physical panel output.

All 43 preceding full-resolution native raster hashes are identical.

### Solar embers and deep violet/rose refinement

A stricter subtype of the existing fire-dusk gate requires substantial
bright gold, rose midtones and navy detail in addition to fire and
violet shadows. It inherits the previous fire-dusk calibration,
then adds smoothly feathered, source-based target corrections to
deepen violet and navy shadows, preserve flame highlights and
separate pink fabric from surrounding orange. Existing mixed-
ink cyan recovery and dark protection preserve glints and detail.

A limited shared dark-violet LUT trial slightly improved this proof
but degraded the earlier meadow. The shared LUT is intentionally
unchanged, and the effective target correction remains adaptive.

Native proof composite 68.39 → 69.20 (Official 69.53); smoothness
73.66 → 74.21 (Official 73.28). In the source-luma <65 region,
paper-white dots fall 2 → 0, green dots 16,560 → 9,288, and blue
dots 201,931 → 147,046. In the source's brighter gold mask, yellow
pigment increases 107,514 → 114,641 while the red coverage falls
67,576 → 56,300. These are software proof measurements, not a
physical panel reading.

All 44 preceding full-resolution native raster hashes are identical.

### High-key snow watercolor texture recovery

The snow-watercolor scene gate requires broad muted blue, near-neutral
paper, pale warm sunlight and very little darkness. It bypasses
Anime preparation for this texture-heavy scene, using standard
preparation and serpentine Floyd–Steinberg without the green screen.
The feathered source-based blue target correction restores cold
shadows and preserves the yellow sun. A bounded local luminance
residual from the original four-neighbour samples recovers small
brush and paper texture rather than merely adding random noise.
The shared independently calibrated LUT is unchanged.

Native proof composite 71.24 → 71.97 (Official 71.69); smoothness
72.96 → 72.09 (Official 71.94), reflecting the intentional recovery of
source texture. In a 400×250 sky crop, local luminance-detail RMS
(Gaussian sigma 2 minus sigma 15) is 3.318 in the source, 1.487 in
the old proof, 3.114 in the corrected proof and 2.896 in Official.
Dark source luma <65 contains 116 → 7 white dots. Warm chromatic
dark shadows use 1,535 → 915 blue dots, while cold shadow blue
coverage is retained. Blue-snow green dots fall 161,944 → 105,019.
These are software proof measurements, not physical panel readings.

All 45 preceding full-resolution native raster hashes are identical.

### Rainy hydrangea violet/cyan mixture refinement

A new gated scene requires substantial saturated cyan foliage, navy
shadows, violet petals and pale pink highlights. Separate smooth
source-referred target masks protect navy shadows and rebalance
violet and cyan without globally changing the independently
calibrated table. The existing calibrated cyan-only mixture is
reused; a bounded violet-only variant of Neon Fidelity is applied
to blue-led violet petals, with an additional luminance gate
that avoids introducing paper-white dots in deep shadows.
The ordinary Neon modes still use their original confidence mask.

A full-scene violet correction made pale pinks too gray and reduced
the composite score; the narrow, 40% mixed-violet correction was
the better compromise. Native proof composite64.29 → 65.76
(Official65.74); smoothness69.67 → 69.55 (Official69.54).
In source-luma <65 shadows, white dots fall 47 → 0, green dots
27,269 → 18,677. Approximate block-average CIELAB hue errors,
using 16×16 source and proof RGB averages with source L remapped
to the panel range and 0.7 chroma scaling, are violet 24.0° → 13.0°
(Official19.4°), pink 25.7° → 17.2° (Official27.4°), and cyan
23.3° → 9.8° (Official14.1°). Spectra 6 still has a limited gamut;
these are software estimates rather than measured panel output.

The shared independent LUT is unchanged because this adaptive
per-pixel mixture improves hue alignment while keeping prior
proofs intact.

All 46 preceding full-resolution native raster hashes are identical.

### Muted violet and steel armour

For scenes dominated by soft violet, neutral steel and subdued warm
skin, the flat green screen can create olive patches, while the ordinary
hybrid can flatten the contrast. A separate source-hue scene gate preserves
the earlier blue, warm, pastel and strongly saturated scene paths.
Use serpentine Floyd–Steinberg throughout this particular scene, disable
flat jitter and green screening, and apply a feathered local correction
to midtone depth, violet and steel-blue chroma and excess skin red.
Keep near-dark non-highlight pixels eligible for non-white shadow ink.

On the 1200 × 1600 software panel proof, the composite improved
69.01 → 70.26 (Official with vendor calibration 72.05), and smoothness
68.75 → 69.73 (Official 70.58). Deep-area paper-white dots fell
101 → 0. Across the entire image, green dots fell 202,076 → 142,585.
The shared independent LUT remains unchanged; the source-conditioned
correction avoids modifying unrelated colours. The reference retains a
higher composite score, so this is an incremental improvement rather
than a claim to reproduce all of its hues. These are simulated results.

### Cel landscapes with strong green fields

A broad blue sky, lime-green fields, darker trees and large pale clouds
activate a dedicated cell-landscape guard after existing scene rules.
Native comparison showed the pure calibrated serpentine Floyd–Steinberg
path was substantially smoother here than the general hybrid. Preserve
it throughout this scene, using a small source-dependent red/blue opponent
jitter in uninterrupted green field interiors only. The diffusion residual
remains unperturbed. A feathered local target correction adds yellow-green
contrast where the source has bright lime rather than dark forest green.

The independent LUT and its selectors remain unchanged. Source-referred
colour comparisons selected the moderate 36-code local target correction;
stronger yellow corrections scored slightly higher globally but shifted
the field's apparent hue too far toward yellow. Reordering already
diffused dots in 2×2, 4×4 or 8×8 blocks kept pigment counts but increased
grain, so it was rejected.

Native 1200 × 1600 panel simulation: composite 64.24 → 66.88
(Official/vendor 65.09; Official/Skipper 65.95), smoothness 72.41 → 76.36
(Official/vendor 72.89; Official/Skipper 76.74). The mean field RGB
CIELAB hue error is approximately 7.9° → 2.7° (Official/vendor 7.0°).
In selected flat patches, four-pixel integrated luma residual RMS falls
5.70 → 4.23 for grass and 5.55 → 3.49 for cloud shadows. Cloud-column
band RMS 0.85 → 0.68, versus 3.76 for Official/Skipper. No paper-white
dots were introduced in source luminance <64 shadows. These are
software proof estimates, not physical panel measurements.

### Sunlit sandstone and peach cloud scenes

High-key warm stone and peach clouds over blue sky require separate
handling of cool teal and mauve shadows. The source-referred gate
requires substantial cyan sky, warm highlights and orange/mauve hues,
with few very dark pixels; existing scene guards take precedence.
Use the Standard preparation profile to preserve painterly texture,
skip the flat regional screen, and apply a feathered local target
correction for warm highlights, mauve midtones and blue/teal shadows.
The teal correction fades out before the bright sky to protect it.
No vendor entries or shared LUT changes are used.

Native 1200 × 1600 simulation: composite 68.45 → 69.24
(Official/vendor 69.37); smoothness 67.50 → 67.60
(Official/vendor 68.60). Deep shadow paper-white dots 9 → 0.
Approximate mean-region CIELAB hue error: cyan sky 10.2° → 6.2°,
mauve 20.9° → 10.1°, teal 23.5° → 3.8°, deep shadow 10.4° → 3.5°.
The higher composite score of the vendor reference is acknowledged.
Strong global adjustments, broad fraction blending and several wider
diffusion kernels were rejected because they lost texture or color
accuracy. Software estimates are not physical panel measurements.

### Spectral violet and cyan fantasy lighting

A heavily blue-violet composition with cyan accents and light trails,
but without the predominantly dark neon or pastel signature, activates
a final source-scene guard. Keep the ordinary hybrid's detail-sensitive
diffusion while bypassing its flat regional screen. Feather a deeper
midtone correction away from warm skin, separate violet and cyan
opponents, and locally lift warm highlights and bright glints.
The previously validated cyan-only and narrow violet fraction passes
are reused for local pigment selection. Deep shadow paper protection
remains active.

Native 1200 × 1600 simulation: composite 65.64 → 67.28
(Official/vendor 67.42), smoothness 72.41 → 74.61
(Official/vendor 73.12). Mean-region hue error violet 18.5° → 4.0°,
cyan 11.3° → 4.3°, deep shadows 14.6° → 8.8°,
skin 2.1° → 0.5°. Deep-area paper dots 130 → 0 and overall green
pigments 183,137 → 93,900. The reference retains a narrowly higher
composite score but is less accurate for these sampled spectral hues.
Strong overall darkening or larger highlight shifts lost contrast;
the selected bounded correction retains highlights and dark detail.
The shared LUT and all pigment selectors remain unchanged.
These are simulated six-ink proofs, not physical measurements.

### Golden daylight and charcoal fabric portraits

A high-key portrait with broad charcoal clothing or hair beside a gold
coat and warm skin activates a narrowly scoped final scene gate.
The existing Standard preparation preserves contour and soft shading;
use calibrated serpentine Floyd–Steinberg with no regional green screen
and no generic shadow lift in this scene. A separate source-referred
charcoal pass estimates a physically plausible non-paper mixture of
black, red, green and blue using the app's existing preview anchors.
The source lightness drives a gentle tone response and bounded
source-neighbour relief so fabric folds and hair highlights remain
distinct. Penalize adjacent cool specks only at selection, then diffuse
the unperturbed pigment-fraction residual. Feather the mask across
lightness and chroma; protect genuine glints, but do not introduce
paper-white into deep charcoal interiors. Warm gold and blush target
corrections remain independently feathered.

Native simulated 1200 × 1600 comparison: composite 69.63 → 72.06
(Official/vendor 71.21), smoothness 64.14 → 66.68 (Official/vendor 66.62).
Deep-region white dots 25 → 0; blue dots 130,020 → 78,948 and green
100,022 → 63,094. In sampled near-neutral hair and uniform regions,
the simulated CIELAB lightness falls from 40.0 → 34.1 and 38.5 → 32.0
respectively, while keeping chroma approximately 1.1 and 1.0 instead
of the vendor's warmer 4.5 and 3.5. Face hue error 4.3° → 0.2°.
Stronger relief or adjacent-ink penalties reduced smoothness, so use
the bounded compromise. No bundled LUT, selector or vendor entries
were changed. This remains a software proof, not a physical color
measurement.

## Luminous violet textiles and cyan trails

Skipper Balanced keeps the familiar six inks for mixed mid-key scenes
with luminous violet and cyan, warm skin, dark violet hair and blue
shadows. The local source-referred opponent mixture uses the independent
paper-preview red/blue and green/blue anchors; black and paper preserve
tonal variation. Fractional serpentine diffusion feathers into ordinary
calibrated diffusion. Cool shadows retain black and colour instead of
white points, while fine garment lines and warm facial regions keep
their calibrated edge and ink treatment. No new profile or vendor LUT
entries are added.

The software simulation of a festival portrait improved composite
fidelity from 64.77 to 67.11 (Official + vendor 64.99) and smoothness
from 67.40 to 68.60 (Official 67.36). The selected violet textile, pink
light and cyan light hue errors fell from 25.7°, 52.1° and 33.0° to
1.6°, 2.4° and 7.2° respectively; deep paper-white dots fell from 16 to
zero. The six-ink gamut still cannot reproduce emissive magenta or cyan
at their original saturation. Values describe simulated ink patterns,
not physical panel readings.

Classifier sampling now stratifies horizontal and vertical subpixel
phases with the same sample count. A narrow spectral-violet confidence
margin prevents the previous near-threshold false trigger. Positive and
negative synthetic fixtures cover five image sizes, both orientations
and four cyclic shifts. The independent LUT remains unchanged.

## Warm ivory paper art

For illustrations with a dominant light ivory field and smaller warm
figures and deep cool details, Balanced uses standard preparation,
normal calibrated hybrid diffusion for the illustration, a feathered
shadow/teal target correction, and a local yellow/paper fractional
serpentine diffusion on pale ivory interiors. This prevents competing
blue, green or black ink in the broad warm paper without changing the
underlying scene or pigment selectors. The mask fades into fine edges
and genuine highlights; the independent LUT is unchanged.

On a watercolor key-art simulation, composite fidelity increased from
71.54 to 74.54 (Official + vendor 73.05), smoothness from 72.98 to
77.58 (Official + vendor 74.79), and deep paper-white dots from 70 to
zero. In the selected ivory mask, unwanted blue dots fell from 51,774
to 651 and green dots from 12,528 to 333; mean lightness L* rose from
83.3 to 87.0 (Official 83.7), and the cyan/teal hue error fell from
38.1° to 0.5° (Official 45.4°). These are native 1200 × 1600 simulated
paper results, not physical measurements.

## Mixed daylight and blue-lit shadows

A source gate identifies images containing both bright neutral surfaces
and green foliage, a broad low-light blue region, and warm wood. Balanced
retains Anime preparation, applies calibrated serpentine error diffusion,
feathers independent target corrections by source hue and luminance,
then uses a local navy/cyan fractional ink pass. Deep blue uses black,
red and blue fractions with conservative source-neighbour relief rather
than paper-white; cyan light uses green/blue fractions plus paper and
black to preserve hue and lightness. The masks follow the local source
rather than a fixed image position or a global nighttime treatment.
The shared independent LUT is unchanged.

On a day/night room simulation, composite fidelity rose from 66.76 to
69.26 (Official + vendor 67.85), smoothness from 70.93 to 75.39
(Official 71.02), and deep white dots fell from two to zero. The daylight
green hue error fell from 9.7° to 5.2° and the illuminated window from
10.2° to 2.2° (Official 5.9° and 0.6°); deep blue-gray hue error fell
from 16.4° to 0.1° and unwanted deep green dots from 83,466 to 8,340.
Intended blue detail remains visible: original saturated blue still
exceeds the six-ink gamut. These are native software simulations, not
physical panel measurements.

## Crimson winter fabric, warm blush and neutral folds

A source gate distinguishes scenes containing crimson clothing, warm
backgrounds, pale violet/pink and broad dark neutral fabric. Balanced
keeps Anime preparation, uses calibrated serpentine diffusion with
source-local shadow and highlight control, and bypasses the broad green
screen and generic shadow lift for this route. This prevents muddy
olive patches while retaining the red fabric recipe. A feathered
violet fraction restores hair hue and a bounded light-warm blush
adjustment preserves facial contrast; the final shadow guard prevents
paper-white from returning after the fractional pass. The shared
independent Skipper LUT is unchanged.

In a winter portrait simulation, composite fidelity rose from 69.17
to 70.98 (Official + vendor 69.87), smoothness from 70.42 to 72.65
(Official 70.00), and deep paper-white dots fell from 35 to zero.
The selected skirt hue error fell from 45.5° to 0.2° (Official 17.1°);
green dots in that mask fell from 47,785 to 16,761 and mean L* from
29.8 to 25.1 (source 17.1, Official 28.5). Hair hue error fell from
24.0° to 12.0° (Official 20.6°), skin hue from 10.0° to 6.1°, and
skin/blush separation retained source-like contrast (sampled ΔE 18.95
vs source 18.58, old 18.73, Official 19.19). The sweater retains red
hue accuracy (3.5° vs Official 6.7°). These are native simulated ink
patterns, not physical panel measurements.

### Mixed blue sky and pink costume illustration

A mixed sky, violet, pink, warm skin and dark navy distribution selects
the Sky Crew route. Standard preparation and calibrated serpentine
diffusion preserve gentle gradients. Source-local blue lightness and
chroma, violet, skin and highlight adjustments restore separation while
an independently constructed violet fractional mixture avoids applying
the cyan fraction to genuine blue sky. The final shadow guard excludes
paper white from protected dark interiors. The independent LUT is
unchanged.

For a complex promotional illustration, composite fidelity improved from
68.18 to 71.15 (Official + vendor 69.59), smoothness from 72.08 to 73.56
(Official 71.62), and measured deep white dots from 135 to zero. Mean
blue-character skin L* rose from 59.6 to 66.2 (source 66.0, Official 58.8),
sky L* 51.8 to 56.3 (source 57.4), and pink hair hue error 20.1° to
12.4° (Official 21.2°). Deep green dots fell from 63,908 to 20,244 in
the region mask. Six-ink gamut limits still reduce blue/pink saturation.
These are native simulated ink patterns, not physical measurements.

### Cool-sage portrait family

The optional local pigment recipe is selected from broad source colour and
luminance populations: muted sage, cool low-chroma green, dark blue, skin-like
warm/pink midtones and highlights. It is not a file, crop, character or
composition detector. Already-specialized non-portrait scenes and a manual
table-brightness override retain their existing routes. Inside a qualifying
portrait a continuous saturation/lightness/chroma mask limits the correction
to muted sage and adjacent cool greens; vivid mint, skin and neutral grays
are not remapped. A feathered independent black/paper/blue/green fractional
mixture uses a luma-weighted serpentine diffusion to avoid yellow/red
mottling. Bright chromatic sage receives a modest source-local lightness
compensation. The warm, bright, low-chroma transition is blended toward the
original calibrated result, while moderately chromatic sage can use the full
fractional mixture to eliminate clustered ink speckles. The independent LUT grid is unchanged; this
source-local mapping preserves the existing shared calibration.

The same recipe improved three distinct native simulated illustrations
(vanity mirror under cool light, an amber-lit portrait, and a separately
sourced cel illustration with mint/sage hair). Composite fidelity:
68.84 → 69.82, 68.93 → 69.14, and 67.16 → 69.17 respectively
(Official + vendor 69.16, 68.73, 68.54). Smoothness: 68.99 → 71.11,
69.79 → 70.50, 65.59 → 67.76. In the sampled muted-hair regions, mean
Lab error fell 4.54 → 0.97, 3.39 → 1.64, and 4.55 → 3.33. The warm
ink counts fell 29,017 → 2,157, 46,929 → 894, and 8,545 → 780;
small-scale local luma variation fell 8.65 → 6.37, 5.51 → 5.07,
and 8.89 → 5.22. Official remains smoother in some cases, but its
sage hue is less faithful to the source. Flat mint hair, neutral gray
hair and a gray-haired portrait with vivid green highlights are
negative controls; their existing output is preserved. All metrics are
software simulations of the panel palette, not physical panel readings.

### Cool starfield and dark cyan cloud family

A broad source palette gate requires dark regions, substantial cool teal
cloud/midtone colour, luminous cyan and limited warm hues. It runs after
established scene rules, so existing underwater, pure navy and warm dusk
recipes are retained. It is a colour/luminance distribution test rather
than an illustration or composition identifier. In qualifying scenes the
existing Anime preparation feeds calibrated serpentine diffusion without
the broad ordered green screen or generic shadow lift. An independent
source-referred black/paper/blue/green fractional mixture uses the relative
cool chroma and a bounded, precomputed luminance curve. Deep dark pixels
do not receive paper from the mixture; the existing final shadow guard
protects dark interiors but preserves source glints. The LUT grid itself
remains unchanged.

Three independent native simulated illustrations showed improvements:
starry skyline 62.52 → 68.28 (Official + vendor 64.08), aurora over water
67.93 → 70.36 (Official 68.38), moonlit seascape 59.66 → 63.90
(Official 61.36). Smoothness improved 75.62 → 80.09, 66.20 → 70.46 and
74.12 → 74.99 respectively. In the sampled cool cloud masks, hue error
fell 49.9° → 1.1°, 47.6° → 2.6° and 18.5° → 16.8°. Bright source
glint samples retained white ink within a two-pixel neighbourhood at
99.9%, 98.6%, and 99.9% respectively (baseline 99.8%, 96.8%, 99.7%).
Measured deep white dots in each image were zero after correction.
Warm twilight and a previous calibrated underwater scene are unchanged.
Highly saturated blue/cyan remains outside the six-pigment gamut;
additional cyan darkening reduced whole-image fidelity on the aurora
and seascape and was rejected. These figures are simulated palette
comparisons rather than physical measurements.

### Warm-lit olive-sage portraits

The cool-sage fractional recipe is deliberately not forced on portraits
whose sage is warmer than their cool blue-green content. A second
source-color family test recognizes substantial muted sage with warm skin
and dark/bright tonal populations, or smaller sage regions alongside a
broad genuinely deep green garment. It excludes the existing cool family
and retains specialized scene and manual brightness protections. Within
the same continuous sage mask, the independent calibrated target is
adjusted by small, bounded green, lightness and warm-yellow components
before diffusion. Local jitter, approximate kernel contribution and the
ordered green screen are reduced there. This is a reversible source-local
mapping, not a new global LUT grid or any vendor entries.

The source-based dark garment mask is limited to genuinely deep
low-chroma green rather than all shadows. It feathers a black/green
fraction with source-dependent density to retain relief; midtones,
blue textiles and skin keep the existing mapping. An isolated-paper
guard includes image borders, without suppressing adjacent genuine
bright glints.

On two new warm-lit portraits, masked hair Lab error fell 2.77 → 0.62
and 2.24 → 0.42 (Official + vendor 7.77 and 6.73). Local small-scale
luma variation remained close to before (4.48 → 4.50, 5.09 → 5.27;
Official 4.71 and 5.49). The second portrait's measured deep paper
dots fell 91 → 7; dark green blue dots fell 5,498 → 981 and its
dark-region Lab error 13.81 → 9.23 (Official 12.49). A previously
improved cool-sage lounge portrait remains unchanged. Three other
warm-lit portraits also improve composite fidelity: 69.79 → 70.03,
70.84 → 71.16 and 71.33 → 71.59. Existing red fabric and skin region
errors stay within the previous range. The correction uses no source
identifiers, composition or file-specific positions; synthetic family
and negative fixtures plus the native corpus protect previous results.
This is simulated panel output, not a physical measurement.

### Cool lavender and wisteria

Blue-violet midtones and pale lavender can be rendered noticeably too
red by the shared Skipper mapping. The new family gate requires
substantial blue-dominant violet, bright pale lavender and a material
highlight population; rose-dominant violet retains the existing route.
It is evaluated after the established scene families, using the same
phase-stratified source sampling. This recognizes a color/luminance
family, not an image identity, object or location.

Within the family, the calibrated target moves slightly from red
toward blue and green on a feathered blue-violet mask, with the
strongest correction on midtones and a smaller one on light lavender.
Ordinary Anime preparation is retained, as are source white/black
endpoints. A bounded highlight lift and shadow compression keep
separation without paper specks. Calibrated serpentine Floyd–Steinberg
replaces the approximate blend; the regional green screen and
generic warm shadow lift are disabled for this cool family.
Direct red/blue fractional rescreening was rejected because it
increased grain and reduced fidelity.

Three independent full-resolution simulations (wisteria portrait,
wisteria tree and purple-haired portrait) improve composite fidelity
62.58 → 63.15, 69.26 → 70.07 and 72.40 → 73.32, against
Official + vendor 63.46, 68.79 and 72.90. Smoothness improves
73.01 → 73.12, 72.28 → 72.68 and 70.39 → 71.20; measured deep
paper dots fall from 8, 4 and 76 to zero. Source-mask mid-violet hue
error falls 29° → 12°, 27° → 9° and 16° → 1°. The six-pigment panel
still cannot reproduce the original saturated violets; these are
simulated paper-palette comparisons, not physical measurements.
Two independent rose-heavy controls retain their established routes.

### Firelight and gold vignettes

A warm/cool chiaroscuro family combines substantial orange fire, teal,
deep neutral shadows, light neutral accents and bright golden highlights.
The gold population separates these illustrations from ordinary night
portraits, so existing night and sage families keep their routes.
The phase-stratified palette gate is evaluated after established families,
with no image identity, location or object-specific conditions.

The independent calibrated target deepens dark tones by a bounded
source-luminance correction, lifts the luminous highlights and
uses a feathered cyan/teal opponent correction. Ordinary Anime
preparation and the calibrated serpentine Floyd–Steinberg residual are
retained. The broad green screen and generic warm shadow lift are
disabled; the protected-shadow paper guard remains active. A separate
red bias was tested, then removed: it increased skin error, while the
unmodified warm hue had better fidelity on all three independent
illustrations. No vendor LUT entries are used.

Three independent native simulated illustrations improve composite
fidelity 72.81 → 75.39, 70.07 → 71.82 and 69.96 → 73.33
(Official + vendor 74.34, 70.93 and 71.41). Smoothness rises
78.42 → 79.99, 71.06 → 73.15 and 67.27 → 69.92.
Deep paper dots fall from 115, 12 and 1 to 1, 0 and 0.
In the near-neutral deep-shadow mask, Lab error falls
12.66 → 7.95, 11.62 → 7.13 and 15.03 → 8.55.
Masked warm skin error is 4.26, 4.37 and 4.57,
versus Official + vendor 7.83, 7.33 and 7.58. Two independent
controls that lack the full palette family retain their existing
routes. These are simulated paper-palette comparisons, not
physical measurements.

### Olive hair, lilac lights and charcoal fabric

An additional mixed-light portrait family covers muted olive-yellow
hair and lilac/gray clothing with substantial genuinely neutral
charcoal shadows and warm highlights. Unlike the more green/blue
sage family, the olive mask allows red and green to be close
rather than requiring green to be the dominant channel. The gate
requires sufficient dark neutral material and excludes broad deep
brown; this preserves the earlier wicker/basket and warm fabric
routes. Existing scene priorities are kept, and no position, image
identity, or object label is used.

Ordinary Anime preparation remains active. A source-local feathered
shadow correction deepens gray, navy and charcoal fabric without
forcing them into a warm brown ink mixture. A bounded lightness
correction lifts muted olive regions, pale lilac light and warm skin
independently. Pure calibrated serpentine Floyd–Steinberg is used
instead of the approximate blend and broad green screen; the generic
warm shadow lift is omitted and the protected-shadow paper guard
remains active. A stronger depth correction was rejected because
it reduced composite fidelity, and the lightness correction was
selected using varied warm and cool lighting.

Nine supplied portraits independently composed in daytime and
nighttime settings improve overall average composite fidelity and
smoothness, with zero measured paper-white dots in source deep
shadows. Across their source masks, mean Lab error for olive hair
falls 5.57 → 2.91 (Official + vendor 7.96), charcoal 12.09 → 6.16
(Official 11.44), skin 6.88 → 5.22 (Official 9.72), lilac
5.90 → 4.81 (Official 8.23), and warm blush 6.63 → 5.44
(Official 8.85). Masked fine-scale charcoal luma grain falls
2.75 → 1.87 (Official 2.67). Four independent illustrations lacking
the full palette combination retain their prior routes; earlier
basket and night portrait controls also retain theirs. Results are
simulated paper-palette comparisons rather than physical panel
measurements.

### Amber portraits and burgundy textiles

Warm indoor portrait illustrations with substantial reddish-brown
midtones, dark neutral charcoal and warm highlights require a cooler
shadow policy than the generic warm shadow lift. A broad palette gate
also requires little cool and olive material, preserving the existing
sage, night, winter and olive-charcoal families. All tests are based
on sampled source colors and local luminance, never on image identity
or composition positions.

The calibrated target darkens neutral charcoal, gently deepens warm
brown midtones and separately lifts golden, pale lilac and natural skin
highlights. Pure calibrated serpentine Floyd–Steinberg replaces the
approximate blend and broad green screen; the generic warm shadow lift
is disabled and the protected-shadow paper guard remains active. A
phase-stratified high-key neutral statistic continuously reduces the
shadow compression and wine re-screening for predominantly pale
illustrations, preserving delicate red accents and shadow detail.

Burgundy is outside the Spectra 6 pigment gamut. A bounded
source-referred red/black/blue fraction preserves the wine color's
opponent hue, with very little blue and no white in deep shadows.
The dark transition retains part of the calibrated residual so that
deep velvet does not become a flat black patch. Tests of pure red/black
mixtures, stronger shadow depth, red hue shifts and different gold
corrections were rejected in favor of this family-wide balance.

Seven private supplied illustrations across different characters and
warm-light compositions improve average simulated fidelity from
70.38 to 72.85 (Official + vendor 71.52) and average smoothness from
68.49 to 71.85 (Official 69.61). All seven individual scores improve
and exceed Official + vendor, and measured deep-shadow paper dots
fall from 84 to zero. In three particularly wine-heavy scenes masked
wine Lab errors improve 18.02 → 13.50, 19.15 → 8.27 and
17.74 → 10.10. These are simulated paper-palette comparisons,
not physical panel measurements. No private illustrations or vendor
LUT entries are included in the implementation.

### Cool night scenes with warm local illumination

A low-key illustration with dominant navy shadows, warm red/brown
material and golden illumination benefits from a more restrained
near-black target. The phase-stratified palette gate requires broad
low-luminance and navy populations, sufficient warm and gold colors,
and little bright or green content. Existing specialized scene routes
have priority. The local correction moves cool dark targets halfway
toward the independently calibrated black ink, with a continuous
luminance and hue mask; it avoids indiscriminate blue suppression.
Separate bounded red-shadow depth and gold-highlight lift retain
texture and warm light. Ordinary calibrated serpentine diffusion
replaces the approximate blend and green screen in this family;
protected dark regions retain the paper guard.

Three independently composed illustrations (lantern-lit autumn
interior, forest campfire, and fireworks against a navy sky) improve
simulated fidelity and smoothness relative to their prior Balanced
renders, with deep-shadow paper dots reduced from 13 to zero.
The initial three-image mean fidelity improves 66.48 to 67.16
(Official + vendor 66.20); mean smoothness improves 72.69 to 73.94
(Official 72.92). A prior dusk scene additionally improves fidelity
68.64 to 68.70 and smoothness 69.93 to 71.58, while a neutral
gold-lit scene without navy shadows remains on the previous route.
This correction is based on source color distribution, never file
identity. The panel previews are simulations, not physical measurements.

### Pale silver portraits and warm-gold shadows

The existing lavender and amber correction routes also work on
illustrations with different compositions, provided their source
palette exhibits the appropriate materials. A broad silver-portrait
gate requires pale cool silver, warm skin, a substantial dark
neutral population and little saturated green. It reuses the
lavender route without introducing a separate profile or changing
its earlier behavior. A second gate covers low-key golden-brown
material with charcoal and cool navy shadows; it reuses the amber
route before the more general cool-night route. The complementary
navy area must be less than 30%: navy-dominant lantern landscapes
retain their own shadow policy. A gold-only dark scene without navy
likewise retains its earlier route.

The warm-gold subtype recovers reflective charcoal seams using a
bounded luminance and low-chroma mask, with additional recovery at
local luminance transitions. This reduces the deep-shadow correction
only where source relief permits and leaves the deepest black floor
intact. The earlier amber recipes outside this scene family remain
unchanged. A synthetic dark-fabric seam regression verifies greater
local contrast, stable near-black luminance and no white paper.

Across seven newly supplied illustrations, all improve simulated
fidelity; six improve smoothness and one trades a little smoothness
for visibly stronger reflective seams. Mean simulated fidelity
improves 69.72 → 70.71 (Official + vendor 69.40), smoothness
69.63 → 70.61 (Official 68.87), and deep paper-white pixels
177 → 4 (Official 17). Three independently
drawn silver/neutral illustrations likewise improve fidelity and
smoothness; a warm-lit negative control remains unchanged. No new
profile or image-specific identifier is introduced.

The most difficult silver-and-burgundy composition retains a
higher overall Official score, but the new route improves its
blurred simulated paper-palette Lab error from 11.10 to 10.55
(Official 11.53) and eliminates 139 deep-shadow paper dots.
These are simulations, not physical panel measurements.

The follow-up improves the three glossy fabric swatches' local
95th-to-5th-percentile luminance contrast from 12.07/9.16/16.57
in the initial amber routing to 22.07/17.83/23.18. Their simulated
edge correlation improves to 0.979/0.983/0.976, with no paper-white
pixels in the dark swatches. These results prioritize fine material
detail rather than artificially maximizing a global smoothness score.

### Backlit forest, moss and mist

A low-key forest palette with substantial neutral dark material,
green/teal foliage and limited warm, navy or bright content
benefits from the existing mixed-light route. This fallback
classification is evaluated only after the established specialist
routes. It retains the local low-key target corrections and
fractional shadow ink treatment, without the broad green screen.
No new LUT entries, profile or file-specific heuristics are needed.

Across five independently drawn waterfall, forest, moss, ruin and
rain illustrations, mean simulated fidelity improves 65.23 to
69.72 (Official + vendor 67.95); smoothness improves 68.20 to
75.92 (Official 71.29). Dark-paper specks fall from 170 to 3
(Official 43). Mean blurred paper-palette Lab error improves
11.75 to 8.18 (Official 12.72). In the waterfall illustration,
the dark-rock error drops 14.99 to 9.11, neutral mist 8.44 to
2.98 and red bridge 13.28 to 7.29, while retaining green foliage.

Existing green, sage, ocean and dusk routes retain priority.
The previews and metrics are simulations, not physical measurements.

### Violet daylight and cool fabric

Mixed daylight can combine pale neutral fabric, blue-violet
midtones and green foliage without fitting the existing pastel
sage or lavender classes. A late palette fallback (also a
conditional refinement of the pale sage case) selects the existing
cool spectral diffusion when both violet and green families are
substantial. A bounded local warm-pink target restores the blush
component after the daylight lift while neutral and blue pixels
keep the original mapping. Dark scenes, red-dominated portraits
and very high-key cases retain their earlier routes.

On two independently composed all-ages illustrations, simulated
Skipper Balanced fidelity improves 67.31 to 69.62 and 70.13 to
71.56; smoothness improves 67.47 to 72.68 and 71.43 to 72.83.
The blurred paper-palette Lab error falls 12.23 to 10.36 and
9.10 to 7.83. Flat-region coarse residual drops 2.13 to 1.75
and 2.24 to 2.20; Official remains finer on this specific
coarse-residual measure (1.44 and 1.86). Deep-shadow paper-white
pixels fall from 158 to zero. On the violet portrait, the source
blush versus pale skin a* difference is 7.87; the new mix retains
7.18 compared with 4.31 without the local warm-pink compensation.
These results are native simulations, not physical panel measurements.

### Neutral violet, pale-blue fabric and dark crimson

Four complementary palette families extend the established fine
diffusion routes: (1) neutral ink/fabric with violet midtones and
pale areas, (2) pale-blue/violet material with restrained warm
accents, (3) pale warm rose and violet midtones, and (4) deep
crimson illumination amid neutral black material. Specific earlier
routes retain precedence except guarded refinements of the lavender
and rose cases. The existing diffuse ink routes avoid broad green
screening while preserving shadow separation.

Across ten independently composed portrait illustrations (one
also checked in the alternate frame orientation) and a separate
red-light control, average simulated fidelity improves 69.30 to
73.00 (Official + vendor 70.14); smoothness improves 67.19 to
71.15 (Official 67.75). Deep-shadow paper-white pixels fall
from 663 to 2. Other dark saturated red palettes remain unchanged.
These are native simulations, not physical panel measurements;
some pale areas still show more coarse residual than Official.

### Nighttime skin illumination and violet shadow separation

Separate deeply violet shadows, vivid violet midtones, muted cyan
light, and mixtures of warm material with blue/cyan ambience.
The shadow-relief route uses a bounded local luminance slope and
four-neighbour detail term; pure black, bright glints and strongly
chromatic pixels are protected. For vivid violet, a four-pigment
projection into the existing estimated reflective paper palette
uses a feathered local mask and serpentine pigment-fraction
diffusion, retaining the protected-dark white-ink exclusion.
The cyan route modestly raises muted intermediate tones rather
than neutralizing or warming a deliberately colored light.

In twelve changed render cases, mean simulated fidelity improves
67.07 to 69.02 (Official + vendor 67.66), and mean smoothness
69.84 to 71.48 (Official 68.68); deep-shadow paper-white 56 to
zero. The two cyan examples gain face/arm accuracy and lower coarse
residual, with a small change in the aggregate smoothness metric.
The violet fireworks face and arm Lab errors fall 15.44 to 14.06
and 11.59 to 10.33 (Official 14.97 and 12.82). In a dark throne
illustration, shadow luminance contrast retention increases from
0.54 to 0.70 in the chair, and 0.57 to 0.69 in the dress. These
are simulated results using estimated paper anchors, not physical
panel measurements; Spectra 6 cannot reproduce the full violet
chroma of an emissive display.

### Warm pastel highlights and red-rimmed charcoal

Use the spectral gold target for predominantly warm high-key pink
material and for pale blue textiles with substantial warm chroma.
Use the rose target for subdued rose/violet lighting with warm
intermediate colors. Keep nearly neutral pale-blue embroidery on
its existing path where it preserves superior fine textile relief.

In dark red-rim lighting, use the existing lavender-bloom
diffusion for violet-filled shadows or warm-lit charcoal. A
substantial red population, low paper brightness, actual dark
luminance, and either violet shadow or muted warm material are
required. The green-lit control retains its prior route. No
image identifiers, semantic masks or fixed coordinates are used.

In ten changed native simulations (seven supplied illustrations,
three independent controls), mean fidelity increases 69.10 to
71.62 (Official + vendor 69.19), smoothness 69.40 to 72.12
(Official 69.10), and deep-shadow paper-white 171 to zero.
On the red-rimmed jacket, dark-neutral source-referred Lab error
falls 17.32 to 15.57 (Official 18.43), coarse residual 3.90 to
3.60 (Official 3.82), and local luminance contrast retention
0.62 to 0.64. A dark sleeve under rose light improves Lab
15.05 to 7.45 and contrast 0.62 to 0.80. Blue fabric folds
improve Lab 9.14 to 5.37 and contrast 0.80 to 0.96.
The other three unique user illustrations remain byte-identical.
Values are simulated on estimated reflective palette anchors,
not physical display measurements.

### Luminous cyan and azure material

For otherwise unclassified light scenes with a large cyan/azure
population and little dark pigment or saturated red, use calibrated
mixed-pigment diffusion instead of the default green screen. Pale
neutral material with cyan is routed through the rose-light target
to retain subtle skin and paper luminance. Chromatic water, flowers
and strongly rose/cyan high-key illumination retain the independent
teal target. Existing specialized sky, foliage and dark routes
retain precedence.

Six independent native simulations improve mean fidelity 61.38 to
67.70 (Official + vendor 65.01), and mean smoothness 70.21 to
70.65 (Official 69.77); protected dark paper-white falls 23 to 0.
For the cyan museum illustration, cyan population mean hue error
drops 16.74 to 8.08 degrees (Official 10.21), coarse luminance
residual 6.39 to 4.38 (Official 4.71), and warm skin Lab error
9.54 to 7.31 (Official 11.25). Cyan chroma remains limited by
the achievable panel palette; the full cyan Lab error increases
slightly relative to the previous bluer approximation while
luminance and hue improve. Underwater artwork has slightly lower
aggregate smoothness in one case, but markedly lower coarse
residual and improved hue, so fine grain is preferred. No
external palette data or imagery is added.
