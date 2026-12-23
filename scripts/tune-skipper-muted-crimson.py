#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Independent small correction for saturated warm red midtones."""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "26938460034f937c2940e30f4afbe7c672a78cd88553298650ef6c7a5dc00578"
EXPECTED_SHA = "98befb5b8d14604874039ab790ed9a66b5f506e71d7425b199916de8ba4d32cf"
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
    red=(ramp((r-g-48)/25)*ramp((r-b-36)/25)*ramp((y-65)/20)*
         ramp((155-y)/25)*ramp((225-span)/30)*ramp((45-abs(g-b))/15))
    out=np.clip(np.rint(a+red[...,None]*[-3,0,1]),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=3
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
