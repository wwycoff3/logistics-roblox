# LOGISTICS Checkpoint E.2

Company management, world interaction and infrastructure progression · 19 December 2026

[Prototype MVP](LOGISTICS_Prototype_MVP_v0.1.md) · [Checkpoint E.1](Checkpoint-E1.md)

This is the accepted E.2 record. [Checkpoint E.3](Checkpoint-E3.md) updates vehicle speeds, traffic, weather, signs, companions and the test setup.

Implemented in the repository and the LOGISTICS private Studio edit session. The place was not published. The Studio checks below used scripted inputs and fixtures. Product-owner acceptance, human pacing and physical-device usability remain open.

## Status

| ID | Status | Delivery and evidence |
|---|---|---|
| E2-01 | Implemented | All six links start as paired dirt ruts. One 500-credit reset profile reopened with one idle ox, no construction and no graded links. Checked all six path durations and observed Direct and river crossing construction in Studio. |
| E2-02 | Implemented | Digital clock followed by Finances, Map, Routes, Vehicles and Technology. The five buttons shared right edge x = 1276 in the desktop fixture. Scripted F, M, R, V and T opened and closed each view. The balance expanded left for an eight-digit test value. |
| E2-03 | Implemented | Session and lifetime statements, separate capital and dispatch funding, and a steady-state forecast. Verified new, returning and pre-reporting profiles. |
| E2-04 | Implemented | Owned list, status, cargo, callsigns, inspection, observation, ride, repair and Routes links. The shop renders the actual ox and wagon models. Studio exercised a purchase, active ride, repair restrictions and wagon availability. |
| E2-05 | Implemented | The grain contract establishes the recurring service once. Existing timber, ore and growth-gated grain markets can dispatch directly. Routes includes vehicle selection, assignment, pause, removal, redirection, estimates, road use and map navigation. |
| E2-06 | Implemented | Two configurable branches show predecessors, capability, state and cost. Studio unlocked Horse Wagon for 400, showed a separate 300-credit purchase and restored the unlock. Only grading is buildable. |
| E2-07 | Implemented | Fading, actionable event feed with shared badges and bounded logs. Checked construction, disruption, technology and contract events, log review and clearing. |
| E2-08 | Implemented | PlayerGui name bubbles with a drawn pencil open Rename. The physical model opens inspection. Clicked both HQ and vehicle names, filtered test names on the server and restored them after rejoining. |
| E2-09 | Implemented | Server enforces shared corridor limits on assignment. Regression cases cover shared edges, queued redirects, settlement, removal, upgrades and grandfathered overages. |
| E2-10 | Implemented | HQ wall and desk show the regional network, assigned roads, vehicles, current performance and issues. Clicked the wall map to inspect Rivercross. Visited a town and an active cart from HQ and returned. |

## Controls and operation

- F opens the statement. Switch between the current session and lifetime. A dispatch advance is offered here when no trip is reserved and the treasury cannot fund a dispatch. Company rename is also available here and at Dispatch.
- M opens the strategic map. Select any trail for a preview and grading, with Direct and Western choices on the grain shortcut. WASD or touch drag pans, wheel or touch buttons zoom. The purple arrow is the player. Vehicle numbers open inspection.
- R opens Routes. Select the starter contract, an active service or a market to inspect it. Tap the highlighted cart to cycle vehicles. Assign, pause, cancel a pending change, remove or choose another route. An idle starting cart can haul grain immediately. The eight-unit contract pays a single 100-credit bonus. The existing service continues automatically and can wait for replenishment.
- V opens Vehicles. Select the callsign for status, repair when nearby, ride from HQ, remote rename or follow on Map. Panning stops following. Buy additional carts or unlocked wagons below the owned list.
- T opens Technology. Starting nodes, available construction, research requirements and future nodes are labeled separately. Repeating a shortcut or using × closes the view. Shortcuts ignore processed input and focused text entry.
- Click a pencil bubble to edit the filtered display name. Click the model separately to inspect. Travel and accelerated repairs still require server proximity checks. Shift and touch Run/Walk remain available in exploration.
- Use Log in each view to revisit important events from this session. Selecting an entry navigates to its subject. Opening the relevant view acknowledges its badge. Messages use the vehicle ID to resolve the current callsign. Routine delivery messages stop after the first payment, except for contract or repayment notices.

## Configuration

| Road quality | Travel factor | Assigned vehicles | E.2 availability |
|---|---:|---:|---|
| Unimproved | 0.20× | 2 | All new and reset links |
| Graded | 1.00× | 4 | Build without research |
| Gravel | 1.25× | 8 | Future |
| Paved | 1.50× | 16 | Future |
| Highway | 2.00× | 32 | Future |

- `Tuning.roadQuality` sets speed, capacity, availability and grading seconds. `roadAlignments` keeps Direct at 100 credits and Western at 65. The existing Direct price applies to each of the five newly buildable corridors. Western remains exclusive to the grain shortcut. Both take 30 seconds with up to 15 seconds of local assistance. The bridge deck remains in place during construction. Grading a crossing improves the approaches and the link's speed and capacity.
- `Region.links` defines named physical links, valid geometry and the bridge segment. `Region.freight` defines commercial paths. `RoadNetwork` supplies segment times, quality limits and market projections. Ox speed on a trail is 7.6 studs/s versus 38 graded. Exterior travel, estimated cycles, approach routing and remaining ETA use the same factors. A vehicle booked on a different alignment finishes that leg at trail speed.
- `Tuning.notifications` sets six seconds of display plus 0.8 seconds of fade, up to three visible events (one on compact layouts), eight history entries per view, a 30-second repeat window per disruption or funding issue and a 500-credit freight milestone. History, badges, camera and menu selection are client session state.
- `Tuning.technology` defines the initial branches. `horseTechnology` still requires one established service, 16 cumulative units and 400 investable credits. An ox costs 150 and a wagon costs 300. The existing freight rates, market caps, growth thresholds, disruptions and repair prices are unchanged.
- `Accounts` defines transaction categories, signs, operating profit and capital subtotals. The server publishes two small statements under the existing Freight folder. Menus reuse replicated data, with no client polling remote or new client authority.

## Shared assignment capacity

The server indexes commercial routes by stable ID and checks every link in the selected route before changing a vehicle. Assignment validation and mutation have no yield. A full link rejects the change with the corridor name and used/maximum count. The existing request sequence guard also rejects replayed requests.

A vehicle counts once on each link in the union of its current and pending assignments. During a redirect it retains the current journey's links and reserves the destination links immediately. The common section counts once. A change of mind releases the previous pending links. A pause retains the assignment. Removal releases immediately at an idle yard or after completing the current journey and settling any return cost. Empty positioning trips to a producer do not create a second commercial assignment.

Usage is recomputed after restore and assignment transitions. The replicated Assigned count is derived, never saved independently. A legacy overage keeps all its carts and operations. Routes shows the overage and the feed raises a warning. Additional use is blocked until grading or removal provides space. Other corridors remain usable. Supply and demand still limit actual loads independently. Terminal queues, loading throughput and physical congestion are deferred.

## Financial reporting

| Settled event | Operating profit | Treasury change |
|---|---:|---:|
| Freight unloaded | + payment | + payment |
| Contract completed | — | + bonus once |
| Round trip completed | − trip cost | − trip cost once |
| Accelerated repair accepted | − repair price | − repair price once |
| Vehicle, road or technology purchase | — | − capital investment |
| Advance received or repaid | — | + advance or − repayment |
| Starting funds or trip reservation | — | — |

Available credits equal treasury less reserved trip costs and unpaid advances, floored at zero. Net change measures settled cash flow. A reservation reduces spendable funds before it becomes an expense. A return that spans sessions posts its expense in the session that settles it. E.1 combined expense and profit attributes remain available to existing displays.

Projected operating profit per minute uses cycle time, vehicle costs, expected free disruption delay and recurring market rates. The company projection splits shared replenishment proportionally between competing assigned vehicles. It excludes paused, removing and unfunded vehicles and uses queued destinations for the steady state. Route previews also show the selected vehicle alone, the current available load and the possible payment. Forecasts omit opening stock, positioning time, capital, bonuses and optional paid repairs. With limited demand, a faster cart can run smaller loads more frequently and earn less per minute after the opening backlog. The preview can therefore show a negative change despite faster travel.

## Saves, migration and reset

Schema v1 gains optional `economy.accounts` and `vehicles[].removing`. The existing lease, autosave, retry, shutdown, text filtering, service and disruption workflows remain. Malformed new fields fail validation. Earlier scripts lack support for the expanded road set. Use E.2 to reopen an E.2 save.

E.1 stored explicit road records only for commissioned links. Restore keeps boolean Direct saves, completed alignments, unfinished projects, assistance progress and legitimate purchases. Missing entries now generate trails. No default grade is inferred from a bridge or route. Vehicle IDs, names, technologies, towns, service and contract history survive. Undelivered bookings retain the existing rollback-to-pickup policy. A paid delivery retains its one unpaid return expense. Unassignment requested during a return survives rejoin.

A pre-reporting profile retains its actual all-time freight, bonus and combined expenses. Earlier repair detail, capital and advance cash flow cannot be recovered reliably. The lifetime view shows the known historical totals and labels separate detail as starting at E.2. That boundary persists. New and reset companies have complete reporting from the start.

The [E.1 developer reset procedure](Checkpoint-E1.md#authorized-developer-reset) still requires Studio, cloud storage, a dedicated non-global scope, the developer allowlist, the loaded target and a one-time confirmation. Reset writes the same fresh snapshot as initial creation and retires the old session. Rejoin starts with a closed menu, empty logs and badges, one idle ox, 500 credits, a zero ledger and six unimproved corridors. No public reset remote was added.

## Future technology branches

The UI iterates ordered branches and stable node IDs. A node can name a predecessor, a starting state or a future capability. Vehicle and road nodes read the relevant specifications. A playable addition will also need an authoritative eligibility check, an idempotent purchase or grant, a persisted unlock and a concrete capability. Keep unavailable nodes read-only. For multiple prerequisites, extend the current single predecessor to a list and validate dependency order and cycles before enabling grants.

| Future branch | Example capability and dependencies |
|---|---|
| Animal and motor transport | Larger teams, then trucks requiring suitable roads and energy supply |
| Rail | Track and stations enabling scheduled trains and transfers |
| Maritime | Ports and vessels linking coastal markets |
| Aviation | Airfields and aircraft for time-sensitive freight |
| Space | Launch facilities and orbital transfers after advanced propulsion |
| Warehousing and fulfillment | Storage, consolidation and transfer orders between modes |
| Communications and dispatch | Scheduled dispatch and coordinated multi-leg routing |
| Infrastructure engineering | Higher road grades, specialized crossings and terminal upgrades |
| Energy and propulsion | Fuel, electric traction and later propulsion systems shared across modes |

These are design options only. No additional era, mode, terminal simulation or playable grade is included.

## Progression results

Deterministic Studio simulation in `tests/CheckpointE2_Test.luau` used production Fleet, Economy and Progression, seed 416 and 0.05-second steps. Time starts at dispatch from the depot, including the unimproved approach. Direct grading starts alongside dispatch and finishes at 30 seconds. Both runs purchase a second ox on service establishment and leave it idle for comparability with E.1. Research occurs at the first eligible and affordable step.

| Milestone | Grade Direct | Remain on Direct trail |
|---|---:|---:|
| First paid unload | 0:47.8 | 1:13.0 |
| Contract complete and recurring service | 1:37.9 | 4:34.3 |
| Horse Wagon research purchased | 6:18.2 | 9:02.7 |
| Rivercross expansion | 8:58.2 | 11:16.9 |

Both controlled runs beat the approximate five-minute delivery and ten-minute service targets. Research was earlier than the 20–30 minute human target. These timings exclude exploration and decision time. No human timing distribution was measured. Starting capital covers Direct with 400 left or Western with 435 left. The zero-cash test recovered via a single non-investable advance. Retain existing prices pending fresh-player evidence.

## Validation record

- **14/14 automated Studio cases passed.** Coverage includes reset defaults, all six travel factors, shared capacity, legacy overage, return settlement across saves, repair and capital classification, advances, malformed ledger rejection, mid-journey ETA, queued redirect and removal across rejoin, empty markets and both progression runs.
- For a fresh Studio setup, place the test runner ModuleScript in `ServerStorage.UnitTest.RunUnitTest` and the case ModuleScript in `ServerStorage.UnitTest.Cases.CheckpointE2_Test`. In Play, run `require(game.ServerStorage.UnitTest.RunUnitTest)("CheckpointE2", 15)` from the server Command Bar. The cases use detached fixtures. Normal gameplay in the same Play session uses the configured save adapter, so choose a private test scope for live checks.
- In `E2_20261219_private_1535`, bought a cart, assigned grain, commissioned Direct, completed the contract and observed the 100-credit bonus and recurring operation. Verified the road and service notices, a disruption, badges and history. Renamed both assets via bubble clicks, submitted test strings and reopened with names, assignment, grade, ledger and a fresh session. The reset rejected an unauthorized operator, wrong target, invalid and consumed confirmation. The authorized test reset disconnected and the next server opened the clean snapshot.
- The latest E.1 test record already contained partial E.2 reporting fields when inspected. A copy in `E2_20261219_migration_1540` restored the horse, service and reserved return. A separate older version without reporting fields was copied to `E2_20261219_prior_1542`. It restored 618 treasury, 156 freight, 100 bonus, 38 combined expenses, the named company and cart, a graded shortcut and zero new detail. Research and crossing construction cost 400 and 100 respectively. Rejoining restored both, with the bridge deck still at (105, 9.2, −155). Test copies used separate keys by scope. The original Studio scope setting was restored after testing.
- Server checks rejected an unknown rename target, an overlength name, unsupported road alignment, repeat commission, repeat research, unaffordable wagon and remote repair without charges. A fixture exercised repeated paid repair. The full live disruption-to-paid-repair path remains on the manual checklist.
- Desktop Studio automation exercised all shortcut toggles, focus in Rename, Shift speed 16 → 24.8 → 16, menu and model clicks, contract review, town travel and return, ride, dismount and return. The in-world wall map selected Rivercross. Reviewed daylight and a runtime midnight lighting sample. A client-only width test changed the balance from three to eight digits with the same right edge.
- Studio iPhone 13 simulation rendered a 749 × 330 landscape and 388 × 704 portrait usable area. Fixed portrait controls overlapping the menu. Virtual touch opened Vehicles, Map and its Log, Finances, Technology and Routes across both orientations. Run raised speed to 24.8. Studio reset the scriptable camera during virtual input, so extended touch navigation needs device testing.
- A 120-Heartbeat server smoke sample measured about 18 ms p95 with 719 region descendants in one private fixture. This does not establish performance for large networks or physical phones.

## Manual desktop and mobile checklist

1. On a fresh isolated profile, find Routes without coaching. Record first unload, recurring service, grading strategy and research time. Compare a trail-only run with Direct and Western construction, including work-post help.
2. On desktop, type F/M/R/V/T in native chat and Rename, hover all controls, switch views during a trip, and verify shortcut suppression, Shift release and text readability at night. Check long filtered names and repeated edits.
3. On a physical phone, repeat in both orientations. Verify native chat, movement, jump, Run, thumb reach, soft keyboard, feed taps, log navigation, shop previews, scroll, pan, zoom and bubble versus model taps. Inspect the HQ doorway, wall map and desk at different zoom levels.
4. Fill North with depot grain and timber. Try a third assignment, grade North, retry, pause and redirect. Compare slots with stock and demand. Interrupt loading, return and construction in isolated saves. Rejoin and reconcile service, capacity, repair and cash totals.
5. Ride through an automatic and a nearby paid repair. Check timing and a single charge. Dismount, visit both towns, return to HQ and confirm automation continues. Verify town expansion, new Kingston demand and a wagon purchase after research.
6. Measure low-end phone frame rate and input response around a crowded yard. Review label overlap, map pins, busy roads and late-game list sizes.

## Limits and decisions for review

The solo prototype retains cosmetic vehicle spacing. Crowded yards can still overlap. History is bounded and session-only. Route capacity counts assignments, including pauses and pending reservations. Forecasts approximate shared market allocation. Simultaneous multi-client stress, device frame rates, long-session stability and human pacing remain unverified.

Review whether to adjust research pacing after moderated play, whether longer corridors should cost more than the common Direct price, and whether event history should persist between sessions. Detailed congestion, advanced infrastructure, later eras, multiplayer company roles, monetization and launch remain deferred.

## Files

| Change | Paths |
|---|---|
| Added client | `src/client/LogisticsClient/Hud.luau`, `Management.luau`, `WorldAssets.luau` |
| Changed client | `src/client/LogisticsClient/Overview.local.luau`, `FleetPanel.luau`, `DispatchPanel.luau` |
| Added server | `src/server/LogisticsServer/Accounts.luau` |
| Changed server | `src/server/LogisticsServer/Company.legacy.luau`, `CompanyData.luau`, `Fleet.luau`, `FreightEconomy.luau`, `Landscape.luau`, `Progression.luau` |
| Changed shared | `src/shared/LogisticsShared/Tuning.luau`, `Region.luau`, `RoadNetwork.luau` |
| Added tests | `tests/RunUnitTest.luau`, `tests/CheckpointE2_Test.luau` |
| Documentation | Added `docs/Checkpoint-E2.md`. Updated `README.md`, `docs/Checkpoint-E1.md` and `docs/LOGISTICS_Prototype_MVP_v0.1.md`. |
