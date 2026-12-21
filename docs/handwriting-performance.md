# Beta handwriting performance

Version 2.4.9 keeps per-stroke work proportional to the new stroke or erased fragments. Cached paths and bounds let the eraser skip distant ink and redraw only the removed segments. The renderer no longer converts every stored point into a live QML list after pen-up.

After one second without writing, a worker serializes the character and syncs private staging files. The UI thread publishes those files only while the snapshot still matches the current character state. Autosave sends no broad character/UI invalidation. Explicit flushing remains available on navigation and closing; shutdown waits for staging to finish. The on-disk normalized stroke-array format is unchanged.

## Measured on reMarkable 2

An isolated sample page contained 100 saved strokes with 200 points each, followed by two new lines and 160 eraser movements. These measurements cover CPU/UI-thread processing in the software/offscreen test window; visible writing also depends on the e-ink display.

| Measurement | 2.4.8 | 2.4.9 |
|---|---:|---:|
| First line including pen-up processing | 546 ms | 18 ms |
| Second line including pen-up processing | 638 ms | 16 ms |
| Largest UI heartbeat gap | 1504 ms | 21 ms |
| 160 eraser movements | 4635 ms | 293 ms |
| Broad UI notifications during writing/autosave | 1 | 0 |

These use fictional notes in a temporary character directory and do not modify user notes.

## Regression coverage

- [Input/latency test](../app/ink-latency-tests.cpp): repeated-line input on a populated page, quiet persistence, erasing, saved/renderer equality and explicit flushing.
- [Autosave test](../app/ink-autosave-tests.cpp): no UI invalidation, incremental stroke/fragment edits, stale-snapshot rejection, character switch/delete safety, close-time persistence and staging cleanup.
- [RM2 input test](../app/input-tests.cpp): raw Marker input, palm rejection, eraser behavior and pixel-identical reload of an erased page.
- [Paper Pro input test](../app/paperpro-input-tests.cpp): Qt pen/eraser coordinates, palm rejection and persistence in ARM64 emulation.

For an SDK build with current resources, run `bash packaging/test-paperpro.sh rediceable-ink-autosave-tests rediceable-ink-latency-tests rediceable-paperpro-input-tests`. Paper Pro still requires physical handwriting/display verification.
