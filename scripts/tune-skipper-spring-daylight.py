#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Independent bounded daylight pink, warm skin and blue-green lift."""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "a438216ba7e6f15abbf52bf8a4780a51e7d814994416a5c6164eb4e02513950f"
EXPECTED_SHA = "0519ff34052dec2b37b63b2ed3911c911613fc1894d9c4774a0ede82b0c4c45d"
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
    rose=(ramp((r-g-9)/15)*ramp((b-g-5)/12)*ramp((y-110)/25)*
          ramp((248-y)/22)*ramp((140-span)/32))
    warm=(ramp((r-g-7)/13)*ramp((53-(r-g))/18)*ramp((g-b+5)/11)*
          ramp((35-(g-b))/12)*ramp((y-90)/35)*ramp((247-y)/23)*ramp((100-span)/25))
    blue=(ramp((g-r-8)/16)*ramp((b-r-17)/24)*ramp((b-g+3)/20)*
          ramp((y-55)/27)*ramp((175-y)/28)*ramp((230-span)/45))
    out=np.clip(np.rint(a+rose[...,None]*[9,5,16]+warm[...,None]*[1,11,8]+blue[...,None]*[5,18,12]),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=18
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
