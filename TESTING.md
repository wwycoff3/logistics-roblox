# LOGISTICS testing

## Safe Studio setup

1. Use a local copy or the approved **LOGISTICS – Private Test** place. Check the source revision and sync the [repository layout](README.md#studio-layout). The place needs its SpawnLocation and the Company server script enabled so it can build the vehicle Catalog.
2. For unit and simulation runs, record the Company Script's `AllowStudioCloudTest` attribute and set it to `false` in Edit before entering Play. Verify `CloudSaves` is false on the test player when a company loads. Use one Studio operator per session.
3. Start Play and run the suite in the **Server** Command Bar. Stop Play before syncing more files. Restore the original attributes and simulator settings when finished.

For authorized cloud integration only, use an unused non-global test scope and a disposable profile in the private test experience. Verify the universe and scope before Play or reset. Keep the existing Studio/allowlist/confirmation guards intact. See the [developer reset procedure](docs/Checkpoint-E1.md#authorized-developer-reset). Use synthetic data for migration fixtures.

## Unit and simulation tests

These run independently of Codex. All test files are ModuleScripts. In Studio, create `ServerStorage.UnitTest` and its child folder `Cases`. Place `RunUnitTest` and, for E.3, `FleetFixture` directly under `UnitTest`. Put the applicable suites under `Cases`.

| Game source loaded in Studio | Case modules | Expected cases |
|---|---|---:|
| E.2 Git baseline | The E.2 revision of `CheckpointE2_Test` with its inline fixture | 14 |
| E.3 working source | `CheckpointE2_Test`, `CheckpointE3_Test`, `PersistenceCompanion_Test` | 29 |
| E.4 source | E.3 case modules plus `CheckpointE4_Test` | 35 |
| E.5 source plus playtest fixes | E.4 case modules plus `CheckpointE5_Test` | 44 |
| E.6 Phase 1 | E.5 case modules plus `CheckpointE6_Test` | 46 |
| E.6 Phase 2 | Phase 1 plus `CaravanFleet_Test`, `CaravanPersistence_Test` and `CaravanRide_Test` | 56 |
| E.6 Phase 3 | Phase 2 plus `RegionalRelations_Test` and `RegionalOffice_Test` | 63 |
| E.6 Phase 4 | Phase 3 plus `OverlandWorld_Test` | 66 |

The companion suite depends on E.3 game modules. Use the E.2 file from the E.2 source revision for a clean E.2 checkout. Keep fixtures outside `Cases`.

```lua
local run = require(game.ServerStorage.UnitTest.RunUnitTest)
local totals = run(nil, 20)
assert(totals.failed == 0, ("%d of %d regression cases failed"):format(totals.failed, totals.run))
```

For a targeted run, replace `nil` with a module name substring such as `"PersistenceCompanion"`. A filter that runs zero cases raises an error. Read the Studio Output for each case and the totals. The timeout applies to yielding cases. Keep synchronous loops bounded.

| Area | Automated coverage on E.3 |
|---|---|
| Company and economy | Starting treasury, reserves, advances, freight and capital accounting, repair and return costs, settlement and reward deduplication |
| Transportation | Assignment limits, pending redirects and removal, road factors and ETA, driven load-to-delivery cycles, spacing, stopped leaders and paid/free repairs |
| Progression | Contract, recurring service, technology purchase and timing, growth, market gates and shared demand |
| Persistence and security | Legacy validation, invalid payload preservation, lease contention and stale writer rejection, purchased alignment and paid returns across restore |
| Companions | Adoption town migration, owner/range/ID validation, duplicate rejection, stored filtered-name fixture and restore |
| Weather | Regional transitions and strike cadence |

**Add future cases** by returning a function that registers `t.test("behavior", function() ... end)` cases. Use `t.expect.equal`, `near`, `truthy`, `falsy`, `deepEqual` or `throws`. Reuse FleetFixture, a fresh local storage adapter, seeded randomness and explicit clock values. Cover success and observable rejection or retry behavior. Keep tests detached from live profiles. Run the targeted case and broader suite before handoff.

## Roblox Studio integration tests

Exercise the real server/client entry points when a checkpoint affects them. Check purchase requests, request sequencing and authorization, named interactions and filtering, saved profile rejoin and developer reset confirmation. A module test with a fixture covers a narrower boundary than engine input, filtering or a cloud write. Use the scripted procedures and evidence in the [E.3 validation record](docs/Checkpoint-E3.md#validation-record) and [E.2 validation record](docs/Checkpoint-E2.md#validation-record). Live purchase eligibility/replay, reset and cloud rejoin are integration coverage gaps in the automated runner.

Record the revision or dirty source, place and adapter, command, expected and actual result, pass/fail/blocked/untested status, and relevant logs. Record visual evidence and viewport if applicable. Leave production code and expected results untouched during a QA run.

For the E.6 geographical round trip, dispatch the starter cart and adopt the dog before using the Mountain Pass prompt east of Kingston. Walk along the overland pass, enter Highridge and confirm the local discovery. Leave via the local gateway west of Highridge, run across the overland road and enter the Valley. Check that the camera zoom and dog recover at each end and the starter cart continues its freight cycle. Time avatar travel separately from locating the gateways.

Run `RunUnitTest("Caravan", 20)` for formation membership, weighted corridor capacity, pending redirects, saved returns and overland boarding. In Play, research Caravan Transportation, buy a leader, attach an idle ox, and verify that the ox cannot be dispatched independently. Dispatch the leader across the pass, approach its overland wagon, board, and observe the journey status. Dismount and reconcile the freight ledger after the leader returns. Keep cloud disabled for synthetic in-memory profiles.

Run `RunUnitTest("Regional", 20)` for relationship migration, the introductory grain assignment and office interaction boundaries. In Play, enter Highridge as an unknown company, speak to Elin, accept the delivery and check the change at the first paid unload. After building Ridge Depot, enter through its front doorway, open local dispatch and the regional map, then return to the primary headquarters from the dispatch panel or travel post.

Run `RunUnitTest("OverlandWorld", 20)` for stored landmarks, encounter replay and waystation creation. From the Valley gateway, take the optional detours to Pine Shelf and Split Rock. Speak to Sera and verify her repeated choice does not grant another discovery. Use an active paid service to reach eight interregional units and check for one visible, unobstructed shelter. The overland model is in ServerStorage while the avatar is local.

## Manual and visual playtests

Use [the E.3 manual checklist](docs/Checkpoint-E3.md#manual-desktop-and-mobile-checklist) for pacing, camera, weather, signage, dog animation, physical mobile controls, layout and readability. Record real hardware and orientation or the simulator preset. Report Studio automation, simulated devices and human playtests separately. Keep pending acceptance checks in PROGRESS.md.
