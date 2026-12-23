# Skipper LUT generation results

Generated from an OpenReflection camera calibration on a Skipper panel (no vendor LUT).
Both the input and output preserve all six pigment anchors and 262,144 selectors.

| Check | Original camera export | Skipper |
| --- | ---: | ---: |
| Interior nodes with newly clipped zero channel compared with Standard | 18497 | 778 |
| Mean squared second difference of the Standard-relative RGB correction | 0.469132 | 0.427362 |
| Neutral diagonal reversals | 0 | 0 |
| Neutral diagonal maximum channel spread | 0 | 0 |

Mean absolute RGB channel change: 3.1951 codes. Maximum: 12 codes.
The table uses 64³ integer nodes, exact trilinear interpolation, and the inherited neutral guard.

The actual Adaptive Regional editor renderer was evaluated at 600 × 800, strength 100, edge damping 70, shadow cutoff 64, table brightness 0, Standard image profile. The spatial mean of the central 15 × 15 pixels of each 25 × 25 patch was computed with the existing normalized pigment anchors.
A correction field was trained on 729 patches. Candidate strength was selected on 512 different grid samples; a further 720 randomized samples were used as an independent regression gate. The fit targets the regularised Skipper mapping, not the original input image. Only achievable, nonneutral colours with sufficient lightness contribute to the fit or scores.

| Weighted mean OKLab error of simulated patch average | Before dither fit | After dither fit |
| --- | ---: | ---: |
| Validation | 0.00392576 | 0.00387316 |
| Independent test | 0.00433440 | 0.00430005 |

The chosen dither correction scale was 0.5.
This is a software proxy for the existing renderer, **not** a new physical colour measurement. Actual panel and lighting may warrant additional refinement.

Output SHA-256: `8296833add00e824f4abe63a15bbd8311c9aa5bf47082907febba7108562f32c`

### Complementary azure and gold
The mixed-light route is also useful when illuminated gold and blue-violet
surfaces coexist. A palette gate requires both hue families, cyan, sufficient
light, and a limited area of deep shadow and green. Feathered source-colour
weights adjust warm highlights and azure midtones; dark, neutral and
near-white pixels do not receive these additions. Predominantly blue night
scenes retain their existing route. The calibration does not change the LUT
asset or add a profile.

In 1200×1600 simulated panel renders, the mixed azure/gold validation scene
improved fidelity 71.27→71.81 and smoothness 73.35→73.86; the independent
illuminated armour scene improved fidelity 64.20→64.99 and smoothness
71.42→71.96. Both eliminated the remaining measured dark-region white dots.
The official vendor reference was 70.64/73.29 and 65.89/70.89 respectively;
the latter remains ahead on the app's fidelity score. Three unrelated
control images retained their existing classification and output.

### Low-key blue and teal architecture
Predominantly dark blue/teal palettes can be mistaken for a neutral diffused
beam. The established night-sky ink route is selected when deep shadows,
blue and teal coexist with little warm or green colour. The neutral spotlight
recipe remains active for its original hue family; there is no change to
the LUT asset or profile controls.

Two independent 1200×1600 simulated nighttime scenes improved: the flat
street illustration's fidelity 64.89→65.11 and smoothness 73.77→80.72,
with dark-region paper specks 43→0; the blue staircase's fidelity
61.26→62.22 and smoothness 80.71→83.78. Official vendor reference scores
were 63.95/73.56 and 60.30/82.68 respectively. The physical panel's
near-black floor and saturated-blue gamut remain limiting factors.

### Muted neutral and earth-tone surfaces
A broad low-chroma palette with neutral midtones, earth tones, deep shadow
and pale highlights can use the mixed-light target mapping without the
stronger navy/cyan fractional postpass. The fallback preserves established
specialized gates, and leaves saturated blue, green and violet scenes to
their existing calibration.

In two independent 1200×1600 simulated scenes, fidelity improved
69.34→71.37 and 69.51→74.08; smoothness improved 70.14→76.97 and
67.29→70.47. The official vendor reference scored 69.51/70.66 and
72.05/69.60 respectively. Dark-region paper specks decreased 55→11 and
18→0; coat seams and blue-gray pavement retained their hue separation.
Seven unrelated or already-specialized control images retained their
existing output. The shared LUT asset and profile controls are unchanged.

### Luminous warm/cool and gold surfaces
Bright character lighting with warm peach and gold, blue accents, pale
highlights and a small but non-zero dark trim population benefits from
the spectral-gold targets without the stronger navy/cyan fractional
postpass. The narrower gate retains specialized routes and avoids
changing bright, almost shadow-free scenes.

The festival key art's simulated fidelity improved 73.93→74.30 and
smoothness 72.84→73.16, with effectively unchanged blurred Lab error and
zero paper specks in dark regions. The independent golden-armour portrait
improved 70.33→71.06 fidelity and 70.78→72.56 smoothness, with eight
dark-region paper specks reduced to zero and blurred Lab error 10.74→8.81.
Official vendor scores were 72.58/71.58 and 70.56/71.17 respectively.
Four other control illustrations retained their existing packed output.

### Rose-violet haze in low-key scenes
In mixed low-key atmospheres with warm reflection, violet midtones and
neutral shadows, the existing mixed-light target mapping avoids unwanted
green mixtures. A source-referred mask reduces only the neutral highlight
lift in pale violet haze; specialized routes and overwhelmingly dark
scenes retain their existing behavior.

In the two independent 1200×1600 simulations, fidelity improved
67.03→68.98 and 65.60→68.90; smoothness improved 73.19→76.52 and
73.55→75.67 respectively. Dark-region paper specks decreased 94→0 and
50→0. Official vendor fidelity/smoothness were 68.32/75.74 and
67.49/73.08. Blurred Lab error decreased 15.25→12.22 and 12.31→9.72.
Seven other new control images retained their original packed output.

### Pastel rose and lilac highlights
For pale rose/violet-rich art with real warm contrast and little gold or
green, mixed-light targets preserve pastel shape and shadow detail. A
feathered rose/violet mask reduces neutral highlight lift to avoid losing
color in bright textiles. Very high-key scenes additionally require
a broad neutral paper-white area; earlier specialised gates remain intact.

Three independent compositions improved simulated fidelity
67.98→70.89, 69.98→74.05 and 67.29→70.60, versus Official vendor
68.77, 71.11 and 68.76. Smoothness improved 71.04→71.55,
69.47→72.54 and 69.65→71.72. Dark-region paper specks decreased
2→0, 1→0 and 114→0. Blurred Lab errors decreased 16.23→15.24,
13.69→11.21 and 14.72→12.05. Five unrelated controls retained their
packed output. The LUT asset and profile selection remain unchanged.

### Cool spectral backlighting
A late fallback reuses spectral diffusion for substantial cool blue and teal
shadows, neutral dark regions, violet and bright glints, while excluding
warm/red-accent scenes and preserving earlier palette routes. This prevents
unwanted olive/green ink on cool fabrics and restores luminous highlights.
In three independent all-ages illustrations, measured fidelity/smoothness
improved from 68.06/66.58 to 69.79/68.93, 67.37/72.71 to 67.59/77.12,
and 66.70/69.08 to 68.16/71.41. White pixels in deep shadows dropped
from 8, 13 and 21 to zero. Blurred Lab error fell from 9.01, 14.31 and
12.48 to 8.35, 12.66 and 10.66. Spatially coarse luminance residual
(sigma 2–8) fell from 1.84, 1.62 and 1.41 to 1.47, 1.37 and 1.25.
Preserve the current muted-neutral route for fine-grain satin folds:
its coarse error is already lower than Official despite stronger fine grain.
These are simulated Spectra 6 results, not measurements of a physical panel.

### Warm gold illumination
A late palette fallback detects broad warm gold, true neutral shadows,
and illuminated mids without extensive muted sage/olive or cool light.
It reuses spectral gold targets with an additional small source-referred
yellow correction on warm mid/high tones, not a global LUT replacement.
True neutral paper and red fabric are protected by hue/lightness ramps.
On three independent all-ages compositions, fidelity/smoothness increased
70.95/71.45 to 75.05/73.79, 70.17/70.21 to 72.85/73.18, and
71.05/69.20 to 73.94/72.79; dark white counts 35, 28 and 4 fell to zero.
Blurred Lab error 11.75, 10.27 and 12.32 fell to 9.16, 6.01 and 10.12.
Gold-region error 11.77, 9.01 and 10.20 fell to 8.84, 6.43 and 7.87.
Coarse luminance residual was effectively unchanged on the primary
(1.424 to 1.426), improved 1.269 to 1.189 on warm interior, and increased
2.411 to 3.035 on the textured festival image's sparse flat mask (0.56%
of the crop); visual checks and large improvements in tone/dark recovery
favor the new route. Tested additional flat-region jitter had no
consistent benefit. All values are native Spectra 6 simulations.

### Hybrid engine performance
No palette, scene threshold, target arithmetic, or diffusion weight is
changed. Split the oversized hybrid raster's scene target dispatch into
small compiled methods and split scene sampling into independent counter
groups. Targets are parallel only when source pixels are read-only; the
highlight-locking cases preserve historical serial order. Skip ordered
green-screen allowance and jitter/blend calculations when the selected
route will not use them. Serial serpentine diffusion is unchanged.
A desktop JVM with JFR profile recording measured six different images
(basket, night portrait, muted satin, cool backlight, warm gold and floral
landscape), two modes, two sizes, one warm-up pass and two timed passes
per image and mode. Median render times in milliseconds:

| Resolution/mode | Before | After | Reduction |
|---|---:|---:|---:|
| 300x400 Balanced | 533.6 | 106.8 | 80.0% |
| 300x400 Stronger Fills | 255.2 | 64.5 | 74.7% |
| 1200x1600 Balanced | 5434.7 | 1124.0 | 79.3% |
| 1200x1600 Stronger Fills | 5095.0 | 984.4 | 80.7% |

All 48 paired timed packed rasters were identical. The primary hot method
contained 16,514 bytes of Java bytecode before restructuring; afterwards
the main method is approximately 4,360 bytes, and scene dispatch is 407
bytes. The 12,049-byte palette classifier is split into smaller sampling
methods. The original JFR execution samples attributed to the raster
method were 12,012 of 16,196 (74%); after restructuring, 332 of 4,688
(7%). This indicates the dominant bottleneck moved from interpreted
hybrid dispatch to actual rendering work. These are desktop JVM timings,
not physical Samsung or Android runtime measurements.

### Deep magenta and luminous pink night
Two late palette routes retain red-led magenta in dark scenery and
distinguish actual bright glows from flat dusk. The shared source-referred
opponent correction leaves true red, blue, neutral and earlier scene
families untouched. For a small population of real highlights, apply a
feathered perceptual red/blue pigment recipe with a separate lazy cache,
using existing paper anchors; never introduce white into deep shadows.
On three independent all-ages compositions, fidelity rose
65.38→66.02, 66.44→67.52 and 61.30→63.19; smoothness
74.03→73.10, 72.35→75.03 and 71.44→79.83 (Official 68.98, 70.45,
65.54). Dark white counts 0, 14, 1162 became zero. Blurred Lab
16.459, 22.155 and 24.745 fell to 15.764, 20.356 and 20.880.
Glow hue error 20.8°, 27.8° and 28.5° fell to 13.8°, 19.5°
and 23.6°. Primary coarse/fine luminance residual ratio 0.085→0.077,
with coarse amplitude 1.401→1.440; the two controls' coarse amplitude
1.411→1.267 and 1.477→1.272. This is a trade-off against source's
out-of-gamut high chroma, not a claim of exact physical magenta.
Pure red, predominantly deep violet, and blue twilight controls remain
on their existing routes. All results are simulated Spectra 6.


### Muted material fallback routing

Three late, source-palette-only gates reuse existing calibrated routes for
mid-key sage and cream/blue material, dark teal with warm highlights, and
yellow material alongside sage in daylight. Earlier scene gates retain
precedence. No image identifier, coordinate template, or vendor LUT is used.

Native 1200×1600 simulated comparisons on different illustrative material
and lighting combinations selected muted-neutral diffusion for sage,
mixed-light diffusion for dark teal, and sunflower-daylight for yellow.
Representative whole-image blurred Lab error (lower is better):
sage/cream 8.105 to 4.722, teal 11.979 to 9.022, yellow 14.535 to 13.956.
Dark white dots fell to zero on the selected sage/teal/yellow cases except
one dot on the first yellow example (previously 24). Coarse spatial error
also fell, including sage/cream 1.930 to 1.188 and yellow 1.696 to 1.223.
Actual panel appearance depends on ambient light and pigment response.


### Material lighting refinements

The palette classifier now recognizes broad bright sage, mid-key warm
rose/cream material, and dark blue lighting with warm accents. The sage route
uses the neutral mixed-light diffuser while retaining 65% of the original
calibrated target in locally muted sage (feathered by source chroma and
luminance). The dark blue route uses the prismatic diffuser without the
cyan postpass; the existing saturated prismatic and underwater routes are
unchanged.

Native-resolution simulations on four distinct previously queued illustrations:
warm knit regional blurred Lab error 7.17 → 3.29, deep blue dress 13.55 →
10.77, bright sage whole-image 8.19 → 5.23 and 7.82 → 5.39. Flat-region
coarse error fell from 1.68 → 1.50 and 1.25 → 1.12 on the sage illustrations,
and from 1.05 → 0.89 on the dark-blue illustration. An independent high-key
sage/cream knit illustration improved blurred Lab error 9.64 → 6.87 and
coarse error 1.51 → 1.16. Independent rose-interior alternate framings and
exposure variants confirm the warm-neutral route improves color and reduces
coarse grain. No source illustration or vendor table is bundled.


### Daylight cyan-blue city skies

A late source-palette gate recognizes broad light cyan-blue skies with
substantial green material, keeping earlier sky, ocean, portrait and
low-key routes intact. It reuses the prismatic diffusion route and a
separate lazily cached calibrated cyan mixture, preserving 85% of source
chroma in the perceptual recipe instead of the default 48%. No external
palette or image data is embedded. The finite panel pigments still
restrict achievable cyan saturation.

Two independent daylight town illustrations at 1200×1600 show whole-image
blurred Lab error 11.691 → 10.751 and 20.821 → 17.408. Flat-area low-frequency
error (sigma 2–8) fell 1.599 → 1.488 and 2.183 → 1.509. Horizontal residual
correlations at two/four pixels decreased .773/.697 → .520/.370 and
.386/.296 → .112/.020, indicating less repetitive grain. The ordinary
prismatic route gives even lower correlation in the first scene, but with
poorer sky color; the richer mix is the fidelity/grain compromise.
Dark source white pixels fell 192 → 1 and 1 → 0. These are simulated
reflective-palette comparisons, not physical-panel measurements.


### Warm gold under wider ensemble framing

Wide crops of warm, gold-lit illustrations can contain enough dark blue
and teal clothing to fall outside the established warm-gold selection.
A broader source-palette envelope applies only to otherwise unclassified
images or to firelight scenes with a warm-gold majority; earlier
warm-gold, high-key and red-dominant recipes keep precedence.

The new route reuses the existing calibrated warm-gold diffuser and
feathers back a portion of the original target in cool low-chroma
highlights and strong golden illumination. This reduces coarse
highlight clusters while preserving the improved shadow and clothing
separation. Native landscape-oriented simulations of three independent
festival illustrations improve whole-image blurred Lab error:
9.952 → 6.028, 9.481 → 8.292, and 11.548 → 10.698. Flat-region
coarse error fell 2.933 → 2.399 and 3.057 → 2.929, and was stable
3.202 → 3.202 in the third illustration. The detailed-art flat mask is
relaxed to ensure sufficient samples; the metric is a simulated
multiscale error, not a physical panel measurement. Portrait crops keep
their established selection when their palette already qualifies.


### Cool blue tonal fields and pale surfaces

When blue hues dominate both the middle and dark tonal ranges, with a
substantial pale-blue population and limited warm or green material,
reuse the existing calibrated sky diffuser. The wider palette envelope
is considered only for ordinary blue daylight or otherwise unclassified
images; more specific ocean, neon, and other scene routes retain precedence.
This is not a snow/subject detector and uses no spatial coordinates.

Three independent winter illustrations improve blurred Lab error at native
1200×1600: snowy streets 11.840 → 8.449 (landscape framing 10.062 → 6.366),
moonlit railway 13.593 → 10.470, and snowy road 14.704 → 12.729. Flat-area
low-frequency residual error falls 1.579 → 1.471 (landscape 1.707 → 1.399),
1.281 → 0.918, and 3.161 → 3.095, respectively. Whole-image coarse residual
falls 29%, 28%, and 34% (landscape 31%). Dark-source white pixels fall to
zero in all three. Simulated palette benchmarks only; no physical panel
measurements or third-party LUT data are embedded.


### Vivid warm highlights and red-orange shadow detail

Highly saturated red-orange and gold scenes with a meaningful shadow
body and a smaller low-chroma population benefit from a modest local
target correction, rather than replacing the calibrated diffusion or
directly forcing red/yellow ink. The classifier extends only the ordinary
and amber-charcoal routes; prior specialized selections retain priority.
Red, gold and dark warm masks are continuous and strength-aware, leaving
neutral and blue source tones unchanged.

In three independent autumn/warm-light illustrations, blurred Lab error
fell 19.223 → 18.102, 16.251 → 15.026, and 24.102 → 22.487; flat-area
coarse residual was stable 2.961 → 2.959 or decreased 5.925 → 5.758 and
1.850 → 1.646. Whole-image coarse error decreased in all three. Dark-area
white counts remain 0, decline 188 → 126, and decline 1 → 0. In the
scarlet woodland the strict flat sample is small (3,267 pixels), so the
whole-image coarse measure is also reported. These are simulated
reflective-palette comparisons, not physical measurements.


### High-key mixed cool and golden daylight

Broad pale neutral fields, blue material and gold accents can fall outside
the existing snow and sage profiles. A late palette-only selection reuses
the mixed-light diffuser, retaining up to 70% of the original calibrated
target in pale regions and up to 30% in skin-like warm highlights. Blend
Floyd–Steinberg with the existing approximate kernel only in locally
flat, pale regions; no new screen or noise is introduced.

Native simulations of two independent winter illustrations show reduced
blurred Lab error: winter illustration 11.532 → 10.066 (landscape framing
10.956 → 9.529), coat portrait 11.342 → 9.202. Flat coarse residual
(sigma 2–8) falls 2.339 → 2.299, 2.473 → 2.398, and 1.819 → 1.697;
whole-image coarse residual falls 4.157 → 3.658, 4.091 → 3.640, and
2.890 → 2.443. Dark-source white pixels fall to zero. Official vendor
remains smoother on the measured flat surfaces, while Skipper retains more
accurate overall simulated colour. Three differently composed controls
retain existing outputs. Simulated paper palette, not physical panel data.

### Complementary muted portrait and warm gold palette coverage

Extend existing scene targets rather than adding a profile, changing the
shared LUT or introducing a separate quantizer. Warm twilight, blue-violet
and teal fabrics, deep warm neutrals, rose/gold and gold-material scenes
use the established calibrated target and diffuser combinations only when
the corresponding broad colour populations coexist. Earlier specialist
routes retain priority, except the existing starlight and muted-armour
branches which additionally distinguish the muted cool portrait family.
No file, crop coordinate, subject identity, or image hash participates.

Across 13 independent character illustrations, 12 improved on both
existing overall and smoothness scores; one stayed byte-identical.
The native 1200 x 1600 reflective-palette simulations eliminated 235
paper-white pixels in dark-source areas across the batch. Representative
blurred Lab error decreased 8.324 → 3.968 (warm muted), 16.512 → 12.906
(deep blue), 13.225 → 8.965 (blue-violet), 8.883 → 5.955 (teal), and
11.064 → 8.040 (warm dark). Flat and whole-image coarse residual fell
or was stable on those examples. A separately sourced gold-material
control improved blurred Lab error 9.228 → 5.044 and fine residual
50.125 → 32.602, with effectively stable flat coarse residual
1.262 → 1.271. Two brighter gold controls retain their existing output
rather than imposing a coarser pattern. These are simulations, not
physical measurements. Synthetic tests exercise palette complements,
orientation, sampling phase and five resolutions.

### Mixed autumn foliage, rocks and water

A late warm-gold target route covers substantial red/orange and gold
foliage with complementary green material, both neutral shadows and
highlights, and a limited dominant blue/cyan population. The calibrated
diffuser and LUT are unchanged. A saturated autumn waterfall and a
separate fantasy village with mixed seasonal foliage improve on this
route, while the green river, blue-dominant sky and cooler waterfall
retain their existing selections.

At native 1200 x 1600 on the simulated reflective palette, blurred Lab
error falls 13.432 → 9.938 and 10.708 → 9.321; strict flat-surface coarse
residual falls 2.854 → 2.821 and 3.036 → 2.117. On the primary image,
bright neutral water Lab error decreases 9.80 → 4.45, dark neutral
rocks 13.07 → 6.71, red foliage 19.17 → 18.39, green foliage 9.86 →
7.00. The corresponding coarse residual improves in all sampled
material regions, including waterfall streaks. Both images remove
dark-source paper-white pixels (12 and 129 respectively, to zero). No
source-image coordinates, identity, or new ink palette are used.
These are simulated, not physical-panel measurements.

### Complementary portrait light and cool textile coverage

Extend existing scene targets for broadly blue midtones with pale
highlights, high-key pale blue/silver, near-neutral textiles, dark warm
and violet mixtures, pale sage highlights, and warm gold-rich
illumination. Earlier specialized routes retain priority, except
starlight, cool spectral and amber-charcoal when their corresponding
complementary material palette is present. The existing calibrated
target and diffuser implementations and shared LUT remain unchanged.

Native reflective-palette simulations of independent source illustrations
show muted blue Lab error 9.708 → 4.318 and 12.609 → 9.441; pale silver
portrait 9.724 → 6.191 and 9.764 → 6.423; near-neutral textile error
11.157 → 5.741 and 10.145 → 4.289. Dark warm and violet character
lighting retains detail and reduces dark-area white pigment. A warm
gold-lit fabric image decreases from 585 dark-source white pixels to
zero. The bright silver spectral route reduces whole-image coarse
residual in four independent images, while in a bright blue floral
scene the strict flat-area coarse residual rises modestly; skin and
sage errors improve and fine residual falls. The source-referred
hues, shadow separation and reflected grain are considered alongside
the composite and smoothness metrics, rather than optimizing any
one score in isolation. Existing deep sage and selected strong
high-key or established muted-neutral renders are preserved where
a convincing improvement was not established. These are simulated
paper palette measurements, not physical-panel measurements.

### Complementary gold and cyan daylight

Extend the existing warm-gold ensemble diffuser only as a late fallback for
mixed pale daylight, gold and warm material, with distinct blue and cyan
populations. The thresholds use palette proportions, not subject, position,
filename or artwork metadata. Bright mixed costumes and subdued interior
material are both represented. Three independent illustrations (four native
orientations) improve composite fidelity, and deep-shadow white pixels fall
from 345 to zero in the four simulated renders; a dark festival lighting
control remains on its established route. Native before/after blurred Lab
error improves from 10.006 to 8.216 and 9.667 to 7.761 for the two orientations
of the brightest scene, with strict flat-region coarse residual decreasing
from 2.207 to 2.032 and 2.227 to 2.095. These are simulated paper-palette
results; the vendor LUT and all external illustrations remain outside the
repository.

### Warm olive sunset and cool sky

For previously unclassified scenes with warm orange and gold, separately
represented blue/cyan and olive-green material, prefer the existing
rose-light diffuser instead of the default green screen. Yellow-blue
backlighting without sufficient warm material is intentionally excluded.
Two independent sunset compositions (three native orientations) improve
fidelity, retain vegetation/railing detail and reduce deep-shadow white
pixels from 337 to zero. Strict flat-region coarse residual drops from
1.912 to 1.691 and 2.237 to 1.845 on the brighter scene's portrait and
landscape framings, and from 2.143 to 1.699 on the darker coast; whole
blurred-Lab error improves 12.883 to 12.226, 12.237 to 11.361, and 14.560
to 12.315 respectively. Existing specialized scenes and unrelated controls
retain precedence. Source artwork and vendor LUT are not in the repository;
these are simulated paper-palette measurements, not physical measurements.

### Pale blue material with crimson and rose accents

The existing cool-target diffuser is also suitable for the otherwise
unclassified high-key blue/cyan family with warm crimson/rose areas,
pale highlights and cool intermediate shadows. It avoids coarse ordered
green artifacts without applying warm-gold corrections to blue textiles.
Two independently composed illustrations improve fidelity (68.944 to
69.641 and 67.737 to 69.734); native deep-white pixels decline 104 to 10.
Strict flat-region coarse residual is reduced 1.844 to 1.719 and
2.687 to 2.347 respectively, while whole blurred Lab error decreases
14.088 to 13.394 and 15.475 to 14.855. High chroma blue remains limited
by the physical six-ink gamut. Established portrait, floral and
watercolor routes retain priority. These are simulated paper-palette
measurements, not physical-panel results; external illustrations and
vendor LUT remain outside the repository.

### Pale paper and warm ink illustrations

For previously unclassified near-neutral paper, muted warm ink and gold
accents, the established mixed high-key diffusion preserves neutral strokes
and soft watercolor detail without spreading the green-screen effect into
black ink. Require a small actual dark-ink population; pale gold
without ink remains on its original route. Three independently composed
illustrations (four native orientations) improve fidelity and smoothness. Deep-source white pixels
fall from 560 to zero. On the two ensemble orientations, whole blurred-Lab
error improves 8.910 to 7.567 and 8.917 to 7.781; strict flat-region coarse
residual falls 0.866 to 0.852 and 0.883 to 0.872. A dark-haired watercolor
improves blurred Lab 12.695 to 10.838, coarse residual 0.789 to 0.686.
A pale watercolor retains its soft wash and improves Lab 9.687 to 8.851;
its small coarse residual rises 0.473 to 0.553 but remains below the
vendor 0.576. Preserve earlier specialized palettes. Results are simulated,
not physical-panel measurements; source artwork and vendor LUT remain
outside the repository.

### Muted warm material and cast shadows

Moderately bright gold and brown surfaces together with low-chroma cast
shadows can use the warm-gold mixed diffuser instead of olive screening.
This extends the existing gold-charcoal route only within a complementary
muted palette envelope (including actual olive-brown midtones) and adds a late fallback for other unclassified
scenes. Four native orientations across three independent compositions
improve fidelity and smoothness; deep-white specks decrease 361 to zero.
On the two street orientations, blurred Lab error decreases 8.263 to
5.486 and 8.692 to 4.794, with nearly unchanged coarse residual
(1.303 to 1.321 and 1.295 to 1.280). On a pastel railway, Lab error
decreases 10.223 to 6.433 and coarse residual decreases 1.285 to 1.068.
Maintain prior scene precedence for other palettes. These are simulations
of the reflective paper palette, not physical-panel measurements.
External artwork and vendor LUT remain outside the repository.
