#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Independently calibrated gentle crimson and gold luminance refinement."""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "3eed9a71ba01cb2fd67848fa1734538c354248ca3615ba4d30c9836c56a8a2f7"
EXPECTED_SHA = "26938460034f937c2940e30f4afbe7c672a78cd88553298650ef6c7a5dc00578"
END = 50 + 3 * 64 ** 3

def ramp(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)

def tune(data):
    if hashlib.sha256(data).hexdigest()!=BASE_SHA:
        raise ValueError("Expected preceding independently calibrated Skipper table")
    a=np.frombuffer(data[50:END],np.uint8).reshape(64,64,64,3).astype(float)
    n=np.arange(64)*255//63
    r,g,b=np.meshgrid(n,n,n,indexing="ij")
    y=(54*r+183*g+19*b)/256
    span=np.maximum.reduce([r,g,b])-np.minimum.reduce([r,g,b])
    red=(ramp((r-g-35)/40)*ramp((r-b-25)/35)*ramp((y-28)/20)*
         ramp((140-y)/30)*ramp((250-span)/30))
    gold=(ramp((r-g-4)/12)*ramp((g-b-25)/28)*ramp((y-130)/30)*
          ramp((245-y)/20)*ramp((245-span)/35))
    out=np.clip(np.rint(a+red[...,None]*[3,2,1]+gold[...,None]*[4,0,-1]),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=4
    assert all(np.array_equal(out[i,j,k],a[i,j,k]) for i in (0,63) for j in (0,63) for k in (0,63))
    result=data[:50]+out.tobytes()+data[END:]
    assert len(result)==len(data)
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
