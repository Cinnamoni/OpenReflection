#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Mild, localized sage-green target recovery from the reviewed Skipper grid.

Only independent image-space comparisons were used to choose coefficients.
The vendor table, photos and reference images are never used by this script.
"""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "2c6885028b229b8fe15fed419bfe480b01a20e07028f6d293c5be92873ca0b2a"
EXPECTED_SHA = "94bb1416fefaa8c5b8c32f0876efae3711cf2371262ec217b0b0c8290bbec893"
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
    l = (54*r+183*g+19*b)/256
    span = np.maximum.reduce([r,g,b])-np.minimum.reduce([r,g,b])
    # Fade in only for muted green source colours; preserve all nodes
    # used by trilinear interpolation on the entire neutral axis.
    mask = (ramp((g-r-1)/4) * ramp((g-b-1)/5) * ramp((64-span)/25) *
            ramp((l-68)/35) * ramp((238-l)/26) * ramp((span-5)/7))
    y = a @ np.array([54,183,19]) / 256
    dy = np.clip((l-y)*.85,0,24)*mask
    out = y[...,None] + (a-y[...,None])*(1-.30*mask[...,None]) + dy[...,None]
    delta = out-a
    factor = np.minimum(1,24/np.maximum(1e-6,np.abs(delta).max(-1)))
    out = np.clip(np.rint(a+delta*factor[...,None]),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=24
    result=base[:50]+out.tobytes()+base[END:]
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
