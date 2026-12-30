# Windows preview reply serialization

This document records the historical streamed legacy-fallback benchmark (PR #672). Current Windows large eligible previews negotiate bounded raw PNG frames; see the [production transport follow-up](windows-preview-transport.md). The newline-delimited JSON/Base64 route described below remains the fallback. PNG ownership, native renderer, recipe, colour table and GPU presentation are unchanged; no mapped shared-memory dependency was introduced.

For a direct byte reply or the `bytes` member of a render result of at least 64 KiB, `DesktopPreviewReply` serializes the small metadata envelope first and streams the original bytes as Base64 through a bounded 64 KiB output buffer. This avoids constructing a full Base64 string and another full JSON/UTF-8 payload in Java. Small or unsupported shapes and marker collisions fall back to the original encoder. The common synchronized reply writer preserves line framing, IDs, and error behavior. No new mutable shared buffers or extra image copies are introduced; other metadata retains existing encoding.

## Reproduce

With the pinned desktop toolchain (Java 17+ with compiler module, Python 3), run:

```
python scripts/desktop_preview_reply_benchmark.py --iterations 40
```

The script builds the existing backend and runs a deterministic 1200 × 1600 six-colour PNG through the original and streamed Java reply serializers. It checks semantic JSON parity, identical reply size and exact decoded PNG bytes before measurement. Each route receives the same payload and metadata and writes to the same counting sink; five warm-up pairs and alternating-order timed pairs are used. The JVM thread allocation counter measures allocated bytes on the encoding thread, not peak heap or process RSS. The sink isolates serialization and output framing; it does not measure transfer through a real pipe, Dart parsing, PNG decode or UI presentation.

## Local baseline and candidate

Linux x86-64, OpenJDK 21.0.13.1 targeting Java 17, 40 pairs. 1,074,408 PNG bytes; SHA-256 `eab5675aa746319e2dafdc4ba167c57d04ba6720c54f046bcc94500242339697`. All parity assertions passed.

| Reply | Serializer | Median ms | p95 ms | Payload MiB/s | Median allocated bytes | Reply bytes |
|---|---|---:|---:|---:|---:|---:|
| Direct PNG | Original JSON/Base64 | 29.792 | 44.785 | 29.37 | 9,027,656 | 1,432,580 |
| Direct PNG | Streamed | 2.026 | 4.761 | 418.31 | 75,816 | 1,432,580 |
| Render map | Original JSON/Base64 | 27.203 | 39.952 | 33.29 | 9,030,952 | 1,432,857 |
| Render map | Streamed | 2.196 | 3.973 | 321.13 | 80,912 | 1,432,857 |

A separate 40-pair run showed the same allocation reduction and render-map median 34.157 → 2.620 ms. Timing varies by host; the isolated encoding-stage allocation improvement is not an end-to-end application speed or memory claim. The wire still has Base64 overhead and the consumer still owns decoded bytes. Repeat on actual Windows to measure pipe throughput, Dart allocations, preview latency and frame pacing; do not infer physical Windows results from this Linux benchmark. The separate mapped-transport experiment remains an experiment, not a production dependency.

The bundled backend smoke test verifies direct/map byte and metadata parity, padding and fallback, concurrent synchronized reply line integrity, error and empty payload behavior, and all existing shared renderer/storage/export assertions. The normal Windows CI still verifies both development and bundled backend smoke and the installed payload.
