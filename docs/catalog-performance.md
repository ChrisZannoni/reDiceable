# Catalog and dialog preloading in 1.5.5

After the initial screen opens, the app waits for idle time and warms the main Combat, Spells and Inventory panes, then the catalog. It prepares the active class/level spell list and equipment list before opening them. Common controls such as Saving Throws, HP, defenses and rests follow, interleaved with the remaining tabs. All 23 dialog shells can warm one at a time. This does not open dialogs, begin a rest, roll dice, modify character data or launch native Notes.

New interactions pause scheduling for at least 800 ms. Typing/focused text fields, menus, visible dialogs and beta handwriting pause it too. Completed jobs can continue after a short gap while idle. Hidden warmup does not take focus or request clearing refreshes. Library images still load when a page is requested; beta pen input starts only on its page.

Catalog opening batches filter resets instead of rebuilding the list after each assignment. Static class-name/guide data and up to 24 query results are cached. The spell and equipment row sets are retained separately so switching between them does not recreate the entire list. Prepared normal opens skip the loading delay; incomplete or new requests keep loading feedback. Character changes prepare the new class/level, and Added buttons continue to read the current character.

## reMarkable 2 measurement

Software 3.29.2.1 / Qt 6.10.3, fresh process and temporary Wizard 5, software/offscreen renderer. The installed 1.5.4 baseline has no catalog preloader. The 1.5.5 run waited for all 23 dialog shells and class-filtered catalogs to warm. All dialog items stayed hidden, the sample character was unchanged, and the refresh stub recorded zero calls during warmup. Total background warmup took about 12.8 seconds in this sample.

| Opening to first rendered frame | 1.5.4 | Prepared 1.5.5 |
|---|---:|---:|
| First spell catalog | 1,178 ms | 84 ms |
| Reopen spells | 384 ms | 68 ms |
| Switch to equipment | 614 ms | 93 ms |
| Return to spells | 624 ms | 92 ms |

Each row is one sequential opening in a fresh-process comparison, not a multi-run statistical estimate. Measurements include the catalog's software frame and exclude physical e-ink refresh. The old/new runs use the same temporary Wizard 5. First use before background preparation finishes still needs to load and shows feedback. Paper Pro has emulated checks, not hardware timing results.

## Reproduce and validate

Build `rediceable-catalog-benchmark` with the target SDK. Set `REDICEABLE_RESOURCE_FILE` to the desired bundle, use `QT_QUICK_BACKEND=software` and `-platform offscreen`. Set `REDICEABLE_CATALOG_PRELOAD=1` to wait for background catalog preparation; also set `REDICEABLE_PRELOAD_ALL=1` to require all 23 shells. The latter checks that items stay hidden, character data is unchanged and warmup emits no clearing calls. Leave both flags unset for a first-use comparison.

`rediceable-lazy-loading-tests` covers prepared catalog fast paths, feedback for unprepared work, all-dialog readiness, active-tab no-op behavior and editor focus. Catalog and guided-spell tests verify queries, class/level/ritual filters, selections, duplicates and additions. The roll benchmark supports `REDICEABLE_WARM_DIALOGS=1` to check latency after every dialog is warmed.

After all 23 shells were warm, the RM2 roll check measured ordinary first frames around 45–51 ms and combat attacks around 97 ms, with zero full-character notifications per roll. Hidden dice-details bindings remain idle until that dialog is shown. These are software-frame timings with temporary test data, excluding physical e-ink refresh.
