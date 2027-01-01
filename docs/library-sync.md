# Paired Library sync (review feature)

## Automatic sync

Pair first, then enable **Settings → Photo library → Automatic Library sync** on
both devices. The default is off. Windows listens on the private IPv4 address
used for a phone tap or manual sync while the app runs, including minimized.
With multiple adapters, select the desired address in a manual sync first.
Android requests a Wi-Fi job after enabling and approximately every 15 minutes
thereafter, including after reboot. Android may defer jobs for battery or
network conditions. Force-stopping the app prevents scheduled work until
relaunched. A closed Windows app cannot receive a connection. Disabling the
toggle cancels automatic work on that device. Forgetting or replacing the
pairing resets consent. Closing the dialog leaves scheduled transfers running.
Reopen Library to refresh an already visible list.

For hardware acceptance, verify initial import, a second edit with the phone
locked and Windows minimized, Wi-Fi reconnection, reboot, toggle-off and
pairing removal. Confirm manual sync still works with both switches off.

## Use

On matching Android and Windows builds, pair the phone with the Windows NFC
remote first. No frame, NFC scan, or Bluetooth connection is required for
Library sync itself. Open **Library → Project options → Library sync** on each
device. Select the same private Wi-Fi interface on Windows, start Sync there,
then choose Sync now on Android within 90 seconds. The PC accepts one session
on TCP 43874, independent of the existing TCP 43873 phone-tap listener. Allow the
Java worker through the Windows firewall on private networks only. Closing the
dialog stops the network session. An already-started atomic record transaction
can finish; a retry resumes at completed records, not partially received bytes.

The dialog reports paired status, counts, last successful sync and recent
history; conflict entries open the local copy for ordinary Library actions.
Windows' Exported collection maps to Android's Sent collection. Recents are
the shared editable project records ordered by their saved modification date.
Projects, their recipes/undo/Auto state, thumbnails, names/albums/notes,
favourite rasters and independent delivery records are included. Global
settings, personal calibrations, imported LUTs, pairing secrets, device-specific
ratings, smart collections, Reader paths and Windows file-dialog history are
not transferred. Library synchronization must not mutate the renderer.

## Record semantics

- Existing ProjectIndex, Projects and LibraryStore remain authoritative.
  A project ID, favourite ID or independent delivery ID defines lineage;
  revisions hash content and portable metadata, excluding derived thumbnails
  and local heart flags. Same content across different delivery identities
  is not one delivery. Verified identical immutable payloads can be reused.
- Previously acknowledged revisions are recorded as ancestors. An incoming
  edit whose parent is the sole current revision and whose immutable source
  matches can update that record in place. If neither side is an acknowledged
  ancestor, preserve the original plus a deterministic, distinct conflict ID.
  No clock-based conflict winner. The origin ID remains in the private alias
  index and log. Both peers eventually have both versions, although their
  original IDs can refer to different conflicting revisions. Further changes
  based on a conflicted lineage conservatively create additional copies.
- Removing a record from the Library stages its usual recovery copy and
  persists a local lineage suppression marker before removal. Suppressions
  are **never sent**. A receiver does not auto-resurrect a deleted lineage
  (including other incoming conflict copies). Restoring through Recently
  deleted clears that marker. Existing recoverable trash is recognized;
  deletions purged before installing this version cannot be inferred.
  An unpin removes a favourite locally; positive favourite snapshots are
  synchronized independently of local heart flags. Explicit restore is
  available during the existing recovery window. A lineage reported as kept
  deleted in sync History can explicitly be allowed to reimport from its peer
  on the next sync, including after permanent purge.
- Import does not immediately run automatic retention cleanup. Existing
  locally triggered project and Sent retention still apply afterwards, with
  the same local suppression semantics. A very large sync can use disk space
  above the normal local retention limit.
- The authenticated offer includes bounded sizes and SHA-256 hashes; source
  and raster bytes are streamed in 64 KiB encrypted records and checked
  before commit. Project PNG dimensions/chunk CRC and saved raster CRC,
  pigment nibbles and metadata are checked. The pairing secret is the
  pre-existing private key. Fresh mutual challenges, AES-GCM with a
  distinct protocol domain, direction and monotonic frame sequence protect
  the session. No third-party service or cloud transfer is involved.
- Record writes stage a rollback manifest and old parts before publication.
  The visible recipe/raster is written last for new records. Host startup
  rolls back incomplete commits and logs recovery. Incoming data is temporary
  until validated; retry discards incomplete stages. No existing record is
  replaced solely because a remote identity or filename matches.
- A bounded local structured history retains current and previous logs,
  a separate last-success marker, outcomes, lineage/version hashes and local
  conflict identities. It deliberately excludes names, recipes, image bytes,
  network addresses and keys. There is no destructive automatic conflict
  resolution. Review a copy, then use the existing Library actions to keep,
  compare or locally remove it. A skipped local suppression can be reviewed
  and explicitly cleared using Allow reimport.

## Verification

Local Linux/JDK loopback is exercised by the bundled desktop host self-test,
including both directions, idempotency, a known-parent edit, concurrent edits,
local deletion/restore and purge, rollback, wrong key, cancellation,
interrupted item and retry, and corrupt/invalid input rejection. CI must
additionally compile Android and Windows and execute the Flutter regressions.
The separate synthetic benchmark can be run as follows (after compiling the
desktop host):

    java -cp build/desktop/openreflection-desktop.jar:build/desktop/json.jar org.openreflection.handoff.LibrarySyncCheck 100

### Physical acceptance still required

1. Pair matching test builds, including a fresh pair and an existing saved
   pair; confirm standard NFC transfer remains independent.
2. Sync a mixed small Library in both directions, including named projects,
   edited recipes, favourites, Recents and multiple distinct Sent records.
   Compare proofs on each device, including a physically sent photo.
3. Edit a common project on one device, then concurrently on both; verify
   the update and distinct conflict copies and open each copy.
4. Remove a favourite, project and Sent record on each device; confirm the
   remote items survive, repeat sync and use Recently deleted to restore.
5. Disconnect during a large image, reconnect, stop on each device and close
   or restart the apps. Check low storage and firewall error handling.
6. Verify 100/1000-item libraries on physical Wi-Fi, memory use, preview
   responsiveness, real throughput, Android background cancellation, compact
   Windows/Android layouts, keyboard traversal and localization.

Source tests do not establish real Windows firewall, Android lifecycle,
physical Wi-Fi throughput or frame behavior. These remain review checkpoints.
