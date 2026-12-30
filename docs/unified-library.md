# Unified Library redesign

Base: `b471297b`. The native library index already distinguishes editable projects, immutable favourites and independent delivery records, stores stable IDs and raster hashes, and keeps seven-day recovery tokens. The existing Home Manage and View all routes used separate galleries in addition to the indexed Library.

## Implementation and migration safety

1. Home Library, Manage, View all, and shelf long-press use the indexed Library on current Android hosts. Older native hosts that do not expose the index keep the existing gallery fallback. Native exceptions show retry instead of silently hiding data.
2. Projects, favourites and sends use the existing authoritative index. No directory rename, raster re-encoding, project rewrite, identity inference, recipe change, retention change or deduplication of delivery history is introduced. Only immutable thumbnail bytes are keyed by raster hash.
3. All projects is uncapped, with adaptive four-column artwork-first layout, accessible tabs, search, counts, sorting and per-collection filters. Preferences use a separate optional JSON preference, so old installs fall back to defaults. Corrupt browse settings don't prevent opening the index.
4. Long press or the selection toolbar enters contextual selection. Batch actions retain the existing favourite queue, compare, export, album, removal and recovery operations. Android back cancels selection first.
5. The single-record actions sheet keeps Edit and Send and adds an on-demand zoomable proof viewer; the viewer never starts a transfer.
6. The shared Storage sheet shows logical collection sizes (shared images may be counted more than once) and opens the existing photo-library retention settings. Existing favourites protection, recovery and sent limits remain intact.
7. The library uses lazy grid builders, a bounded LRU plus a bounded pending-request buffer, revision-aware project previews, warmed Home raster thumbnails and display-sized decoding. It clears transient caches on memory pressure and settings changes.
8. Existing regression assertions are retained, with new indexed-route coverage for identity, preferences, proof, storage and thumbnail reuse.

Old independent photos stay independent; a shared raster hash is not a project ID. Retention still behaves as before and existing seven-day recovery expiry is not extended. No physical-frame behavior has changed.

For opt-in Android/Windows synchronization, see [Paired Library sync](library-sync.md).
