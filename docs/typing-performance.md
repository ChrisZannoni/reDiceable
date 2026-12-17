# Typed notes performance

Version 1.4.5 separates typed-note persistence from the general character-action pipeline. Saving notes no longer recalculates armor, proficiency, recovery and spellcasting, or broadcasts a global character change. Notes and action consumers still receive their specific notifications. Atomic writes, save-error reporting, Undo and per-character notes remain in place.

Autosave waits for a two-second pause, rather than 700 ms. Leaving the editor or pressing Save still saves immediately. The editor uses explicit plain text, native text rendering, a steady caret and cursor-follow updates only when changing text sections.

## Measured on reMarkable 2

The isolated benchmark creates a generated Wizard character and sample notes in a temporary directory. It measures 30 input-method commits with software-frame captures and 10 explicit saves for each note size. Results below compare 1.4.4 with 1.4.5 on software 3.29.2.1. They measure CPU/event-processing and offscreen rendering on the tablet, **not physical e-ink response or the stock virtual keyboard's end-to-end latency**.

| Measurement | 1.4.4 | 1.4.5 |
|---|---:|---:|
| Short-note save, median | 75.5 ms | 9.0 ms |
| Short-note save, maximum | 92.1 ms | 18.3 ms |
| 100-line save, median | 125.3 ms | 45.8 ms |
| 100-line save, maximum | 243.4 ms | 47.1 ms |
| Short-note input processing, median | 3.2 ms | 3.5 ms |
| 100-line input processing, median | 38.5 ms | 39.5 ms |
| Global character notifications during 10 saves | 10 | 0 |

The measured improvement is in saving pauses. Per-character processing and full-frame software capture costs were largely unchanged; long-document layout and physical keyboard/display latency remain limits to investigate if typing still feels slow. These measurements do not establish Paper Pro hardware performance.

Source: [typed-notes-benchmark.cpp](../app/typed-notes-benchmark.cpp). Build the `rediceable-typed-notes-benchmark` target with the matching device SDK, copy it to the tablet and run with `QT_QUICK_BACKEND=software ... -platform offscreen`. It uses the installed resource bundle by default; `REDICEABLE_RESOURCE_FILE` selects a separate test bundle. Never point its temporary data directory at a personal character save.
