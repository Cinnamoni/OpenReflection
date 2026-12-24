# Balanced to Ideal rendering audit

This is an ongoing port of earlier Skipper Balanced image-quality improvements to
Skipper Ideal. Ideal has independently calibrated spectral coordinates; the
camera-calibrated RGB anchors and target-node corrections are not interchangeable.
Do not copy camera LUT values into Ideal. The existing Skipper/Balanced defaults,
manual Official dithering, Refined and all user LUTs remain unchanged.

The inventory covers the 187 first-parent main commits from introduction of
Skipper (PR #24) through the last camera-based Balanced refinement (PR #194).
Each merged change and its material subchanges are inspected. UI, release and
CI-only changes are screened separately. The audit will continue before the
regular new-image loop resumes.

All figures are native 1200×1600 six-pigment paper simulations, not physical
panel measurements. The private regression set has 391 image/orientation cases.

| Earlier patch | Mechanism | Disposition / evidence |
|---|---|---|
| [#24](https://github.com/Cinnamoni/OpenReflection/pull/24) | Original camera-calibrated table | Reference basis only. The original camera black/white anchors are normalized RGB; Ideal's spectral anchors differ and remain independent. |
| [#25](https://github.com/Cinnamoni/OpenReflection/pull/25) | Green ramp interpolation, flat-color worms and gradient bands | Ideal already uses exact trilinear interpolation: 636,056 source probes confirmed its green interpolation helper returns the native calibrated target. Camera RGB cel/ordered mixture cannot be copied directly. Its fine-grain objective is addressed by the source-flat spectral diffusion analogue evaluated in this audit. |
| [#26](https://github.com/Cinnamoni/OpenReflection/pull/26) | One-tap Skipper anime profile | Existing Ideal preset already provides matching quick activation; no additional rendering change necessary. |
| [#27](https://github.com/Cinnamoni/OpenReflection/pull/27) | Flat-only ink-choice jitter and compact/FS diffusion | Ported using the source luminance/edge confidence, reduced jitter in the first spectral coordinate for selection only, and a 50% compact-kernel maximum on smooth pixels. The unperturbed calibrated residual is diffused, while existing mixed-violet and cyan scene routes keep their validated results. |
| [#28](https://github.com/Cinnamoni/OpenReflection/pull/28) | Suppress paper-white specks in shadow interiors | Under evaluation; simple nearest-nonwhite selection removed most dark white specks but increased colored specks. A constrained low-variance spectral mixture is being compared before any shadow guard is shipped. |
| [#30](https://github.com/Cinnamoni/OpenReflection/pull/30) | Feathered warm/basket shadow recovery | Under evaluation. A direct RGB mixture is incompatible with Ideal; a source-aware spectral equivalent is being tested without sacrificing neutral/cool fabric. |
| [#188](https://github.com/Cinnamoni/OpenReflection/pull/188) | Independent Ideal and Refined LUTs | Target basis, already present. |

## Flat-gradient validation

Three native spectral alternatives were compared over the full corpus:
25% compact blending, 50% compact blending, and 50% compact blending plus
small flat-only first-coordinate jitter. The final option has the best
worst-case regression bounds. On the 369 affected historical outputs,
mean fidelity increases by 0.036 and mean smoothness by 0.079; the 22 existing
Ideal scene-route outputs are bit-identical. The largest fidelity and
smoothness decreases are 0.0564 and 0.0706 on the 100-point scale. Across
the corpus, unwanted dark-region paper-white pixels decrease by 4,169;
dark green coverage rises slightly (+0.43%), and dark blue by +0.025%.
The ongoing dedicated shadow audit addresses these pigments separately.

Native flat-gradient fixtures compare coarse luminance error (lower is better):

| Material | Previous Ideal | Spectral flat blend |
|---|---:|---:|
| Neutral gray | 1.132 | 1.059 |
| Green | 0.908 | 0.879 |
| Skin | 0.969 | 0.902 |
| Violet | 1.040 | 0.988 |

The synthetic green gradient also shows reduced directional correlation
in the previously problematic direction (0.032 to −0.004). Original
LUT nodes and selectors are unchanged. The implementation is constrained
to the built-in Ideal preset's Balanced mode at default table brightness;
explicit alternate dithering or calibration settings are unaffected.

Desktop JVM native render medians (three warmups, seven timed renders):
176.7→219.1 ms, 168.9→228.7 ms and 135.9→166.4 ms on three ordinary Ideal
cases. The untouched cyan scene remained 196.3→198.8 ms. This is an absolute
30–60 ms quality/performance tradeoff on these desktop cases, not phone
timing; it will be profiled further. All 391 camera Balanced packed
rasters and all 22 already-tuned Ideal scene rasters are exact.
