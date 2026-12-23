#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Apply a bounded independent warm-midtones/crimson correction.

The only input is the preceding reviewed OpenReflection Skipper calibration.
The constants were selected from rendered image comparisons, not vendor LUT
entries or external pigment data. Keep all header/palette/selector bytes.
"""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "9967798e663a4819f6a5a4932c69dbc662bf1cfc4c9f5bf73b0e8931a2915d71"
EXPECTED_SHA = "2c6885028b229b8fe15fed419bfe480b01a20e07028f6d293c5be92873ca0b2a"
CELLS = 64 ** 3
END = 50 + 3 * CELLS

def ramp(x):
    t = np.clip(x, 0, 1)
    return t * t * (3 - 2 * t)

def tune(base):
    if hashlib.sha256(base).hexdigest() != BASE_SHA:
        raise ValueError("Expected the preceding reviewed Skipper table")
    a = np.frombuffer(base[50:END], np.uint8).reshape(64, 64, 64, 3).astype(float)
    n = np.arange(64) * 255 // 63
    r, g, b = np.meshgrid(n, n, n, indexing="ij")
    l = (54*r + 183*g + 19*b) / 256
    warm = (ramp((r-g-2)/12) * ramp((g-b-3)/10) *
            ramp((50-(r-g))/20) * ramp((55-(g-b))/20) *
            ramp((l-107)/34) * ramp((243-l)/22))
    skin = (ramp((r-g-7)/14) * ramp((g-b+1)/10) *
            ramp((64-(r-g))/18) * ramp((32-(g-b))/12) *
            ramp((l-98)/32) * ramp((238-l)/24))
    creme = np.maximum(warm, skin * .60)
    crimson = (ramp((r-g-35)/38) * ramp((b-g+3)/15) *
               ramp((l-35)/23) * ramp((172-l)/25) *
               ramp((np.minimum(g,b)-9)/18) * ramp((245-r)/25))
    # Increase warm midtone separation without globally turning skin red.
    # Crimson shadows reduce blue excess; brighter reds soften their orange
    # cast while preserving the existing LUT's continuously varying tone.
    shadow = crimson * ramp((105-l)/35)
    out = a.copy()
    out += creme[..., None] * np.array([8, 8*.92, 8*1.15])
    out += crimson[..., None] * np.array([-8, 5, 12])
    out += shadow[..., None] * np.array([2, 2, -16])
    out = np.clip(np.rint(out), 0, 255).astype(np.uint8)
    i = np.arange(64)
    assert np.array_equal(out[i,i,i], a[i,i,i])
    assert np.max(np.abs(out.astype(float)-a)) <= 12
    result = base[:50] + out.tobytes() + base[END:]
    assert len(result) == len(base)
    assert hashlib.sha256(result).hexdigest() == EXPECTED_SHA
    return result

def main():
    p = argparse.ArgumentParser()
    p.add_argument("previous", type=Path)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    args.output.write_bytes(tune(args.previous.read_bytes()))

if __name__ == "__main__":
    main()
