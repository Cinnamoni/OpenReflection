# Provenance and limits of the review

The public repository began with Alpha 15. Its original implementation remains in Git history. The project changed its licence to GPL-3.0-only after the Alpha 15 release. The 1.00 changes are based on that public code and the project's test fixtures.

| Area | Origin and verification |
| --- | --- |
| Frame access | Earlier work included inspection of the decompiled official Android application and experiments with a user-owned 13.3-inch frame. The team had access to the old code. This is not a clean-room implementation. |
| Wire helpers | Identity, Init, Info, Reply and Photo were revised for 1.00 using the project's compatibility requirements. The Android transport, session controller, raster conversion and synthetic tests build on earlier OpenReflection work. |
| Image compression | A Java sliding-window encoder uses a hash of three input bytes and a ring of candidate positions. WireCheck independently decodes synthetic images and verifies checksums. No external compression library is bundled. |
| Colour | Older private experiments could read profiles from the installed official app. Alpha 10 introduced local generation. OpenInk 2 uses six synthetic RGB anchors and optional user camera samples. The 18-byte palette and generated colour grid use internal palette order. OpenInk 3 adds an OKLab correction field fitted to local camera samples. Reference values are estimates. |
| Editor and icon | Project Flutter and Android sources and vector artwork. Version 1.00 replaces the earlier icon with a lilac mountain and reflection drawn from geometric shapes. |
| Build tools | Gradle 8.7 wrapper JAR from gradle/gradle v8.7.0. The wrapper and distribution are checked against Gradle's [published hashes](https://gradle.org/release-checksums/). |

The official APK was unavailable for a side-by-side audit. A code rewrite cannot establish the legal basis of historical decompilation or certify every contribution. Maintain a record of independently obtained measurements, test conditions and permissions. Revisit any disputed material before redistributing it.

## Phase 1 calibration cleanup

The earlier optional installed-app adapter, manufacturer table interpolation, and built-in third-party calibration generation were removed from the active source tree. Skipper's independent measured LUT is retained byte-for-byte. Internal Prism reference math used for calibration and rendering regression tests remains; it is not a selectable colour table. Generic LUT import/export remains available for data users are entitled to use.

This cleanup does not rewrite Git history or establish the legal status of older transport work or releases.

## Experimental Spectra tables

Ideal (Flutter ID 41) is the supplied Spectra Reference EI41/ORC1 export.
Its independent model uses the typical 25 °C pigment Lab values from
[Seeed Studio T133A01 A1, page 25](https://files.seeedstudio.com/wiki/Other_Display/1330-E6-epaper/13.3_E6_eInk_Display_module_Datasheet.pdf).
D65/2° and linear spatial XYZ mixing are assumptions. Its three coordinates
encode an affine PCA basis. The selector, anchors and interpolated targets
stay together through full-strength serpentine Floyd–Steinberg. Brightness
acts on RGB before lookup. Manga and PC-98 bypass Ideal. Both experimental
tables override the selected colour dither without rewriting saved settings.

Skipper Refined (42) retains the independent Skipper RGB anchors, selector,
sampling flags and neutral guard. The calibration projects physical six-ink
weights onto those RGB anchors. Neither table uses vendor LUTs or APK data.
Skipper (40) and the default Balanced recipe are unchanged. The project
maintainer has approved redistribution of these independently derived tables.

### Reproduction and results

From the repository root with a JDK, Python, NumPy and SciPy, run
`python scripts/calibrate-spectra.py /path/to/Spectra-Reference-mixtures.npz`.
The supplied research archive contains the hash-checked NPZ. The command
regenerates refined.bin and prints the table below. The two experimental
resource hashes are pinned separately in scripts/reviewed.sha256.

Each row uses the same held-out RGB nodes and actual Java 16×16 uniform
patch diffusion at 100% with no edge gating or profile preprocessing.
The comparison isolates colour tables. It does not measure the Balanced
hybrid, photographs or a physical panel. Seed 41 splits the 64³ grid into
disjoint fitting and evaluation samples. Shadows have max RGB ≤ 63.
The other sample draws from outside this range. Stage 5 minimizes the
average of the two mean ΔE76 values plus four times the fraction of
unlike horizontal and vertical neighbours. The best tested blend was 0.8.

| Stage | Other ΔE76 | Shadow ΔE76 | Shadow absolute L* error | Warm G+B | Cool G+B | Unlike neighbours | Hue error ° | RGB step p99.9 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Skipper | 15.6645 | 5.0414 | 3.3357 | .2038 | .3283 | .5759 | 15.64 | 26.25 |
| 0 Ideal | 12.0370 | 3.6189 | 1.7484 | .0486 | .1893 | .6323 | 8.07 | — |
| 1 Luminance | 15.6532 | 3.9488 | 1.7102 | .1463 | .2730 | .5584 | 15.54 | 25.86 |
| 2 Pigments | 15.6267 | 3.6936 | 1.6301 | .1346 | .2730 | .5561 | 15.36 | 25.77 |
| 3 Gamut | 12.6400 | 3.3197 | 1.2399 | .1277 | .2436 | .6370 | 10.38 | 17.29 |
| 4 Smoothing | 12.6391 | 3.3163 | 1.2383 | .1278 | .2436 | .6371 | 10.38 | 16.03 |
| 5 Refined | 12.3651 | 3.1728 | 1.1222 | .1233 | .2343 | .6451 | 9.45 | 15.36 |

G+B is combined green and blue coverage in shadows. Cool means max(G,B)
exceeds R by more than 10 codes. Warm includes the remaining neutrals.
Hue error uses circular Lab angles at target chroma ≥ 15. Step size is
Euclidean distance across all adjacent RGB grid nodes. Neighbour differences
are a grain proxy. Both experiments increased that proxy over Skipper.

## Independent Windows BLE replacement

The native Windows adapter was written from the revision 1
OpenReflection-NFC-BLE-Replacement.txt behavioral brief and Microsoft's
public WinRT BLE API documentation. The independent codec and state machine
from PR #765 (Wire and Transfer) are reused directly, not translated from the
previous Windows UploadSession. The prior native BLE source was not consulted
during the rewrite. Integration inspected WindowsTap host and build interfaces
to preserve pairing, UI and library behavior. No manufacturer application,
extracted data or vendor SDK was used.

The brief itself derives from earlier interoperability work. This is an
independent replacement with a documented evidence boundary, not legal
certification of a strict clean-room process or historical project code.
Existing encrypted phone handoff is retained as a separate boundary.
Rendering and colour tables are unchanged. New code and tests are GPL-3.0-only;
there are no new runtime dependencies.

Platform references:
- [Advertisement connectability](https://learn.microsoft.com/en-us/uwp/api/windows.devices.bluetooth.advertisement.bluetoothleadvertisementreceivedeventargs.isconnectable)
- [Advertisement address type](https://learn.microsoft.com/en-us/uwp/api/windows.devices.bluetooth.advertisement.bluetoothleadvertisementreceivedeventargs.bluetoothaddresstype)
- [GATT session lifetime](https://learn.microsoft.com/en-us/uwp/api/windows.devices.bluetooth.genericattributeprofile.gattsession.maintainconnection)

Local Java pipe simulator checks do not establish physical BLE interoperability;
Windows native compilation is checked in CI. See docs/transfer.md for hardware
checks and rollback.
