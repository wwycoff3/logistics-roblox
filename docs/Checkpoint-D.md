# LOGISTICS Checkpoint D

TECH-01, EVO-01 and SAVE-01 extend the [prototype baseline](LOGISTICS_Prototype_MVP_v0.1.md). The local place uses the existing Script Sync folders.

## Manual playtest

1. Open the local `LOGISTICS-Prototype.rbxl` and press **Play**. Open **Fleet → Technology**. Check the current ox cart, the Horse Wagon capabilities, available credits and the unlock requirements. Confirm the company starts with 500 credits and one ox cart.
2. Establish the grain service by delivering eight grain units from Westfield Farm to Rivercross. Keep hauling until the company has delivered at least 16 units across any markets. The map shows each town's own delivery count. **Unlock Horse Wagon** costs 400 credits, and the original carts and service remain available.
3. Confirm the wagon freight stand appears at Rivercross. Buy a horse wagon for 300 credits in Fleet, select it and assign a route. A full load is four units. On the grain route via the depot, the wagon takes about 20 seconds per round trip plus any initial positioning or market wait. A full load pays 48 credits and the completed return charges eight.
4. Deliver 20 units to one town and watch for the freight market expansion and notification. Deliver more units to the same town and verify there is still one market. Try pausing or moving a wagon to a different market during a trip.
5. For independent-session restoration, use a separately approved private test experience. Build or commission a road, assign carts, complete the contract and unlock the wagon. Leave during an outbound trip, then repeat during a return and during construction. Rejoin in a fresh server after each. Compare the treasury, fleet, route and pause state, contract and service, and town visuals to the last successful save. A returning vehicle completes its empty return and charges its outstanding expense once. Construction resumes with the time that remained when it was saved.

## Save behavior

- Each profile uses a stable player ID, a versioned snapshot and an expiring write lease. Autosaves run every 30 seconds, with bounded retries and another attempt after a failed autosave. Departure and shutdown attempt a final save. A hard crash or a final save failure can roll back progress to the last successful snapshot.
- Undelivered cargo returns to producer stock in the snapshot, up to its capacity. Its vehicle restarts from its last pickup or staging point. Completed unloads retain their payment and contract progress. A saved return restarts from the destination, so it can take longer than the interrupted return. Production, town consumption, construction and earnings advance only during play.
- Studio's local adapter serializes snapshots to JSON and retains them for the life of the test server. Stopping Play clears that adapter. The local tests cover failure injection. The private cloud test below covers persistence between fresh Studio servers.
- For an approved cloud test, use a private test experience in its own universe. Set the server `Company` script's numeric `CloudUniverseId` attribute to the test universe ID and set `AllowStudioCloudTest` to true. In that test experience, enable **Experience Settings → Security → Enable Studio Access to API Services**. If MCP directly inspects the store, grant the matching **Save & load data** scopes for that test. The connected local place uses the in-memory adapter.
- Tune vehicle costs and speeds, technology gates and town growth in `Tuning.luau`. Existing market balances still cap freight volume. A faster wagon may spend more time waiting when demand is thin.

## Studio validation

- A local fleet simulation measured 20 seconds for a fully loaded wagon on the starter route, four units delivered and an eight-credit return expense. Progression rejected missing service, low volume and insufficient funds. A repeated unlock or completion did not charge or reward twice.
- A local company reopen restored the treasury, both vehicles, wagon technology, the completed contract and service, and one copy of each Rivercross transformation. A road resumed with about 14.7 seconds left and completed without a second charge. A separate trip snapshot restored a paid delivery on its empty return and a pending reassignment.
- The failure tests verified bounded retries, visible save and load errors, rejection of a stale writer, and preservation of an unreadable save. Local adapter tests are distinct from a fresh-server check using Roblox DataStore.

## Private Roblox DataStore verification

- Verified three separate Studio Play sessions against Roblox DataStore in **LOGISTICS - Private Test** (universe `10790463208`, place `116539356180569`). The test bootstrapped a fixture through the freight economy, then used the normal company requests, vehicle movement, save and restore paths in the isolated `CheckpointD_20261219_MCP_01` scope. A second write lease was rejected while the first session held it.
- The first restart restored 68 credits, both vehicle types, Horse Wagon technology, the completed 8/8 grain contract, the recurring service, and both Rivercross structures. The saved wagon return charged eight credits once, leaving 60. The queued and paused ore assignment survived. The road resumed with roughly 11 seconds left at the save and opened without another charge.
- The next restart restored the open road with the same 18 road sections and one copy of each town structure. The interrupted outbound load returned to stock and earned nothing, and the parked fleet earned nothing between sessions.
- A fresh matching grain delivery after restoration paid 24 credits and charged four on return. The contract stayed at 8/8 with its original 100-credit bonus. The final cloud read confirmed 80 credits in treasury, 336 in freight revenue, 56 in operating expenses, and a released lease. The temporary test harness ran only in Play and was removed.
