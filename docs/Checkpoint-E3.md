# LOGISTICS Checkpoint E.3

World immersion, transportation realism and companionship · 19 December 2026

[Prototype MVP](LOGISTICS_Prototype_MVP_v0.1.md) · [Checkpoint E.2](Checkpoint-E2.md) · [Developer reset](Checkpoint-E1.md#authorized-developer-reset)

Implemented in the repository and synced to **LOGISTICS – Private Test**, place `116539356180569`. No publication. Studio results below come from scripted checks and detached fixtures. Product-owner acceptance, human pacing and physical phone testing remain open.

## Status

| ID | Status | Delivery and evidence |
|---|---|---|
| E3-01 | Implemented | Three independent weather regions. Verified the four conditions, a gradual boundary crossing, HQ shelter and a timed bolt followed by thunder playback. |
| E3-02 | Implemented | Fixed physical signs, a working HQ rename surface and map-only location pins. Verified the filtered HQ name across a rejoin. |
| E3-03 | Implemented | Directional lane spacing, first-arrival yard reservations, off-road parking and a Queued state. Tested mixed fleets, tight bends, disrupted leaders, saved returns and settlement. |
| E3-04 | Implemented | One shared 0.90 speed multiplier. Checked both vehicle types, every current corridor, forecasts and timed deliveries. |
| E3-05 | Implemented | Free optional dog in one saved town. Tested adoption, duplicate rejection, following, travel, riding, naming, rejoin and the isolated developer reset. |

## Transportation and finance

**Three separate limits apply.** E.2 still counts a vehicle once on each link in the union of its current and pending assignments. Pauses retain reservations and upgrades raise the limit. A lane or yard may be busy even with assignment slots free. A free loading position still needs available supply, demand and operating funds.

`Fleet` retains the journey phase and all financial decisions. `Traffic` measures distance along each road, alignment and direction. A following team can advance only to the leader's position minus both vehicle half-lengths and the clear gap. A faster team matches a moving leader or waits at the stop. Distance and the displayed model stop together. No unused movement time carries over. Lane offsets apply to the centre of the whole team, with extra clearance and blended steering around bends.

Each node has one shared loading, unloading and turning area. The first vehicle to request it gets priority, with fleet order breaking ties. Vehicles release their previous area on the way out before requesting the next one. The owner keeps the space through loading or unloading and departure. Idle, paused and market-limited vehicles use individual staging spaces outside the lane. Vacancies can be reused and the depot and Kingston have additional rows with separate access lanes. Assignment changes and saved returns use the same movement rules.

A blocked vehicle shows **Queued** and suppresses a stale next-load time. On release the server recomputes its estimate. Repairs, pause requests and pending changes still refer to the underlying journey. A disruption retains its lane position. Booking reserves stock, demand and trip cost once. Payment and any one-time contract reward post on successful unload. The return settles the trip cost once. An accelerated repair posts once when accepted.

**Routes** shows the estimated cycle and operating profit before queues. Active services also show settled route profit this session and, after 60 seconds, the average per minute since joining. The denominator includes idle time. The numerator includes freight, settled trip expenses and repairs. A return from an earlier session can initially show a loss. Bonuses, advances and capital remain separate. **Finances** keeps the session and lifetime statements and a steady-state forecast. Market limits can result in small loads even on a fast road.

### Configuration

| Setting | E.3 value |
|---|---|
| `Tuning` transport speed | Ox 38 × 0.90 = 34.2 studs/s. Horse 61 × 0.90 = 54.9 studs/s. Unimproved speeds 6.84 and 10.98. |
| Road quality speed / assignment slots | Unimproved 0.20× / 2, graded 1.00× / 4, future gravel 1.25× / 8, paved 1.50× / 16, highway 2.00× / 32 |
| Vehicle length / centre ahead of model pivot | Ox 18 / 4.75 studs, horse 22 / 3.2 studs |
| `Tuning.traffic` | Lane offset 6.5 studs per direction, clear gap 5, sharp bend allowance 8, bend widening coefficient 0.65 |
| Yard movement | Radius 36 studs, merge distance 18, braking distance 10, occupied approach cap 12 studs/s, retry delay 0.3 s |
| `Region.parking` | Per-site starting space, stride, depth, optional aisle offset, row width and access lane |

Only base transport speeds changed. Walk and run remain 16 and 24.8 studs/s. Loading and unloading each take two seconds. Construction, assistance, disruption frequency, repair durations, capacities, purchase prices and freight rates retain their E.2 values. Graded road surfaces and the bridge have room for the two lanes.

## Weather and signs

`Climate.at` uses the bridge midpoint at X = 105 to define the eastern Highlands. On the west side, the midpoint between the farm and depot at Z = 47.5 separates Farmland to the south from the Valley. `Weather` owns each region's condition, expiry and next strike on the server. The server checks timers twice per second and replicates the condition and strike timestamp on region folders. Players use the same region state. The solo company restriction remains in effect.

| Region | Sunny | Cloudy | Rainy | Thunderstorm | Duration in seconds |
|---|---:|---:|---:|---:|---:|
| Highlands | 52 | 30 | 14 | 4 | 110–260 |
| Valley | 42 | 33 | 20 | 5 | 95–240 |
| Farmland | 40 | 30 | 23 | 7 | 90–210 |

These are relative weights in `Climate.regions`. Random transitions exclude the current condition and renormalize the remaining weights. Add geography in `Climate.at` and supply a climate entry for a new region. No freight, market, construction or disruption calculation reads weather.

`WeatherView` blends local cloud cover, tint, saturation, rain and audio over a full-scale interval of eight seconds. The existing 480-second server day still controls time, brightness and ambient lighting. Storms schedule strikes 22–50 seconds apart. A brief five-segment bolt fades in the world and thunder follows 1.4 seconds later. There is no screen flash. Rain stops on the strategic map and under the HQ roof, with reduced indoor audio. The two free Creator Store audio references are [Rain-Seamless Loop by F_ergy](https://create.roblox.com/store/asset/5911952995) and [Thunder Distant Boom by ProSoundEffects](https://create.roblox.com/store/asset/9120018172).

### Studio weather controls

In Play, use the **server** Command Bar. Substitute any region name or condition from the table. The server ignores overrides outside Studio.

```lua
local zones = workspace.LogisticsRegion.Weather
zones.Valley:SetAttribute("Force", "Thunderstorm")
zones.Farmland:SetAttribute("Force", "Rainy")
zones.Highlands:SetAttribute("Force", "Sunny")
```

Wait for the blend, then walk south from the depot past Z = 47.5 or cross the river. To resume random transitions, run the following in the same server.

```lua
for _, zone in workspace.LogisticsRegion.Weather:GetChildren() do
    zone:SetAttribute("Force", nil)
end
```

`Landscape` mounts gold-edged, dark surface signs on the HQ lintel, producer buildings, town facades and growth markets. The mine uses its tunnel beam. The mill and return posts have signs facing both approaches. The dispatch desk has a fixed label. Location pins stay on the strategic map. `WorldAssets` attaches a PlayerGui copy of the HQ sign to the same face for input. Click or tap the sign to rename, or inspect the building separately. Public signs are read-only. Nearby vehicle labels retain the pencil control and prefer the nearer label when two overlap.

## Companion and persistence

The optional dog waits eight studs west of the arrival point in either Rivercross or Kingston. Walk close and select **Adopt dog • Free**. Adoption has no purchase, unlock, upkeep or economic effect. Click or tap the dog or its name to open Rename. The server checks the active company, player, pet ID, living character, riding state and distance for adoption. The one-time state change does not yield. Duplicate requests cannot add another dog.

`Companions` publishes the owner's saved state. `CompanionView` renders one owner-local model, using the type registry and `Tuning.companions`. The original dog uses anchored, non-colliding parts, a walking or running gait, a wagging tail and a sitting pose. A short trail of up to 32 player positions guides it around corners. Ground rays and sphere sweeps allow direct shortcuts and reject obstructed steps. Recovery checks nearby positions against terrain and vehicle footprints. Riding and death hide the model. Dismount, respawn and long travel restore it nearby. Leaving removes the local model and connections.

| Dog setting | Value |
|---|---|
| Default name / company-local ID | Dog / `dog_01` |
| Adoption range / following distance | 12 / 4.5 studs |
| Walk / catch-up speed | 17 / 30 studs/s |
| Sit / blocked recovery | 3 / 2 seconds |
| Distance recovery | 42 studs |

A future type needs a builder, tuning and an allowed record type. Multiple ownership would extend the single record to an ID-indexed collection and select an active ID. E.3 supports one dog per owner.

Schema v1 gains an optional `companion` record with `id`, `kind`, `town`, `adopted` and optional filtered `name`. A missing record initializes once during the same atomic update that acquires the company lease. The opportunity survives rejoining before adoption. Malformed records fail validation and remain protected from overwrite. Older progress stays intact. Continue using E.3 to write these saves.

Company, vehicle and dog renames share the server's ownership checks, 24-character limit, Roblox broadcast text filtering and a one-submission-per-minute cooldown per player. Saved names are filtered again on join. A failed filter leaves a safe display default and preserves the saved value for a later retry.

Lane membership, yard reservations, parking, regional weather, dog position and per-route session statistics are transient. Undelivered cargo follows E.2's pickup rollback. The saved disruption roll and any repair state remain with the existing assignment. Paid freight resumes an empty return with one outstanding cost. Assignment counts are rebuilt. The server-only reset retains the Studio, cloud, private scope, developer allowlist, loaded target and single-use confirmation guards. It writes a fresh profile with a new adoption opportunity.

## Progression results

The deterministic cases use production Fleet, Economy and Progression, seed 416 and 0.05-second ticks. Timing begins at depot dispatch. Direct grading starts alongside dispatch and ends at 30 seconds. A second ox is purchased on service establishment and left idle. Research is purchased at first eligibility. The live Studio run used scripted input on the isolated cloud fixture with the same strategy, before the final parking refinements. The third unload took about 20 seconds longer than the preceding cycle.

| Milestone | E.2 Direct simulation | E.3 Direct simulation | E.3 trail simulation | E.3 live Direct |
|---|---:|---:|---:|---:|
| First paid unload | 0:47.8 | 0:53.8 | 1:21.8 | 0:53.85 |
| Contract and recurring service | 1:37.9 | 1:48.1 | 5:04.1 | 2:07.95 |
| Horse Wagon research | 6:18.2 | 6:26.55 | 10:00.5 | ~6:26 |
| Rivercross expansion | 8:58.2 | 9:06.55 | 12:28.7 | Not timed |

The live company reached 16 delivered units at 386.25 seconds and purchased research immediately afterward. Both simulated strategies and the live run cleared the approximate five-minute delivery and ten-minute service targets. Research remained well ahead of the 20–30 minute target. These runs exclude human learning and discovery. Retain current pricing and market rates pending fresh-player evidence.

### How much do queues cost?

A separate ten-minute stress comparison assigned one ox and one already unlocked wagon to the same grain shortcut at time zero. Direct was either already graded or remained a trail. The test-only control gives each vehicle a separate traffic controller while keeping shared market reservations and the same road quality. Neither trial buys research or equipment. Profit excludes the contract bonus and includes only settled operating costs.

| Road and traffic | First unload | Service | Units | Profit in 10 min | Combined traffic delay |
|---|---:|---:|---:|---:|---:|
| Trail, separate controllers | 0:52.7 | 1:40.4 | 23 | 188 cr | 0 s |
| Trail, shared traffic | 1:21.8 | 2:35.9 | 19 | 144 cr | ~149 s |
| Graded, separate controllers | 0:32.45 | 0:45.25 | 24 | 156 cr | 0 s |
| Graded, shared traffic | 0:49.3 | 1:07.4 | 23 | 200 cr | ~94 s |

**Trail congestion was material.** Over ten minutes, profit fell by 44 credits (23.4%) and four fewer units arrived. The faster wagon could not pass the ox. On graded Direct, service also started later, but the shared run earned 44 more credits despite moving one fewer unit. The graded control settled 132 credits of costs against 288 freight credits. The shared run settled 76 against 276. Dispatch timing changes load sizes in a demand-limited market and the cutoff can leave a return unpaid. This single seed does not establish a general profit benefit from congestion. Neither paired run missed the service target. Track partial loads and time spent queuing in longer playtests before tuning.

## Validation record

**25/25 automated cases passed** on the private Studio server, including all 14 prior cases and 11 E.3 cases. The final run took about 3.15 seconds. For a fresh Studio setup, place `RunUnitTest` and `FleetFixture` directly under `ServerStorage.UnitTest`, with `CheckpointE2_Test` and `CheckpointE3_Test` under its `Cases` folder. All four are ModuleScripts. Run in Play from the server Command Bar.

```lua
return require(game.ServerStorage.UnitTest.RunUnitTest)(nil, 20)
```

The cases use detached fixtures. The live company in a Play session still uses its selected adapter. Choose an isolated private scope before live testing.

- Production-module checks cover all six roads, cost and revenue classification, capacity and overages, booked returns, redirects, progression, region changes, companion migration, speed tuning, both repair paths and released queues. Two restored paid returns settled exactly eight credits in the new session and released their assignments without another payment.
- Oriented footprint checks include the animal and hubs on every sampled step. They caught a restored return crossing a parking bay, a tight Western bend conflict and an intersection with the farm parking aisle. Retested after moving the bays, blending turns, adding bend margins and separating the farm aisle. A supplemental 36-seed run dispatched ten vehicles at varied intervals and 50–73 ms step sizes across both alignments. All 36 runs delivered more than 12 units without sampled overlaps. Four previously sensitive seeds remain in the suite.
- A scripted desktop click on the HQ sign opened Rename. The filtered name **Valley Freight** appeared on the sign and in company state and returned after rejoining. Reviewed HQ and Kingston signs, the wet town, daylight HUD and the midnight dispatch interior in Studio captures. In a final live Routes check, 72 freight credits less eight settled operating costs gave 64 credits in both Routes and Finances.
- Forced all four conditions at midday and midnight. At both times the client settled at 8%, 74%, 89% and 98% cloud cover respectively. Rain and thunderstorm enabled four local emitters and rain playback outdoors. Sunny and cloudy had none. Walking from Z = 30 to 70 changed cover from 8% through intermediate readings to 89%. The dog stayed about four to five studs away. HQ shelter disabled all emitters. Both audio assets loaded and a five-part lightning bolt preceded thunder playback. No human audio assessment was performed.
- Live cloud checks used only `E3_20261219_private_1142`. The pre-companion company retained its two vehicles, graded road, contract and research. Remote adoption and a premature rename failed. In Kingston a valid adoption followed by another request left one dog. Name **Pip** passed filtering, persisted and reopened in Rename. Scripted movement exercised walking, running, the HQ doorway, both towns, ride suspension, dismount, death and respawn. On a hill descent the dog followed the slope, briefly fell about 31 studs behind at a steep edge and recovered to about 4.4 studs away.
- The server-only developer reset rejected an invalid operator, wrong target, bad confirmation and reuse. The authorized reset reopened with 500 credits, one ox, zero ledger activity, no research and a new unadopted dog in Rivercross. A second rejoin retained that town. A simulated portrait touch then adopted the dog. No earlier player scope was reset. Play stopped, the simulator returned to default and the previous `TestDataStoreScope` was restored.
- Studio iPhone 17 Pro simulation used Sensor orientation, CoreUISafeInsets and device-safe clipping. Usable HUD areas were 750 × 323 landscape and 401 × 720 portrait. The first portrait pass clipped the adoption action. After the fix its full 144 × 36 bounds fit and a virtual touch completed adoption. Some captures contained only the interface layer. The subsequent simulated portrait rename tap was inconclusive. Desktop dog rename input was verified. No physical-device test was performed.

## Performance observations

Traffic uses the existing server update cadence with a minimum 0.05-second interval. Road sections are prepared at journey changes and following checks only scan the same directional lane. Parking and queued turns use transient tables. Replicated changes cover status, forecasts and settled transactions. No vehicle rigid-body simulation or new polling remote was added.

The weather view updates at most ten times per second and reuses four nearby emitters. Each emits at most 78 particles/s with 0.47-second lifetime. The dog uses at most 12 updates/s before adoption and 30 afterward, with bounded trail history and no per-frame pathfinding jobs. Traffic avoidance checks the local fleet. Sign surfaces are fixed. Vehicle label overlap is resolved five times per second.

A 120-Heartbeat sample in the two-vehicle private fixture during a storm measured about 18.0 ms server p95 and 18.1 ms client p95, with 747 server and 777 client region descendants. This measures frame intervals in one Studio run. It does not isolate subsystem cost or predict mobile frame rate. The larger traffic runs used detached simulations.

## Manual desktop and mobile checklist

1. **Desktop exploration.** Try F, M, R, V and T, typing in chat and Rename, Shift release, the event feed, wall map, travel and return. Approach signs from several angles and inspect long names at night. Check that tapping the HQ sign edits the company and a public plaque stays read-only.
2. **Weather.** Force all four states in adjacent regions. Walk and ride across each boundary, inspect midday and midnight lighting, shelter in HQ and compare indoor sound levels. Check the map and HUD in a storm. Confirm identical prices, speed and repair rules.
3. **Fleet.** Fill North with different services, reject an excess assignment, grade it and retry. Test Direct and Western, opposing traffic, the bridge, loading, a stopped leader, free repair, nearby paid repair, ride and dismount. Compare Queued, next-load estimates, settlement and the one-time contract bonus.
4. **Save and recovery.** In a disposable private scope interrupt loading, a paid return, a queued redirect, a repair and road construction. Reconcile stock, costs, assignments and company names on rejoin. Exercise the authorized reset on a disposable fixture only.
5. **Dog.** Visit both towns without adopting, rejoin and find the same opportunity. Adopt, try a duplicate, rename and rejoin. Walk and run around buildings and slopes, enter HQ, reverse direction, sit, ride, dismount, fast travel and respawn. Look for separation, camera obstruction or unsafe recovery.
6. **Physical phone.** Repeat in both orientations with touch movement, Run, jump, native chat, dog and HQ rename, keyboard dismissal, map drag and zoom, menus, badges and log navigation. Check thumb reach, overlapping labels, rain density, audio and frame pacing in a crowded yard.
7. **Progression.** Time new players from first control to dispatch, paid unload, recurring operation, grading, research and wagon purchase. Compare one-cart and mixed-fleet routes over several market cycles. Record waiting time separately from supply and demand delays.

## Limits and product-owner review

- The existing private prototype still runs one active company per server. Regional state is shared on the server. The dog is rendered for its owner. Concurrent multiplayer company behavior and observer-visible companions remain future work.
- Each yard has one shared position. Parking relocation and terminal turnarounds are simplified. More berths would need additional physical lanes. Extremely large legacy fleets, prolonged saturation and every possible timing or alignment change have not been exhaustively tested.
- Shelter checks cover the accessible HQ roof. More enterable buildings will need roof bounds. The dog can reposition after a steep drop or obstruction. Device audio quality, camera comfort and low-end mobile performance need human review.
- Review whether mixed trail delays warrant more player guidance and whether early research needs adjustment after observed first-time play. No price, reward or demand changes were made. Decide whether public companion visibility is desirable before expanding beyond the solo prototype.

## Files

Paths in each row are relative to the listed folder.

| Folder | Added | Modified |
|---|---|---|
| `src/shared/LogisticsShared` | `Climate.luau` | `Region.luau`, `RoadNetwork.luau`, `Tuning.luau` |
| `src/server/LogisticsServer` | `Companions.luau`, `Traffic.luau`, `Weather.luau` | `Accounts.luau`, `Company.legacy.luau`, `CompanyData.luau`, `CompanyStorage.luau`, `Fleet.luau`, `FreightEconomy.luau`, `Landscape.luau` |
| `src/client/LogisticsClient` | `CompanionView.luau`, `Dog.luau`, `WeatherView.luau` | `FleetPanel.luau`, `Management.luau`, `Overview.local.luau`, `WorldAssets.luau` |
| `tests` | `CheckpointE3_Test.luau`, `FleetFixture.luau` | `CheckpointE2_Test.luau` |
| `docs` | `Checkpoint-E3.md` | `Checkpoint-E2.md`, `LOGISTICS_Prototype_MVP_v0.1.md` |
| Repository root | — | `README.md` |
