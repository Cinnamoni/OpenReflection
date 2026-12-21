#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Generate a bounded Skipper derivative of an OpenReflection camera EI41 LUT.

Uses paper-relative RGB interpreted as sRGB for perceptual regularisation. It does
not infer physical measurements from the baked calibration. The optional
renderer fit uses the unchanged pigment anchors, not a new pigment model.
"""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.interpolate import RegularGridInterpolator
from scipy.spatial import ConvexHull

N=64
CELLS=N**3
END=50+3*CELLS
AXIS=np.arange(N)*255//63
RGB=np.stack(np.meshgrid(AXIS,AXIS,AXIS,indexing='ij'),axis=-1).astype(float)
Y=RGB@np.array([54,183,19])/256
SPAN=np.ptp(RGB,axis=-1)
R,G,B=np.moveaxis(RGB,-1,0)
M1=np.array([[.4122214708,.5363325363,.0514459929],[.2119034982,.6806995451,.1073969566],[.0883024619,.2817188376,.6299787005]])
M2=np.array([[.2104542553,.7936177850,-.0040720468],[1.9779984951,-2.4285922050,.4505937099],[.0259040371,.7827717662,-.8086757660]])
I1=np.linalg.inv(M1)
I2=np.linalg.inv(M2)
def ramp(x):
    x=np.clip(x,0,1)
    return x*x*(3-2*x)
def lab(rgb):
    v=np.clip(rgb/255,0,1)
    lin=np.where(v<=.04045,v/12.92,((v+.055)/1.055)**2.4)
    return np.cbrt(lin@M1.T)@M2.T
def linear(lab):
    return ((lab@I2.T)**3)@I1.T
def compress(lab_value):
    """Retain L/hue. Reduce chroma along the same OKLab ray only if needed."""
    v=lab_value.copy()
    v[...,0]=np.clip(v[...,0],0,1)
    lin=linear(v)
    bad=np.any((lin<-1e-8)|(lin>1+1e-8),axis=-1)
    if bad.any():
        t=v[bad].copy()
        lo=np.zeros(len(t));hi=np.ones(len(t))
        for _ in range(19):
            mid=(lo+hi)/2
            cand=t.copy();cand[:,1:]*=mid[:,None]
            l=linear(cand)
            ok=np.all((l>=-1e-10)&(l<=1+1e-10),axis=-1)
            lo=np.where(ok,mid,lo);hi=np.where(ok,hi,mid)
        t[:,1:]*=lo[:,None]
        v[bad]=t
    lin=np.clip(linear(v),0,1)
    return 255*np.where(lin<=.0031308,12.92*lin,1.055*lin**(1/2.4)-.055)
def read(path):
    b=Path(path).read_bytes()
    if len(b)!=END+CELLS or struct.unpack_from('<6I',b)!=(0x31344945,1,6,18,3*CELLS,CELLS):
        raise ValueError('Invalid EI41 LUT')
    magic,flags=struct.unpack_from('<2I',b,24)
    if magic!=0x3143524f or flags not in (1,3,7):
        raise ValueError('Expected a guarded OpenReflection camera LUT')
    if max(b[END:])>5:raise ValueError('Invalid selector')
    grid=np.frombuffer(b[50:END],np.uint8).reshape(N,N,N,3).astype(float)
    return b,grid
def package(original,grid,path):
    b=bytearray(original)
    struct.pack_into('<I',b,28,7)
    b[50:END]=np.floor(np.clip(grid,0,255)+.5).astype(np.uint8).tobytes()
    Path(path).write_bytes(b)
    assert bytes(b[32:50])==original[32:50] and bytes(b[END:])==original[END:]
    return np.frombuffer(b[50:END],np.uint8).reshape(N,N,N,3).astype(float)
def bounded(candidate,cam,limit=12):
    delta=candidate-cam
    k=np.minimum(1,limit/np.maximum(1e-8,np.max(np.abs(delta),axis=-1)))
    return np.clip(cam+delta*k[...,None],0,255)
def perceptual(cam,std):
    cl,sl=lab(cam),lab(std)
    residual=cl-sl
    # Smooth only the correction, not the source table or the underlying look.
    sm=gaussian_filter(residual,sigma=(.85,.85,.85,0),mode='nearest')
    smooth=.45*(sm-residual)
    smooth[...,0]=np.clip(smooth[...,0],-.008,.008)
    smooth[...,1:]=np.clip(smooth[...,1:],-.005,.005)
    # Exact diagonal neutral; gradually release at the edges of the neutral band.
    neutral=ramp(SPAN/19)
    skin=(ramp((R-G-3)/18)*ramp((R-B-4)/22)*ramp((G-B+24)/24)
          *(1-ramp((R-G-70)/45))*(1-ramp((G-B-32)/34)))
    pastel=ramp((Y-95)/60)*(1-ramp((SPAN-38)/65))*neutral
    rose=ramp((R-G-4)/25)*ramp((B-G-3)/23)*(1-ramp((SPAN-75)/80))
    # Where the camera fit has flattened a channel, partially restore gradients
    # from Standard as a prior. No extrapolation of nonexistent raw patch data.
    floor=np.max((1-ramp(cam/23))*ramp(std/22),axis=-1)
    ceiling=np.max((1-ramp((255-cam)/23))*ramp((255-std)/22),axis=-1)
    clipped=np.maximum(floor,ceiling)
    red=ramp((R-G-55)/60)*ramp((R-B-55)/60)*(1-ramp((B-G-5)/38))
    suppress=np.clip(.35*clipped+.10*skin+.09*pastel+.08*rose+.10*red,0,.47)
    target=sl+residual+smooth
    # Chroma/hue changes are residual attenuation, never a global saturation gain.
    target[...,1:]=sl[...,1:]+(target[...,1:]-sl[...,1:])*(1-suppress[...,None])
    target[...,1:]*=neutral[...,None]+(1-neutral[...,None])*.96
    # Restore a controlled fraction of negative camera lightness residual in
    # compressed midtones; no lift at the black or paper white endpoints.
    mid=ramp((Y-55)/60)*(1-ramp((Y-180)/65))
    lift=(.30+.11*skin+.07*pastel)*mid
    target[...,0]+=np.maximum(0,sl[...,0]-cl[...,0])*lift
    # A modest shared lightness correction for clipped chromatic nodes.
    target[...,0]+=np.maximum(0,sl[...,0]-cl[...,0])*.10*clipped*neutral
    rgb=compress(target)
    rgb=bounded(rgb,cam,limit=10)
    # Suppress quantisation ripple in the correction field after gamut compression.
    field=rgb-std
    rgb=bounded(std+.2*field+.8*gaussian_filter(field,sigma=(1.2,1.2,1.2,0),mode="nearest"),cam)
    # A monotone neutral tone curve based on the calibrated diagonal. This
    # also prevents tiny numerical OKLab roundoff from colouring neutral nodes.
    ii=np.arange(N)
    diag=cam[ii,ii,ii,0]
    nd=rgb[ii,ii,ii].mean(axis=-1)
    nd=np.maximum.accumulate(np.clip(nd,diag-2,diag+10))
    nd[0]=0;nd[-1]=255
    rgb[ii,ii,ii]=nd[:,None]
    rgb[0,0,0]=0;rgb[-1,-1,-1]=255
    return rgb
def sample(grid,probes):
    f=RegularGridInterpolator((AXIS,)*3,grid)
    return np.floor(f(probes)+.5)
def hull_gate(grid,palette):
    hull=ConvexHull(palette)
    a,b=hull.equations[:,:3],hull.equations[:,3]
    distance=np.max(grid@a.T+b,axis=-1)
    # Do not chase unachievable targets or the exact black-white neutral ramp.
    return ramp((6-distance)/12)
def render(cmd,lut,probes,work,tag):
    path=work/(tag+'.rgb');out=work/(tag+'.mean')
    path.write_bytes(np.asarray(probes,dtype=np.uint8).tobytes())
    subprocess.run(cmd+[str(lut),str(path),str(out)],check=True)
    return np.fromfile(out,dtype='>f8').reshape(-1,3)
def error(ref,printed,weight):
    e=np.linalg.norm(lab(ref)-lab(printed),axis=-1)
    return float(np.sum(weight*e)/max(1e-12,weight.sum()))
def metrics(cam,std,grid):
    diagonal=grid[np.arange(N),np.arange(N),np.arange(N)]
    interior=(RGB>0).all(-1)&(RGB<255).all(-1)
    new_zero=lambda g:int(np.sum(interior&np.any((g==0)&(std>0),axis=-1)))
    step=lambda g:float(np.mean([np.mean(np.square(np.diff(g,axis=k,n=2))) for k in range(3)]))
    residual=lambda g:float(np.mean([np.mean(np.square(np.diff(g-std,axis=k,n=2))) for k in range(3)]))
    return dict(nodes=CELLS,interior_nodes=int(interior.sum()),
        new_clipped_interior_before=new_zero(cam),new_clipped_interior_after=new_zero(grid),
        correction_curvature_before=residual(cam),correction_curvature_after=residual(grid),
        target_curvature_before=step(cam),target_curvature_after=step(grid),
        mean_abs_rgb_change=float(np.abs(grid-cam).mean()),
        max_rgb_change=int(np.abs(grid-cam).max()),
        neutral_axis_max_spread=int(np.ptp(diagonal,axis=-1).max()),
        neutral_axis_reversals=int(np.sum(np.diff(diagonal[:,0])<0)),
        neutral_axis={str(AXIS[i]):[int(cam[i,i,i,0]),int(grid[i,i,i,0])] for i in [0,8,16,20,24,28,32,40,48,56,63]})
def main():
    p=argparse.ArgumentParser()
    p.add_argument('camera',type=Path);p.add_argument('standard',type=Path)
    p.add_argument('output',type=Path)
    p.add_argument('--work',type=Path,required=True)
    p.add_argument('--bench-classpath',required=True)
    args=p.parse_args();work=args.work;work.mkdir(parents=True,exist_ok=True)
    original,cam=read(args.camera);base,std=read(args.standard)
    if original[32:50]!=base[32:50] or original[END:]!=base[END:]:raise ValueError('Expected Standard pigment anchors and selectors')
    palette=np.frombuffer(original[32:50],np.uint8).reshape(6,3).astype(float)
    stage=work/'perceptual.bin'
    desired=package(original,perceptual(cam,std),stage)
    cmd=['java','-cp',args.bench_classpath,'org.openreflection.handoff.SkipperBench']
    # Learn a bounded residual on a 9^3 source lattice and select its strength
    # using disjoint samples. Only achievable colours participate in the fit.
    train_axis=AXIS[np.rint(np.linspace(0,63,9)).astype(int)]
    train=np.stack(np.meshgrid(train_axis,train_axis,train_axis,indexing='ij'),axis=-1).reshape(-1,3)
    train_ref=sample(desired,train)
    observed=render(cmd,stage,train,work,'train')
    gate=hull_gate(desired,palette)*ramp((SPAN-10)/25)*ramp((Y-55)/38)*(1-ramp((Y-210)/45))
    train_weight=RegularGridInterpolator((AXIS,)*3,gate)(train)
    err=np.clip(train_ref-observed,-9,9)
    sample_weight=train_weight.reshape(9,9,9)
    support=gaussian_filter(sample_weight,1,mode='nearest')
    field=gaussian_filter((err*train_weight[:,None]).reshape(9,9,9,3),sigma=(1,1,1,0),mode='nearest')/np.maximum(.07,support[...,None])
    pred=RegularGridInterpolator((train_axis,)*3,field)(RGB)
    pred=np.clip(pred,-4,4)*gate[...,None]
    # Never modify the neutral diagonal, endpoints or the deep-shadow fallback.
    hold_axis=AXIS[np.arange(4,64,8)]
    hold=np.stack(np.meshgrid(hold_axis,hold_axis,hold_axis,indexing='ij'),axis=-1).reshape(-1,3)
    rng=np.random.default_rng(201261)
    # A second evaluation includes mixed warm/cool colours and muted pastels.
    test=rng.integers(0,256,size=(720,3))
    evaluated=[]
    def run_evaluation(probes,tag):
        ref=sample(desired,probes)
        weight=RegularGridInterpolator((AXIS,)*3,gate)(probes)
        initial=render(cmd,stage,probes,work,tag+'_base')
        baseline=error(ref,initial,weight)
        return ref,weight,baseline
    ref,weight,baseline=run_evaluation(hold,'validation')
    best=(baseline,0.,desired)
    for strength in [.5,1.0]:
        path=work/f'candidate_{strength}.bin'
        grid=package(original,bounded(desired+strength*pred,cam),path)
        measured=render(cmd,path,hold,work,f'validation_{strength}')
        score=error(ref,measured,weight);evaluated.append([strength,score])
        if score<best[0]:best=score,strength,grid
    # Reject a candidate if the second, untouched set regresses.
    tref,tw,tbase=run_evaluation(test,'test')
    tscore=tbase
    if best[1]>0:
        path=work/'selected.bin';package(original,best[2],path)
        tobs=render(cmd,path,test,work,'test_candidate')
        tscore=error(tref,tobs,tw)
        if tscore>=tbase:best=(baseline,0.,desired);tscore=tbase
    grid=package(original,best[2],args.output)
    result=metrics(cam,std,grid)
    result.update(input_sha256=hashlib.sha256(original).hexdigest(),output_sha256=hashlib.sha256(args.output.read_bytes()).hexdigest(),
        validation_oklab_before=baseline,validation_oklab_after=best[0],test_oklab_before=tbase,test_oklab_after=tscore,
        dither_fit_strength=best[1],validation_candidates=evaluated,training_patches=len(train),validation_patches=len(hold),test_patches=len(test))
    assert result['neutral_axis_max_spread']==result['neutral_axis_reversals']==0
    assert result['max_rgb_change']<=12
    assert result['new_clipped_interior_after']<result['new_clipped_interior_before']
    assert result['correction_curvature_after']<result['correction_curvature_before']
    (work/'metrics.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result,indent=2))
if __name__=='__main__':main()
