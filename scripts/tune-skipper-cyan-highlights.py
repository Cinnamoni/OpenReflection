#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Independent bounded lift for pale cyan highlights."""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "a162b6d25faad34ef3bf74d35f3d920981cdb157b70f3422973e746b1ee20914"
EXPECTED_SHA = "a438216ba7e6f15abbf52bf8a4780a51e7d814994416a5c6164eb4e02513950f"
END = 50 + 3 * 64 ** 3

def ramp(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)

def tune(data):
    if hashlib.sha256(data).hexdigest()!=BASE_SHA:
        raise ValueError("Expected preceding reviewed Skipper table")
    a=np.frombuffer(data[50:END],np.uint8).reshape(64,64,64,3).astype(float)
    n=np.arange(64)*255//63
    r,g,b=np.meshgrid(n,n,n,indexing="ij")
    y=(54*r+183*g+19*b)/256
    span=np.maximum.reduce([r,g,b])-np.minimum.reduce([r,g,b])
    cyan=(ramp((g-r-4)/12)*ramp((b-r-8)/15)*ramp((35-(b-g))/16)*
          ramp((y-132)/25)*ramp((255-y)/19)*ramp((105-span)/30))
    out=np.clip(np.rint(a+cyan[...,None]*[1,9,9]),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=9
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
