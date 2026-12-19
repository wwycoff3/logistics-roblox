# LOGISTICS Checkpoint E.1

This is the historical E.1 record. [Checkpoint E.2](Checkpoint-E2.md) updates road defaults, speeds, shared assignment capacity, finance reporting and controls. The developer reset procedure below remains applicable and now writes the E.2 starting snapshot.

## Status

| ID | Status | Delivery and evidence |
|---|---|---|
| E1-01 | Implemented | Two-pass hill and tree placement. Studio surface rays verified 190 trunk roots, including 27 on hills. |
| E1-02 | Implemented | Surveyed grain corridors carry freight at 0.10×. Studio samples measured roughly 3.6 studs/s on the trail and 37.2 studs/s after grading for the 38-studs/s cart. The bridge remains the designated river crossing. |
| E1-03 | Implemented | Walk-in HQ, named signage, world map desk, and in-room dispatch button. HQ proximity and board opening passed in Studio. |
| E1-04 | Implemented | Town teleports start at HQ. Town posts and the return button go back to HQ. Studio verified the outbound and return requests. |
| E1-05 | Implemented | Travel to an active vehicle, ride, dismount, and return to HQ. Studio verified riding through disruption and repair, resuming movement, and releasing the avatar on return. |
| E1-06 | Deferred | Historical art remains out of scope. |
| E1-07 | Implemented | One disruption roll per shipment. Studio verified automatic and accelerated resolution in the simulation and a live ride-and-repair request with one charge. |
| E1-08 | Implemented | Continuous configurable day/night clock with a gradual blend and night ambient light. Studio verified server time advancement, night lighting values and the client clock readout. |
| E1-09 | Implemented | HQ dispatch shows vehicle states, routes, grain service, construction and growth opportunities. It links to Fleet, Map, vehicle inspection, repair and travel. |
| E1-10 | Implemented | Data-driven quality speeds and an availability gate. Only grading is offered. The quality definitions provide a place for upgrade prerequisites, durations and costs. |
| E1-11 | Implemented | Cargo animations remain. World vehicle labels distinguish loading, hauling, unloading and disruption/repair. Survey markings and the construction worksite show unfinished work. |
| E1-12 | Implemented | Actionable route, market, fleet and vehicle alerts. Routine delivery notices are suppressed after the first payout, with exceptions for contract completion and advance repayment. |
| E1-13 | Implemented | Fleet estimates show the selected vehicle's currently available load, runtime, revenue, operating cost and sustainable net per minute. The grading preview shows investment cost, duration and projected change in sustainable profit. |
| E1-14 | Implemented | Town growth raises stock capacity and recurring demand once. Kingston adds grain demand and opens a new grain route. Studio verified its demand attributes, route availability and cross-session restoration. |
| E1-15 | Implemented | Stable existing per-company cart IDs and numbered default callsigns. |
| E1-16 | Implemented | Distinct map arrow with avatar position and heading. Its visibility and readability need device review. |
| E1-17 | Implemented | Roblox-filtered company names display in Dispatch and on HQ signage. Studio saved and restored a test name. |
| E1-18 | Implemented | Roblox-filtered callsigns persist independently of cart IDs. Studio saved and restored a test callsign. |
| E1-19 | Partially implemented | Opposing lane offsets and a bounded render-only stagger reduce overlap while leaving freight timing independent. Vehicles can still overlap around yards, junctions and when the visual slots repeat. |
| E1-20 | Requires manual validation | Touch controls and scrollable panels are present. See the device results and checklist below. |
| E1-21 | Implemented | Studio simulation measured both starting strategies. New-player wall-clock timing still needs participants. |
| E1-22 | Implemented | Studio-only server command with a developer allowlist, single-use confirmation and an isolated save-scope guard. Studio rejected an unauthorized caller, the wrong target and a bad token, then reset a synthetic profile and reopened it at the starting state. |
| E1-23 | Implemented | Shift sprint and touch Run/Walk toggle. Camera switching, text focus and riding clear sprint. Studio verified the server speed changes. |

## Configuration and saves

- `Tuning.luau` sets road quality multipliers to 0.10×, 1.00×, 1.25×, 1.50× and 2.00×. Grading costs 100 credits for Direct or 65 for Western and takes 30 seconds. Base roads and the bridge remain graded. An in-progress upgrade keeps the trail speed. Work that finishes on a different alignment affects new legs, while vehicles already on the old path finish that leg at trail speed.
- Disruptions have an 8% chance per booked shipment. Automatic repair takes 20 seconds. A nearby player can pay six credits for a four-second repair if it saves time. The expense appears in the operating ledger. Estimates assume the player waits for free repair.
- A game day lasts 480 real seconds. Avatar walking speed is 16 studs per second and sprinting uses a 1.55× multiplier. The movement estimate uses the vehicle's own speed. Lane offsets are cosmetic.
- The existing 20-unit growth milestone adds three demand capacity, 0.5 units per minute, and two units of opening demand per commodity. Kingston grows into a grain market at that milestone. The initial treasury, vehicle and technology prices, freight rate and contract bonus are unchanged.
- Save schema v1 reads old profiles with defaults for missing optional company names, callsigns and disruption states. The old built-road and alignment fields still determine road quality. Growth capacity is derived from the existing saved town flags, so loading cannot repeatedly grant opening stock. Mid-outbound cargo follows the existing rollback-to-pickup policy. The recorded disruption roll and paid repair state survive the rollback while the same assignment remains in effect. A saved return retains its existing expense reservation. Avatar position, rides and time of day are session state.

## Progression test

These are **simulated dispatch-to-milestone times** using actual Studio modules, unmodified rates, a fixed disruption seed, and immediate actions. The tester buys a second ox cart when the service starts and keeps the original working. Road grading starts alongside dispatch in the graded scenario. An extra ox cart is affordable immediately from the starting balance.

| Milestone | Grade Direct | Use Direct trail |
|---|---:|---:|
| First paid unload | 0:36 | 1:15 |
| Recurring service | 1:27 | 7:46 |
| Buy a second ox cart after service | 1:27 | 7:46 |
| Road improvement complete | 0:30 | Skipped |
| Horse Wagon unlock | 6:07 | 17:08 |
| Town expansion | 8:47 | 21:29 |

Both strategies met the five- and ten-minute simulated targets. Grading makes the technology milestone earlier than the 20–30 minute playtest target, and the trail is closer to the target. Keep both choices available for evaluation. Measure decision time, optional exploration and the strength of the grading incentive with new players before changing prices or requirements.

## Validation record

- Studio tested both road speeds, actual trail freight, a live ride through a paid repair, a rejected remote repair, repeated repair and commission requests, town teleport and return, server walking and running speeds, and time advancing into a night with retained ambient lighting. The automatic repair and single disruption roll passed deterministic module assertions.
- The authorized private experience used the isolated `E1_20261219_playtest_01` scope. A fresh server restored the renamed company and cart, Kingston growth, an unpaid return expense and an unfinished direct upgrade. The returning cart charged four credits once, and the same route reached normal speed once graded. The older E profile was checked read-only against the E.1 validator.
- A smoke sample of 240 server Heartbeats measured a p95 interval of 18 ms and 665 generated world descendants after grading. This is a single Studio fixture measurement.
- The isolated reset regression caught and fixed a client callback that could read the removed world during disconnect. The rerun logged the expected reset disconnect and reopened with 500 credits, one cart, and no roads, technology, contracts, services or town progress beyond the starting state. Existing player scopes were left intact.
- The simulated iPhone selected Touch input, but the connected Studio camera reported a 1×1 rendered viewport and virtual touch did not arrive. Physical mobile and keyboard gestures, night readability, and device frame rates remain for manual review. The server accepted the run/stop requests and set the correct speeds, but the virtual Shift test did not exercise the input binding.

## Files

- Shared configuration and simulation helpers: `Tuning.luau`, `Region.luau`, `RoadNetwork.luau` (new), `WorldClock.luau` (new).
- Server: `Company.legacy.luau`, `CompanyData.luau`, `CompanyStorage.luau`, `Fleet.luau`, `FreightConfig.luau`, `FreightEconomy.luau`, `Landscape.luau`, `Progression.luau`, `PlayerOperations.luau` (new), `TripDisruption.luau` (new).
- Client: `Overview.local.luau`, `FleetPanel.luau`, `DispatchPanel.luau` (new).

## Studio checklist

1. In Play, enter the HQ doorway and open the desk map or the in-room **Dispatch map** button. Confirm the company name, map and Fleet links. Open the strategic view and check that the purple arrow follows avatar movement and turning.
2. Use the desk to visit Rivercross and Kingston. Return using a town post and then using **Return to HQ**. Check that the vehicle has kept its assignment and the ledger continues while travelling.
3. Assign the ox cart to the grain shortcut before grading. Compare the trail estimate, commission Direct or Western, and check the new ETA and visible speed. Compare the free via-depot route. Confirm the cart uses the bridge on an eastbound route.
4. From HQ, visit and ride an active cart. Let one disruption resolve automatically. For another, approach or ride the cart and select **Accelerate repair**. Compare the timers, confirm one charge, and try again. Test dismounting, pausing at a yard, dying and returning to HQ.
5. Complete the contract, buy a second cart, unlock Horse Wagon, and grow both towns. Compare the demand display and Kingston's new grain opportunity. Observe vehicle spacing and badges at a shared yard.
6. Rename the company and a vehicle. Stop and restart in an isolated private cloud scope. Verify both names, route, treasury, construction quality, disruption state and town progression. Interrupt a return after unloading and verify its operating expense settles once.
7. On desktop, hold and release Shift through camera switching and chat/text focus. On phone, test the native thumbstick, Run/Walk, map dragging and zoom, vehicle markers, HQ and return post prompts, Dispatch scrolling and the construction/fleet buttons. Check daytime and night for readability and measure performance on a physical low-end phone.

## Authorized developer reset

Use the isolated **private** test place with Studio API access. On the server `Company` script, set `CloudUniverseId` to that universe and `AllowStudioCloudTest` to true. Set `TestDataStoreScope` to a dedicated non-global scope, `DeveloperResetEnabled` to true and `ResetDeveloperUserIds` to a comma-separated string of exact Roblox user IDs. The BindableFunction is created only inside Studio with cloud storage and that test scope. Normal saves continue through the standard adapter.

In the **server** Command Bar, choose the authorized developer and loaded test player. In the solo prototype they are generally the same player. Request a token first:

```lua
local player = game.Players:GetPlayers()[1]
local reset = game.ServerStorage.LogisticsDeveloperReset
local _, token = reset:Invoke(player, player.UserId)
print(token)
```

Review the selected scope and player before confirming. Within 30 seconds, run the same invocation with the returned token as the third argument:

```lua
local player = game.Players:GetPlayers()[1]
local reset = game.ServerStorage.LogisticsDeveloperReset
print(reset:Invoke(player, player.UserId, "PASTE_THE_CONFIRMATION_TOKEN"))
```

The reset drains an outstanding save, writes the starting snapshot under the current lease, releases it, and disconnects the old session before rejoining. There is no client reset remote. If the storage result is uncertain, the old session is retired so it cannot restore its stale state. Use a separate scope for destructive testing and clear temporary reset attributes when finished.

## Product-owner review

- Compare graded and trail pacing with new players before changing early technology requirements or freight prices. Grading made the largest difference in the controlled run.
- Have physical-phone testers check the headquarters doorway and desk, dispatch panel, map pan and zoom, touch sprint, ride return controls and nighttime visibility. The full control and touch review was blocked by the Studio viewport.
- Check whether visual spacing is sufficient at busy yards. A fuller queue would affect the presentation and deserves review before changing simulation timing.
