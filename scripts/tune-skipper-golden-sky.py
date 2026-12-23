#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Bounded independent golden/yellow and turquoise sky tone correction."""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "4fb5009fb17aa5bc848c6f5303691e073eb39c8c9c914da8b8017bc71a1887fe"
EXPECTED_SHA = "a162b6d25faad34ef3bf74d35f3d920981cdb157b70f3422973e746b1ee20914"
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
    gold=(ramp((g-b-30)/26)*ramp((r-g-1)/14)*ramp((65-(r-g))/22)*
          ramp((y-85)/35)*ramp((238-y)/28)*ramp((220-span)/30))
    sky=(ramp((g-r-5)/16)*ramp((b-r-10)/18)*ramp((b-g+12)/25)*
         ramp((y-105)/30)*ramp((220-y)/23)*ramp((100-span)/27))
    out=np.clip(np.rint(a+gold[...,None]*[3,20,4]+sky[...,None]*[13,20,13]),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=20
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
