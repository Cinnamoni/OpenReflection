# SPDX-License-Identifier: GPL-3.0-only
"""Synthetic OpenReflection desktop benchmarks. No user workspace or third-party images."""
import argparse
import base64
import json
import math
import os
from pathlib import Path
import statistics
import struct
import subprocess
import tempfile
import time
import zlib

ROOT = Path(__file__).resolve().parents[1]
# Initial Windows 2022 runner sample, workflow run 53137033455.
BASE = {
    # UI samples from run 53137597793, captured before the teardown fix.
    "home_widget_ms": 1115.672,
    "library1000_ms": 661.699,
    "scroll_step_ms": 46.971000000000004,
    "scroll_step_ms_p95": 61.51,
    "backend_ready_ms": 210.2,
    "backup_bytes": 87718,
    "backup_ms": 23.407,
    "balanced_ms": 998.125,
    "batch4_ms": 2950.741,
    "collage12_ms": 3147.054,
    "collage_peak_mib": 218.516,
    "images_per_minute": 81.336,
    "preview_ms": 38.753,
    "preview_ms_p95": 64.27,
    "quality_ms": 882.191,
    "queue_write_requests": 9,
    "recovery_ms": 1020.466,
    "snapshot_binary_bytes": 633103,
    "snapshot_binary_ms": 127.908,
    "snapshot_legacy_bytes": 844098,
    "snapshot_legacy_ms": 138.226
}
clock = time.perf_counter


def png(w=1200, h=1600):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag+data))
    rows = bytearray()
    for y in range(h):
        rows.append(0)
        for x in range(w):
            rows.extend((x*255//w, y*255//h, (x//32 ^ y//32)*7 % 256))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w,h,8,2,0,0,0))
            + chunk(b"IDAT", zlib.compress(rows, 2)) + chunk(b"IEND", b""))


class Host:
    def __init__(self, home):
        cp = os.pathsep.join(str(ROOT/"build/desktop"/jar) for jar in ("openreflection-desktop.jar","json.jar"))
        self.proc = subprocess.Popen(["java","-Xmx1536m","-Djava.awt.headless=true","-Dfile.encoding=UTF-8",
            "-cp",cp,"org.openreflection.handoff.DesktopHost",str(home)],stdin=subprocess.PIPE,stdout=subprocess.PIPE)
        self.seq = 0

    def close(self):
        self.proc.stdin.close()
        try:
            if self.proc.wait(15):
                raise RuntimeError("Benchmark worker failed")
        except subprocess.TimeoutExpired:
            self.proc.kill()
            self.proc.wait()
            raise

    def call(self, name, args=None, paths=(), binary=False):
        self.seq += 1
        message = dict(id=self.seq,method=name,args=args,paths=list(map(str,paths)),binaryPreview=binary)
        self.proc.stdin.write(json.dumps(message).encode()+b"\n")
        self.proc.stdin.flush()
        header = self.proc.stdout.readline()
        if not header:
            raise RuntimeError("Renderer exited during "+name)
        row = json.loads(header)
        if row.get("id") != self.seq or "error" in row:
            raise RuntimeError(name+": "+str(row.get("error","wrong request id")))
        n = row.get("binaryPreview",0)
        result = row.get("result")
        if n:
            payload = self.proc.stdout.read(n)
            if len(payload)!=n:
                raise EOFError(name)
            result["bytes"] = payload
        self.size = len(header)+n
        return result


def bench(folder):
    metrics = {}
    def sample(name, start):
        metrics.setdefault(name,[]).append((clock()-start)*1000)
    image = folder/"fixture.png"
    image.write_bytes(png())
    home = folder/"private"
    start = clock()
    host = Host(home)
    try:
        catalog = host.call("catalog")
        host.call("settings")
        sample("backend_ready_ms",start)
        recipe = dict.fromkeys("Dither Texture Filter light distanceSim rotation flip fill x y paper Brightness Sharpness Clarity Border Exposure S-curve Red Yellow Green Cyan Blue Purple Shadows Highlights".split(),0)
        recipe.update({"Lab range":0,"Text protection":0,"PC-98":0,"zoom":1,"Saturation":100,"Contrast":100,
            "Strength":100,"Texture mix":55,"Pattern size":16,"Lanczos3":1,"Edges":-1,"Pixel size":4})
        def pick():
            if not host.call("pick",paths=[image]):
                raise RuntimeError("Import failed")
        for label, internal, colour in (("balanced","Skipper Balanced",40),("quality","Skipper Ideal",41)):
            recipe.update(Profile=catalog["Profile"].index(internal),Color=colour)
            for i in range(4):
                pick()
                start = clock()
                output = host.call("render",dict(recipe,Brightness=i),binary=True)
                if not output or not output.get("bytes"):
                    raise RuntimeError("Missing proof")
                if i:
                    sample(label+"_ms",start)
        for i in range(21):
            start = clock()
            frame = host.call("draft",dict(recipe,previewWidth=300,Brightness=i-10),binary=True)
            if not frame:
                raise RuntimeError("Missing draft")
            if i:
                sample("preview_ms",start)
        if not host.call("render",recipe,binary=True):
            raise RuntimeError("Missing approved snapshot source")
        # Request identical output through both paths, including small-image fallback.
        for binary in (False,True):
            start = clock()
            data = host.call("snapshot",binary=binary)
            sample("snapshot_"+("binary" if binary else "legacy")+"_ms",start)
            metrics["snapshot_"+("binary" if binary else "legacy")+"_bytes"]=[host.size]
            if not binary:
                original=base64.b64decode(data["__or_bytes"])
            elif data.get("bytes")!=original:
                raise RuntimeError("Binary snapshot mismatch or missing binary path")

        source=host.call("source")
        project="1700000000000000"
        if not host.call("saveProject",dict(id=project,epoch=source[3],state=json.dumps({"edit":recipe}))):
            raise RuntimeError("Save failed")
        archive=folder/"archive.zip"
        start=clock()
        host.call("workspaceSave",["projects","settings"],[archive])
        sample("backup_ms",start)
        metrics["backup_bytes"]=[archive.stat().st_size]
        host.close()
        start=clock()
        host=Host(home)
        host.call("catalog")
        host.call("settings")
        host.call("openProject",project)
        host.call("source")
        if not host.call("render",recipe,binary=True):
            raise RuntimeError("No recovered proof")
        sample("recovery_ms",start)
        jobs=[dict(source=str(image),folder=str(folder),recipe=recipe,catalog="fixture",state="Queued",output="",error="") for _ in range(4)]
        def save():
            host.call("saveDesktopBatchQueue",json.dumps(dict(version=1,jobs=jobs)))
        start=clock()
        save()
        writes=1
        for i,job in enumerate(jobs):
            for state in ("Rendering","Completed"):
                job["state"]=state
                if state=="Completed":
                    job["output"]=host.call("renderBatchItem",recipe,[image,folder])
                    if not Path(job["output"]).is_file():
                        raise RuntimeError("Missing batch output")
                if state=="Completed" and i==len(jobs)-1:
                    save()
                else:
                    host.call("desktopBatchProgressSave",dict(index=i,state=state,output=job["output"],error=""))
                writes+=1
        sample("batch4_ms",start)
        metrics["queue_write_requests"]=[writes]
        metrics["images_per_minute"]=[240000/metrics["batch4_ms"][0]]
    finally:
        if host.proc.poll() is None:
            host.close()

    # Isolate peak working set from prior render and backup workloads.
    host=Host(folder/"collage")
    try:
        host.call("catalog")
        start=clock()
        rows=host.call("photos",True,[image]*12)
        if len(rows)!=12:
            raise RuntimeError("Expected twelve photos")
        for row in rows:
            host.call("collageCrop",dict(id=row["id"],left=0,top=0,right=1,bottom=1,scale=.25),binary=True)
        sample("collage12_ms",start)
        if os.name=="nt":
            peak=subprocess.check_output(["powershell.exe","-NoProfile","-Command",
                "(Get-Process -Id %d).PeakWorkingSet64"%host.proc.pid],text=True)
            metrics["collage_peak_mib"]=[int(peak)/1048576]
    finally:
        host.close()
    return metrics


def report(samples, baseline):
    result={}
    for key,values in samples.items():
        result[key]=statistics.median(values)
        if len(values)>=20:
            result[key+"_p95"]=sorted(values)[math.ceil(.95*len(values))-1]
    lines=["### OpenReflection synthetic benchmarks","","| Metric | Value | Baseline | Change |","|---|---:|---:|---:|"]
    for key,value in sorted(result.items()):
        ref=baseline.get(key)
        change=(value/ref-1)*100 if ref else None
        if ref and (change < -20 if key=="images_per_minute" else change>25):
            print(f"::warning::{key} changed by {change:+.1f}% against the initial runner reference")
        lines.append(f"| {key} | {value:.2f} | {ref or '—'} | "+(f"{change:+.1f}%" if ref else "new")+" |")
    print("OR_METRICS "+json.dumps({k:round(v,3) for k,v in result.items()},sort_keys=True))
    if os.getenv("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"],"a",encoding="utf8") as f:
            f.write("\n".join(lines)+"\n")
    return result


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--ui",action="store_true")
    args=parser.parse_args()
    if args.ui:
        run=subprocess.run(["flutter","test","--no-pub","--reporter","expanded","scripts/performance_ui_test.dart"],
            stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
        print(run.stdout)
        run.check_returncode()
        line=next(l for l in run.stdout.splitlines() if "OR_UI " in l)
        samples=json.loads(line.split("OR_UI ",1)[1])
    else:
        with tempfile.TemporaryDirectory(prefix="or-benchmark-") as root:
            samples=bench(Path(root))
    report(samples,BASE)
