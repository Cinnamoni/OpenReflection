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
