#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Bounded independent high-key sky, rose cloud and muted warm-grass revision."""
import argparse
import hashlib
from pathlib import Path
import numpy as np

BASE_SHA = "2ac4dbd3ec878682a66a317c822816f21bce8cae0655c6b3ad6295532872cb57"
EXPECTED_SHA = "4fb5009fb17aa5bc848c6f5303691e073eb39c8c9c914da8b8017bc71a1887fe"
END = 50 + 3 * 64 ** 3

def ramp(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)

def tune(base):
    if hashlib.sha256(base).hexdigest()!=BASE_SHA:
        raise ValueError("Expected the preceding reviewed Skipper grid")
    a=np.frombuffer(base[50:END],np.uint8).reshape(64,64,64,3).astype(float)
    n=np.arange(64)*255//63
    r,g,b=np.meshgrid(n,n,n,indexing="ij")
    y=(54*r+183*g+19*b)/256
    span=np.maximum.reduce([r,g,b])-np.minimum.reduce([r,g,b])
    cloud=(ramp((r-g-5)/12)*ramp((b-g-3)/12)*ramp((80-span)/24)*
           ramp((y-165)/25)*ramp((250-y)/20))
    sky=(ramp((b-r-10)/20)*ramp((b-g-8)/15)*ramp((y-130)/30)*
         ramp((240-y)/25)*ramp((125-span)/30))
    lavender=(ramp((b-g-5)/11)*ramp((b-r+8)/20)*ramp((80-span)/25)*
              ramp((y-151)/25)*ramp((240-y)/25)*ramp((r-g+3)/9))
    grass=(ramp((r-g-14)/13)*ramp((70-(r-g))/18)*ramp((g-b+8)/12)*
           ramp((30-(g-b))/13)*ramp((y-50)/18)*ramp((133-y)/24))
    out=a+cloud[...,None]*[10,6,14]+sky[...,None]*[9,13,12]+lavender[...,None]*[8,8,14]+grass[...,None]*[-6.5,3,4.5]
    dif=out-a
    fac=np.minimum(1,20/np.maximum(1e-6,np.abs(dif).max(-1)))
    out=np.clip(np.rint(a+dif*fac[...,None]),0,255).astype(np.uint8)
    assert np.array_equal(out[span<=5],a[span<=5])
    assert np.max(np.abs(out.astype(float)-a))<=20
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
