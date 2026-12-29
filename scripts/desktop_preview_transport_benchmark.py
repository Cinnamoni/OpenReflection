#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Compare the current JSON/base64 wire shape to a file-backed native mapping.

Run from any directory: python scripts/desktop_preview_transport_benchmark.py
Uses only stdlib + Java 17+ with the compiler module. No app data or network.
"""
import argparse
import base64
import hashlib
import json
import mmap
import os
import platform
from pathlib import Path
import statistics
import subprocess
import tempfile
import time
import tracemalloc


def run(iterations, java):
    producer = Path(__file__).resolve().parent / "benchmarks" / "PreviewTransport.java"
    with tempfile.TemporaryDirectory(prefix="openreflection-transport-") as temp:
        backing = Path(temp) / "preview-buffer"
        with backing.open("wb") as f:
            f.truncate(8 * 1024 * 1024)
        process = subprocess.Popen(
            [java, str(producer), str(backing)],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE,
        )
        try:
            size_text, digest = process.stdout.readline().decode("ascii").split()
            size = int(size_text)
            with backing.open("rb") as f, mmap.mmap(f.fileno(), size, access=mmap.ACCESS_READ) as shared:
                def one(mode):
                    start = time.perf_counter_ns()
                    process.stdin.write((mode + "\n").encode("ascii"))
                    process.stdin.flush()
                    line = process.stdout.readline()
                    reply = json.loads(line)
                    if mode == "pipe":
                        payload = base64.b64decode(reply["__or_bytes"], validate=True)
                    else:
                        if reply["mapped"] != size:
                            raise AssertionError("Mapping length mismatch")
                        # Flutter's byte-based decoder needs an owned buffer.
                        # Include that copy; do not credit an unsafe zero-copy view.
                        payload = shared[:size]
                    if len(payload) != size or hashlib.sha256(payload).hexdigest() != digest:
                        raise AssertionError("Preview bytes changed")
                    return (time.perf_counter_ns() - start) / 1e6, len(line)

                for _ in range(5):
                    for mode in ("pipe", "mapped"):
                        one(mode)
                times = {"pipe": [], "mapped": []}
                wire = {}
                for i in range(iterations):
                    for mode in (("pipe","mapped") if i % 2 == 0 else ("mapped","pipe")):
                        ms, wire[mode] = one(mode)
                        times[mode].append(ms)
                result = {}
                for mode, samples in times.items():
                    tracemalloc.start()
                    try:
                        for _ in range(5):
                            one(mode)
                        _, peak = tracemalloc.get_traced_memory()
                    finally:
                        tracemalloc.stop()
                    ordered = sorted(samples)
                    p95 = ordered[max(0, (95 * len(ordered) + 99) // 100 - 1)]
                    result[mode] = {
                        "median_ms": round(statistics.median(samples), 3),
                        "p95_ms": round(p95, 3),
                        "throughput_mib_s": round(size * iterations / (sum(samples) / 1000) / 2**20, 2),
                        "response_bytes": wire[mode],
                        "consumer_python_traced_peak_bytes": peak,
                    }
                return {"platform": platform.platform(), "java": subprocess.check_output(
                    [java, "-version"], stderr=subprocess.STDOUT, text=True).splitlines()[0],
                    "iterations": iterations, "png_bytes": size, "sha256": digest, "results": result}
        finally:
            if process.poll() is None:
                try:
                    process.stdin.write(b"quit\n")
                    process.stdin.flush()
                    process.wait(timeout=10)
                except (BrokenPipeError, subprocess.TimeoutExpired):
                    process.kill()
                    process.wait()
            process.stdin.close()
            process.stdout.close()
            if process.returncode:
                raise RuntimeError(f"Benchmark producer failed ({process.returncode})")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--iterations", type=int, default=40)
    parser.add_argument("--java", default=os.environ.get("JAVA", "java"))
    args = parser.parse_args()
    if not 5 <= args.iterations <= 1000:
        parser.error("iterations must be 5–1000")
    print(json.dumps(run(args.iterations, args.java), indent=2))
