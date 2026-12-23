#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Independent, bounded copper, mauve, rose and violet midtone calibration.

Only the preceding reviewed Skipper grid is read. Constants were selected
from software render comparisons; no vendor grid or private image is used.
"""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "eadd4ec8217d9357c1982be40654be7a3543db37ce086b3cb7e734c88bd3ca84"
EXPECTED_SHA = "2ac4dbd3ec878682a66a317c822816f21bce8cae0655c6b3ad6295532872cb57"
END = 50 + 3 * 64 ** 3

def ramp(x):
    t = np.clip(x, 0, 1)
    return t * t * (3 - 2 * t)

def tune(base):
    if hashlib.sha256(base).hexdigest() != BASE_SHA:
        raise ValueError("Expected the preceding reviewed Skipper table")
    a = np.frombuffer(base[50:END],np.uint8).reshape(64,64,64,3).astype(float)
    n = np.arange(64)*255//63
    r,g,b = np.meshgrid(n,n,n,indexing="ij")
    y = (54*r+183*g+19*b)/256
    span = np.maximum.reduce([r,g,b])-np.minimum.reduce([r,g,b])
    skin = (ramp((r-g-5)/10)*ramp((45-(r-g))/15)*ramp((b-g-1)/8)*
            ramp((40-(b-g))/14)*ramp((y-75)/30)*ramp((183-y)/22)*ramp((span-5)/9))
    pink = (ramp((r-g-25)/25)*ramp((b-g-6)/12)*ramp((r-b+5)/10)*
            ramp((100-(r-g))/25)*ramp((y-45)/30)*ramp((174-y)/22)*ramp((55-(b-g))/20))
    violet = (ramp((b-r-5)/14)*ramp((b-g-5)/14)*ramp((85-span)/30)*
              ramp((y-55)/25)*ramp((160-y)/30)*ramp((r-g+4)/9))
    hair = (ramp((r-g-12)/15)*ramp((70-(r-g))/18)*ramp((b-g+9)/9)*
            ramp((12-(b-g))/9)*ramp((y-65)/20)*ramp((152-y)/20))
    out = a + skin[...,None]*[8,16,9] + pink[...,None]*[8,11,18] + violet[...,None]*[6,8,4] + hair[...,None]*[9,8,8]
    out = np.clip(np.rint(out),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=19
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
