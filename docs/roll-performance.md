# Roll performance in 1.5.2

Ordinary dice, ability/skill checks, initiative and saving throws now notify only the action pane and Undo controls. They do not broadcast a full character change to every retained tab. Attacks that mark an action or bonus action as used notify turn-dependent controls separately. Rolls that change other character data still notify character consumers. The existing comparison used for Undo identifies these state changes; all rolls retain a snapshot for the three-action Undo history.

Atomic saving remains deferred by 350 ms. A pure-roll save skips an unchanged character-card notification. If a roll changes other character data, later pure rolls preserve its required character-card notification. Navigation, character switching and shutdown still flush pending saves. Error notifications remain available.

The action pane keeps fresh on-demand randomness, advantage/disadvantage selection, modifiers, exhaustion, natural-1/20 styling and manual-dice instructions. Ghost clearing listens to every action notification, including identical consecutive results. Physical refresh behavior is retained. Saving throws wait 32 ms instead of 180 ms to allow feedback before executing.

## Measured on reMarkable 2

Software 3.29.2.1 / Qt 6.10.3; temporary generated Wizard 5 with 20 inventory entries, 20 spells, eight counters and one attack. All thirteen normal tabs were fully preloaded before measuring. Twelve rolls per case, one fresh process per version; software renderer/offscreen. The comparison uses isolated 1.5.1 and 1.5.2 plugin/resource bundles without changing personal saves.

| Median time | 1.5.1 | 1.5.2 |
|---|---:|---:|
| Quick D20 call | 225.2 ms | 7.2 ms |
| Quick D20 first rendered frame | 271.9 ms | 46.0 ms |
| Ability first rendered frame | 272.0 ms | 44.8 ms |
| Advantage first rendered frame | 273.5 ms | 49.1 ms |
| Initiative first rendered frame | 270.2 ms | 46.8 ms |
| Combat attack call | 244.4 ms | 43.9 ms |
| Combat attack first rendered frame | 309.9 ms | 96.1 ms |

Ordinary roll calls are about 97% faster; their first rendered frame improves about 82–84%. Combat attacks improve about 69% to the first rendered frame. Each case emitted twelve action notifications. Full character notifications fell from twelve to zero for these ordinary and turn-changing rolls. Combat preparation advances the turn before each sample; preparation work is excluded from timing and notification counts. The benchmark also verifies the displayed total and combat action-used status. Generating a random D20 number alone averaged about 0.2 microseconds, so precomputing random rolls would not materially reduce the measured delay.

The first-frame timings include synchronous QML notification work, queued Qt events and a rendered window capture. They exclude physical e-ink refresh, which still contributes to perceived latency. The benchmark invokes the same backend methods used by buttons, rather than including pointer dispatch. Paper Pro has emulated regression coverage, not hardware timing results.

## Validation and reproduction

Build `rediceable-roll-benchmark` with the target SDK and run with `QT_QUICK_BACKEND=software` and `-platform offscreen`. Set `REDICEABLE_RESOURCE_FILE` to the bundle under test. Candidate bundles must import their matching native plugin; importing two different plugin builds into the same QML module is unsupported. The benchmark creates and discards its own sample character directory.

`rediceable-roll-tests` verifies targeted notifications, dice bounds, advantage/disadvantage totals, modifiers, exhaustion, manual instructions, three-action Undo, targeted turn updates, restart persistence and pending-save coalescing. Defense, proficiency, spellcasting, notes, background loading and screenshot checks exercise the shared backend and action pane too.
