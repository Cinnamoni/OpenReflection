#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Mild brown-shadow, warm fabric and red relief correction.

Derived solely from the previously reviewed independent Skipper grid.
Parameters selected from image-space render comparisons. No vendor grid,
private images or derived vendor table data are read by this script.
"""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "94bb1416fefaa8c5b8c32f0876efae3711cf2371262ec217b0b0c8290bbec893"
EXPECTED_SHA = "eadd4ec8217d9357c1982be40654be7a3543db37ce086b3cb7e734c88bd3ca84"
END = 50 + 3 * 64 ** 3

def ramp(x):
    t = np.clip(x, 0, 1)
    return t * t * (3 - 2 * t)

def tune(base):
    if hashlib.sha256(base).hexdigest() != BASE_SHA:
        raise ValueError("Expected the preceding reviewed Skipper table")
    a = np.frombuffer(base[50:END], np.uint8).reshape(64,64,64,3).astype(float)
    n = np.arange(64) * 255 // 63
    r,g,b = np.meshgrid(n,n,n,indexing="ij")
    y = (54*r+183*g+19*b)/256
    span = np.maximum.reduce([r,g,b])-np.minimum.reduce([r,g,b])
    brown = (ramp((r-g-4)/12)*ramp((g-b-3)/12)*ramp((y-10)/24)*
             ramp((140-y)/45)*ramp((span-5)/10)*ramp((110-span)/30))
    cloth = (ramp((r-g-5)/15)*ramp((g-b-2)/9)*ramp((y-65)/22)*
             ramp((142-y)/24)*ramp((48-(g-b))/20)*ramp((80-span)/25))
    red = (ramp((r-g-28)/30)*ramp((r-b-30)/30)*ramp((y-23)/25)*
           ramp((180-y)/45)*ramp((g-b+9)/12)*ramp((35-(g-b))/18))
    out = a + brown[...,None]*[6,-3,2] + cloth[...,None]*[2,2,8] + red[...,None]*[6,2,-6]
    out = np.clip(np.rint(out),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=12
    result = base[:50]+out.tobytes()+base[END:]
    assert len(result)==len(base)
    assert hashlib.sha256(result).hexdigest()==EXPECTED_SHA
    return result

def main():
    p=argparse.ArgumentParser()
    p.add_argument("previous",type=Path)
    p.add_argument("output",type=Path)
    args=p.parse_args()
    args.output.write_bytes(tune(args.previous.read_bytes()))

if __name__=="__main__":
    main()
