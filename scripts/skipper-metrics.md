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
