#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Independent orange dusk correction for oversaturated red-biased midtones."""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "0519ff34052dec2b37b63b2ed3911c911613fc1894d9c4774a0ede82b0c4c45d"
EXPECTED_SHA = "02c8de281b1e3217f33da9d5f8ac798f4f2cfe88cecc21218ff503ea9ea3e46d"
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
    warm=(ramp((r-g-35)/25)*ramp((g-b-8)/16)*ramp((y-55)/26)*
          ramp((205-y)/36)*ramp((220-span)/35))
    out=np.clip(np.rint(a+warm[...,None]*[-2,8,3]),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=8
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
