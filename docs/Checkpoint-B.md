# LOGISTICS Checkpoint B

The prototype implements INF-01, INF-02, FLEET-01 and FLEET-02. The company and world reset when the Studio play session ends.

## Decisions

- Commission the gold Westfield Farm to Rivercross shortcut. The white survey remains visible before commissioning. Alignment selection is scheduled for INF-03.
- Road construction runs on the server. Nearby prompt interactions remove up to five seconds each, with a two-second cooldown and a cumulative 15-second cap at the default tuning.
- The starter cart parks at the existing depot. Additional carts park beside it. A cart follows open roads to its pickup yard, loads two representative cargo pieces, drives to the destination, unloads and returns empty. Reassignment takes effect after the current round trip.
- The grain route via the depot, the timber route to Kingston and the iron ore route to Kingston are available on the starting roads. The shorter grain route unlocks once construction finishes.
- Prices, build time and cart pacing are set in `src/shared/LogisticsShared/Tuning.luau`. The company server retains ownership of credit balances, construction and assignments.

## Studio playtest

1. Open the local prototype place in Studio. Verify Script Sync is active for the existing `LogisticsShared`, `LogisticsServer` and `LogisticsClient` folders. Press **Play**. Expect 500 credits, one ox cart, the depot spawn and the third-person camera.
2. Press **M**. Pan with **WASD** and zoom with the mouse wheel. Click **Build road**. Look for the highlighted gold alignment, both endpoints, 100 credits and 30 seconds.
3. Open **Fleet** and check the grain shortcut while the road is unbuilt. Assigning it should report that a completed road is required. Close the panel, click **Commission road** and wait. Dirt sections should appear along the survey and connect the two yards in about 30 seconds. The treasury should read 400.
4. Open **Fleet**, buy a cart for 150 credits, select a cart, then select the now-open grain shortcut. Use **M** to watch in both views. Observe cargo move onto the cart at Westfield Farm, ride to Rivercross, move off the cart and disappear before the cart returns. Try changing the assignment during the trip and check that the existing run finishes first.
5. Restart Play for the manual test. Walk to the bend in the gold corridor first. Press **M**, commission the road, then switch back to **Explore** and approach the work post. Hold **E** when **Help build** appears. Space attempts about two seconds apart. Three early contributions can save 15 seconds. The post disappears when construction finishes.
6. Restart Play for the insufficient-funds test. Buy three carts to leave 50 credits. A fourth purchase and commissioning the shortcut should both be rejected. Confirm that the grain route via the depot still works.

## Review notes

- Studio MCP verified the 30-second automatic build, the 15-second assistance cap, single charging, insufficient funds for both purchases, rejection of invalid and locked routes, assignment and queued reassignment.
- Client probes verified movement, the complete grain cycle, cargo movement at both yards, the timber and ore models, travel over the bridge, and continued operation across camera switches. Studio MCP captures showed the UI but omitted the 3D viewport, so the scene still needs direct visual review.
- The Checkpoint A regression pass verified the depot spawn, starter treasury and cart, labels for all six locations, five open links including the bridge, both survey lines, avatar movement, map selection, pan and zoom, and switching back to avatar control.
- Spending the starting treasury on three additional carts leaves 50 credits for the session. The existing routes still operate. Freight revenue, operating costs, contracts, rewards and persistence belong to later checkpoints.
- The prototype uses desktop controls and a solo company fixture. Carts can overlap when they share a lane or loading yard.
