# Startup loading in 1.5.0

reDiceable opens a small `Startup.qml` shell before asynchronously loading the main interface. Thirteen main panes are separate QML files, so unused panes do not have to compile at launch. The 23 dialogs and editors are created on first use and retained for reopening. The beta handwriting renderer remains deferred until its page is selected.

Navigation and first-use dialog buttons show **LOADING…** before work begins. A full-screen loading message covers incomplete layouts. The Sheet shortcut and D20 shortcut also show loading text. Delayed opening arguments and guided spell filters are applied after the component exists. Character switching cancels pending openings. Failed optional loads show a Back button and can be retried.

In 1.5.1, main page instances are retained and remaining tabs preload one at a time after an idle pause. Ready tabs switch directly without loading text or a loading veil. Unfinished tabs retain loading feedback. Background work pauses during keyboard use, menus, dialogs and beta handwriting; character switches discard the previous character's cached panes. Dialog instances are retained. Character data and saves continue to load normally; this change does not defer or replace persistence. The existing top header and navigation layout are retained.

## Measured on reMarkable 2

Software 3.29.2.1, Qt 6.10.3, software renderer/offscreen, generated Wizard level 3, fresh process per run, `QML_DISABLE_DISK_CACHE=1`. Three alternating runs compared the installed 1.4.5 resource bundle against 1.5.0. Each run uses a temporary character directory and never reads personal saves.

| First usable content frame | 1.4.5 | 1.5.0 |
|---|---:|---:|
| Run 1 | 11,415 ms | 2,321 ms |
| Run 2 | 11,406 ms | 2,324 ms |
| Run 3 | 11,401 ms | 2,335 ms |
| Median | 11,406 ms | 2,324 ms |
| QML objects at first frame | 1,718 | 463 |

The median improves about **80%** in this controlled comparison. This includes deferred main/page loading and the first rendered content frame, rather than timing only the small startup shell. It excludes AppLoad launch overhead and physical e-ink refresh. OS filesystem caches were not cleared. Real opening time varies with the character, launcher and device state. Paper Pro has emulated regression coverage, not a hardware timing result.

## Reproduce

Build `rediceable-startup-benchmark` with the target SDK. Set `REDICEABLE_RESOURCE_FILE` to the bundle under test and `REDICEABLE_ENTRY=Startup.qml` for 1.5.0; the default entry `Main.qml` tests older bundles. Run with `QT_QUICK_BACKEND=software`, `QML_DISABLE_DISK_CACHE=1` and `-platform offscreen`.

`rediceable-lazy-loading-tests` verifies the real startup entry, first-tap loading labels, all deferred dialog APIs, guided catalog initialization, cached reopen, valid editor hosts, cancellation, all main panes, error recovery and close/unload forwarding. `diceleaf-typed-notes-tests` checks persistence, keyboard sizing and navigation with the deferred interface.

The 1.5.1 regression test also leaves one page idle until all thirteen normal panes are ready, then switches through them and verifies retained instances and zero loading-message changes. The beta handwriting renderer is excluded from background warmup. The table above records 1.5.0; background warmup begins after the initial page is usable.

In 1.5.3, the startup check verifies that the D20 outline is drawn in the first content frame, then counts clearing calls for Sheet and all nine internal ellipsis destinations. Pagination rebuilds no longer signal a user page turn or force another background repaint. Navigation cancels pending clearing requests from the previous view/menu and schedules the destination clear. These checks count calls to the native refresh interface; physical panel waveforms still need visual review. The historical timing table above used the benchmark from tag v1.5.0; older bundles can fail the additional regression checks in the current benchmark.

In 1.5.4, the shared spell/equipment catalog paints loading feedback before rebuilding its filters even when the picker is cached. Normal cached tabs remain immediate. Active main-nav buttons do not take focus, reset pagination or request another clear. Selecting the active ellipsis destination closes the menu and requests one clear while retaining the page position. The lazy-loading regression check exercises cached Spell → Equipment → Spell openings, active Inventory position, active Typed Notes focus and the menu-close exception.

Version 1.5.5 also warms the catalog and dialog shells while idle; see [catalog and dialog preloading](catalog-performance.md). Prepared catalogs open directly; unprepared requests retain loading feedback.
