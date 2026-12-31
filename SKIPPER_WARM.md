# Skipper Warm (profile 53, colour 44)

The profile and colour table retain the internal key `Skipper Smooth` on Android
and Windows. The rename preserves rendering. The earlier table revision
changed output, including re-renders of existing projects. Use full-strength
serpentine Floyd–Steinberg with neutral controls. No new runtime corrections.

## Rebuild from the repository root

Use Python 3.10+ (standard library only). The first command checks every byte.
The second intentionally replaces the resource. To repeat the historical comparison,
extract the old resource outside the checkout with a binary-safe shell (e.g. Bash).

```sh
python3 scripts/generate_warm.py
python3 scripts/generate_warm.py --write
git show a208da29cdedbbcbb76e2bb148b4eb45ab67580b:android/app/src/main/resources/org/openreflection/handoff/smooth.bin > /tmp/original-warm.bin
python3 -B scripts/benchmark_warm.py /tmp/original-warm.bin
```

The generator reads only the hash-pinned Skipper Legacy camera calibration
described in NOTICE.md. The [public panel manual](https://files.waveshare.com/wiki/13.3inch%20e-Paper%20HAT%2B/13.3inch_e-Paper_%28E%29_user_manual.pdf)
supplies the six-colour constraint only. All numeric ink values come from
the project calibration. No manufacturer LUT, Official reference, Balanced
or original Warm values enter generation. The latter two are benchmark controls.

The output retains the EI41 layout and measured palette. At each of 64³ camera
targets, scale channel distance from luma by 1.08 and add RGB offsets
(9, 2, −7) scaled by 4y(255−y)/255². This preserves black and white.
Rebuild every selector from bin centres with squared RGB weights (2,3,1)
plus 3 times squared luma error. Luma weights are (54,183,19)/256.
Ties favour earlier inks. These are project design choices. Increasing the
luma weight to 8, 16 or 32 lowered grain but raised mean RGB error to
48.36–57.89, so we retained 3. Exact interpolation is enabled with no neutral guard.

## Flat-field comparison

| LUT | RGB MAE ↓ | Grain ↓ | Chroma | Neutral R−B | Shadow W/Y | Highlight K |
|---|---:|---:|---:|---:|---:|---:|
| Original Warm | 42.2183 | 41.4959 | 85.3682 | −0.9833 | 0% | 0% |
| Balanced (refined.bin) | 41.7850 | 53.8454 | 73.6565 | 2.4013 | 0% | 0.01% |
| Rebuilt Warm | 42.1020 | 44.8460 | 90.3557 | 12.7667 | 0% | 0% |

Each LUT renders 512 independent 24×24 patches (294,912 pixels) at every
ninth grid knot per axis including endpoints. Each uses its own feedback palette
and selector with serpentine Floyd–Steinberg (7,3,5,1 over 16), clipped channels
and reset errors per patch. Score emitted inks in a common camera RGB palette.
Average per-patch absolute channel error against input and within-patch luma
standard deviation measure error and grain. Chroma is mean channel range of
patch means off the grey axis. Neutral R−B averages the eight greys.
Count white/yellow below input luma 48 and black above 207 as fractions of
dots in each region. Rounded results apply only to this grid.

Rebuilt Warm gives warmer greys and higher chroma, with more grain than original
Warm and less than Balanced. These are software proxies using Python floating
point, without the dedicated Balanced finish. They do not measure physical
panel appearance, photographic detail or ramp smoothness.

## Alternative base experiment

As a separate test, apply the same warm transform to input RGB knots before
exact trilinear sampling of ideal.bin, keeping Ideal's affine palette and
selector. On this grid the trial produced MAE 46.8366, grain 57.1134,
chroma 80.0223 and neutral R−B 12.5488. Shadow W/Y was 0.84% and highlight
K was 0.21%. The camera base had similar warmth and lower error and grain.
Ideal is not required to generate or use the selected table.
