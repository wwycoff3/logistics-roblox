# LOGISTICS progress

## Current checkpoint

**E.6 implementation and Studio validation are complete.** Gameplay commits are `d7da6f2`, `9389571`, `0069f46` and `8653b26`. The final independent regression and the Phase 5 rerun each passed 66 of 66 cases in private Studio with `CloudSaves=false`. Phase 5 also passed isolated cloud rejoin, saved caravan return settlement and authorized developer reset. Desktop visual QA rendered the headquarters, pass, landmarks and waystation. The [E.6 handoff](docs/Checkpoint-E6.md#validation) records the results and remaining manual acceptance checks.

Play is stopped and Studio’s original source and cloud/reset attributes were restored. To resume product-owner acceptance, sync `8653b26` to the approved private test place using the [safe Studio setup](TESTING.md#safe-studio-setup), run `require(game.ServerStorage.UnitTest.RunUnitTest)(nil, 20)` on Server, then follow the [E.6 desktop and physical mobile checklist](docs/Checkpoint-E6.md#performance-and-manual-checks). Record first-time navigation and pacing, including Split Rock label visibility on approach.

E.6 Phase 1 starts from the clean E.5 baseline `e6dfe3e`. The working tree adds the separate, streamable Mountain Pass representation, local and overland gateways, camera and walking status, and resets the companion trail when crossing scales. The two detached E.6 gateway cases passed in the private Studio place with `CloudSaves=false`. A Studio input probe used all four gateway prompts and walked the overland road to Highridge in 14.2 seconds, then ran back in 9.5 seconds at 24.8 studs/s. Highridge reached discovery level 2. Camera minimum zoom changed from 0.5 to 26 studs overland and returned to 0.5 locally. The dog was 4.8 studs from the avatar after the return and the starter cart had delivered 2 units. The elapsed samples start inside overland and exclude onboarding and search for the gateway.

Independent QA on GPT-6 Luna/low ran the full suite in the same in-memory Studio Play session. All 46 cases passed. Phase 1 is committed as `d7da6f2`. To repeat the live probe, use the local Valley gateway near `(420, 10, -102)`, cross the overland road to the Highridge gateway and return via the local Highridge marker near `(747, 62, -111)`.

Phase 2 adds caravan research, purchase, membership, interregional service, overland riding and save validation. The lead ran 10 targeted caravan cases and the 56-case broad suite in private Studio with cloud saves disabled. All passed. A funded synthetic fixture confirmed the live request chain for research, purchase, attachment and dispatch, including rejection of independent support dispatch. The formed ox caravan exposed 4 cargo units, 34.2 studs/s base speed, 10 credits per round trip and 2 reserved pass slots. A live proximity-prompt ride advanced from 11% to 21% toward Mountain with the projected support visible and safely dismounted. At the final ledger sample, 28 delivered units generated 616 credits, seven completed returns cost 70 credits, and another active trip reserved 10 credits. The next action is Phase 3 trade access and the regional office. Studio edit source and cloud settings are backed up for restoration after validation.

Phase 2 is committed as `9389571`. Phase 3 adds Highridge trade access and a shared enterable headquarters and office component. In private Studio with cloud saves disabled, 7 targeted relationship and office cases and the full 63-case suite passed. A synthetic pregraded company entered Highridge as unknown, accepted the trial, and gained established access at its first paid 44-credit unload. The avatar walked into the finished office, opened regional dispatch from its map prompt and fast-traveled to both company interiors. A fresh Play run confirmed Elin’s prompt opens the dialogue after separating her from the town return post. The next action is Phase 4 waystation, landmark and encounter integration.

Phase 3 is committed as `0069f46`. Phase 4 adds `OverlandConfig`, `OverlandLandmarks`, `OverlandJourney` and `OverlandWorld_Test`, with integrations across Company, Journey, player operations and the existing client views. Three targeted and 66 full-suite cases passed in private Studio. The avatar walked to both landmarks and recorded Sera’s advice once. In a pregraded fixture with six delivered units, the next paid delivery unlocked exactly one waystation after about 56 seconds from assignment. The scene moves to ServerStorage between visits. Visual QA verified the portrait HUD. The viewport went blank during Phase 4 scene captures and rendered successfully in Phase 5.

## Previous checkpoint

E.5 is implemented and synced to the private Studio edit session. Server foundations are committed as `f68907c`. The E.4 baseline passed 35/35 and the final E.5 suite passed **42/42**. The live probe completed a paid interregional delivery, gravel and depot construction, and restored an isolated cloud fixture before authorized reset. Studio's original scope and simulator settings were restored. See [Checkpoint E.5](docs/Checkpoint-E5.md) for actual measurements and the manual checklist.

E.5 playtest fixes restore visible paired tracks on the pass, add a named Roads selector to the map, expose fast travel from unlocked towns and slow the dog's gait. Nine E.5 cases passed as detached checks using the patched server modules while the active cloud Play session continued. The updated client scripts compiled and are synced to Edit. Verify map actions and travel in a fresh Play session with cloud saves disabled.

E.4 builds on E.3 commit `5371b12`. The E.3 baseline passed 29/29 tests again in private Studio with in-memory saves. E.3 human acceptance and physical mobile retesting remain pending. See the [E.3 checkpoint](docs/Checkpoint-E3.md).

E.4 gameplay is committed as `f58f9bd` and synced to private Studio. Final regression passed **35/35**. Studio verified town discovery, travel, dialogue leads, introductory delivery and service, isolated cloud rejoin and authorized reset. Original Studio settings were restored. See the [E.4 validation record](docs/Checkpoint-E4.md#validation).

## Development workflow

- Added repository instructions, project agent roles, an architecture guide and repeatable test instructions. Workflow files are tracked separately from the preexisting E.3 gameplay work.
- Reused the E.2/E.3 suite and added four storage and companion cases. The runner now fails on an empty selection and cancels timed-out yielding cases.
- Studio results with cloud saves disabled were **29 passed, 0 failed**. A delegated QA run on GPT-6 Luna/low independently returned **4 passed, 0 failed** for `PersistenceCompanion`. The empty-filter failure was checked separately.
- The current session model catalog lists all four requested model IDs and efforts. Codex CLI 0.179.0 loaded the project Sol/medium default and invoked the named `qa` role in a regular read-only session. The project enables the CLI's stable multi-agent feature. Use a regular session for delegation. An ephemeral run failed because its parent rollout was absent.

## Remaining checks

- Run product-owner acceptance on desktop and physical mobile using the [E.6 checklist](docs/Checkpoint-E6.md#performance-and-manual-checks). Record first-time navigation and timing, map legibility, touch dialogue, caravan riding and regional freight pacing.
- Run live purchase eligibility and request replay, real text filtering, cloud rejoin and reset when those systems change. The detached runner does not automate those entry points.
- Start the next increment from the instructions in [AGENTS.md](AGENTS.md). Record the commit or dirty paths, targeted checks, and exact resume action here before pausing. Run the [full suite](TESTING.md#unit-and-simulation-tests) before checkpoint handoff.
