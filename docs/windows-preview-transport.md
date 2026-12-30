# Preview transport experiment

Baseline: main 5ae83601b24e39f5f40e7a779fb767820762db68, DesktopHost JSON response with `__or_bytes` Base64 and DesktopWorker decoding it into an owned byte buffer. This is a transport microbenchmark and does not alter the app.

Run `python scripts/desktop_preview_transport_benchmark.py --iterations 40` with a Java 17+ JDK and Python 3. The Java producer generates a deterministic 1200 × 1600 six-colour PNG. An independent consumer receives the same encoded PNG through either the existing JSON/base64 response shape or a native file-backed shared mapping created by Java FileChannel.map and opened by the consumer with mmap. The parent gives the temporary mapping path to the process on launch. A request/response handshake prevents overlapping writers and reads, and the consumer copies mapped bytes into an owned buffer before hashing, as a byte-oriented decoder would need. Every trial checks size and SHA-256. A private temporary directory is removed after the producer exits.

Five warm-up pairs precede alternating-order timed pairs. Timing covers request, Java encoding or mapped write, reply, consumer decode/copy and hash. Reported throughput is payload bytes divided by summed round-trip latency. The separate five-trial tracemalloc peak measures Python allocations only. The response-byte measure excludes the request and OS buffering. The pipe requires Base64 materialization and decoding; the mapped version performs one explicit Java buffer write and one consumer copy, but kernel/VM internal copies and allocations are not instrumented.

## Local baseline experiment

Linux x86-64, Java 21.0.13.1, 40 timed pairs, 795,107 PNG bytes. SHA-256 `e90d4dc22c4edb76cb1894114cb11f8fb14f916b12550c548576f70b92f0af37`.

| Transport | Median round trip | p95 | Payload throughput | Reply bytes | Python traced peak |
|---|---:|---:|---:|---:|---:|
| JSON/Base64 | 5.908 ms | 8.520 ms | 120.25 MiB/s | 1,060,162 | 3,975,821 |
| Mapped | 0.763 ms | 0.985 ms | 1,013.81 MiB/s | 18 | 795,475 |

The mapping is promising here. This does not measure the Flutter decoder, actual Dart allocations or Java heap/RSS, PNG rendering, GPU upload, overall editor frame time, Windows file mapping overhead, or antivirus interference. No production transport change is justified solely by this result. Repeat on Windows with the pinned JDK, add a real Flutter consumer and verify cancellation, renderer exit, stale generations, memory pressure and ownership before adopting a new path. The existing transport remains authoritative.


## Actual Windows DesktopHost → Dart measurement (claim #675)

The later #668 streaming encoder is the baseline here, not the older whole-size
Java Base64-string/JSON benchmark above. PR CI runs the actual DesktopHost
reply code in an isolated benchmark-only process, using the production legacy
Dart UTF-8/line/JSON/base64 pipeline and the candidate raw-frame parser. The host
pre-encodes three reproducible synthetic six-ink PNGs (300×400, two 1200×1600
textures) and sends the same bytes and metadata in both modes. Five warmups,
40 alternating-order pairs per fixture; every pair checks every byte. Timing
includes the request and pipe traffic through the owned Dart byte buffer,
excluding PNG rendering and parity comparison. Real Java thread allocation
counters are sampled around each writer. Dart RSS is combined for both modes
and is **not** a per-mode allocation estimate. The exact large-frame wire count
includes the raw payload and its JSON header.

Windows x64 CI run 52649051044, JDK 17 and Flutter/Dart 3.24.5:

| PNG bytes | Mode | p50 ms | p95 ms | Response bytes | Mean Java writer allocated bytes |
|---:|---|---:|---:|---:|---:|
| 52,252 | Legacy | 3.847 | 4.632 | 69,759 | 647,767 |
| 52,252 | Raw candidate (legacy fallback) | 4.249 | 4.875 | 69,759 | 647,767 |
| 836,088 | Legacy | 14.036 | 22.329 | 1,114,874 | 78,649 |
| 836,088 | Raw | 3.015 | 3.689 | 836,174 | 4,559 |
| 971,554 | Legacy | 17.362 | 18.032 | 1,295,498 | 78,656 |
| 971,554 | Raw | 3.273 | 3.718 | 971,640 | 4,568 |

The raw frame eliminates Base64 expansion and decode for the large proof.
The large benchmarks showed 4.7×–5.3× lower median transport latency and ~94%
fewer Java writer allocated bytes. It does not imply the full editor renders
5× faster. The small fixture falls back to existing JSON unchanged. Both paths
produce exactly the same PNG bytes.

Production negotiates the raw protocol per supported preview request, only
for a single result-map PNG at least 64 KiB and at most 16 MiB, with JSON
metadata ≤64 KiB. Other shapes, older clients/hosts and small responses remain
legacy JSON. The synchronized host writes a header and then exactly the
declared owned raw bytes; it does not create files or share mutable memory.
Dart bounds the frame and legacy envelope, copies each payload chunk into one
owned Uint8List, correlates the response ID and rejects unrequested binary
replies. EOF, invalid lengths and truncated responses fail the worker's
pending requests rather than leaving a dangling proof. Existing generation and
cancellation decisions are unchanged. GPU upload and physical Windows
interaction measurements remain pending.

The production-enabled repeat (Windows CI run 52649924963) confirmed the
same exact byte counts and near-identical writer allocations. The 836,088-byte
fixture measured p50 14.886→3.242 ms, p95 19.635→3.800 ms; the 971,554-byte
fixture p50 18.449→3.396 ms, p95 20.680→4.157 ms. The small legacy fallback
measured p50 4.114→4.506 ms, p95 4.951→5.447 ms. All 40 pairs per fixture
matched byte-for-byte in both runs.
