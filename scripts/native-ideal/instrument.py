# SPDX-License-Identifier: GPL-3.0-only
"""Create benchmark-only copies. Never edit the Android sources."""
from pathlib import Path
import sys
root, target = map(Path, sys.argv[1:])
package = Path('org/openreflection/handoff')
def inject(name, signature, body):
    text = (root/package/name).read_text()
    assert text.count(signature) == 1
    (target/name).write_text(text.replace(signature, signature+'\n'+body))
inject('Panel.java','byte[] diffuse(int[] pixels,int strength,int edge,int w,boolean mapped,boolean mono){',
    '  if(NativeIdeal.enabled && !mapped && !mono && strength==100 && edge==0 && this==Skipper.ideal()) return NativeIdeal.raster(pixels,data,w);')
inject('IdealYellowFeedback.java','static int[] artifacts(int[] source,byte[] packed,int w,int h){',
    '  if(NativeIdeal.enabled)return NativeIdeal.counters(source,packed,w,h,false);')
inject('IdealWarmDusk.java','static int[] warmSpots(int[] p,byte[] raw){',
    '  if(NativeIdeal.enabled)return NativeIdeal.counters(p,raw,1,p.length,true);')
