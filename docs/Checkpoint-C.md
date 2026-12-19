# LOGISTICS Checkpoint C

Checkpoint C implements MARKET-01, CONT-01, SERVICE-01 and UI-01 from the [Prototype MVP](LOGISTICS_Prototype_MVP_v0.1.md). Open the local `LOGISTICS-Prototype.rbxl` in Studio with Script Sync active for the three existing Logistics source folders. Each Play session starts a fresh company.

## Playtest

1. Press **Play**. Confirm the depot spawn, 500 credits and one ox cart. Open **Fleet** and read the Westfield Farm to Rivercross grain contract. It requires eight units and pays a 100-credit bonus.
2. Select the starter cart and **Grain | Westfield Farm to Rivercross via depot**. This route is open from the start. The cart first travels empty to the farm. A full load pays 24 credits when unloaded. The 4-credit operating expense appears when the cart gets back to the farm. A full round trip adds 20 credits to the treasury and takes about 30 seconds from loading to return.
3. Open **Map** or press **M**. Select Westfield Farm and Rivercross to see available grain supply and open demand. Use WASD or arrow keys to pan and the mouse wheel to zoom. On touch, drag an open area of the map and tap **+** or **−** to zoom. Use **Explore** to return to the avatar while freight continues.
4. Follow the contract through 8/8 grain. Expect 96 credits in freight revenue and one 100-credit bonus across the four full shipments. With the starting cart and no purchases, treasury is 680 credits after the fourth return. Keep playing and check **Established grain service** for its own revenue and costs. When demand reaches zero, a cart waits at pickup until the town consumes more grain.
5. While a cart is hauling, use **Pause selected cart**. Let the trip unload and return, then confirm the cart stays at the pickup yard and expenses stop increasing. Resume it and choose another open route during a trip. The original freight settles before the new assignment starts. To restore the grain service, assign a cart to either grain route.
6. For the construction regression, select **Build road** on the map, commission the 100-credit shortcut and let it finish. In a separate run, visit the work post in Explore mode and use **Help build**. The shortcut should become assignable by either construction path.
7. For a quick recovery playtest, set `start.credits` to 2 in `Region.luau` before pressing Play, then restore the default of 500 after the test. Assign the starter cart to grain. It waits for funds until you use **Request dispatch advance** in Fleet. The advance fills the funding gap, the next freight payment repays it, and the completed trip still charges its ordinary operating expense.

## Tuning and limits

- `FreightConfig.luau` sets initial stock and demand, their caps and per-minute rates, per-market payments, cart capacity, the round-trip expense and the contract reward. `Tuning.luau` controls cart speed and yard time. At the current speed, the depot route takes about 30 seconds and the completed shortcut about 17 seconds.
- Open demand is the amount a town can still accept. Booking removes stock at the producer and reserves destination demand and operating cash. A delivery records its revenue at unloading, and the return settles the reserved expense. The treasury also reflects road and vehicle purchases. Estimated operating profit includes booked freight and its expected trip costs. Fleet shows realized operating profit and net profit including contract bonuses.
- Rivercross opens demand for 1.5 grain units per minute after the initial backlog is used. Both grain paths share the same demand. Extra carts and the shortcut can clear the backlog faster. Once demand becomes the bottleneck, one-unit loads net about 12 credits per minute at that rate.
- Carts can overlap when sharing roads or yards. Studio MCP captures showed the interface but omitted the 3D viewport, so assess the cart visuals directly in Studio. Touch validation uses Studio device emulation.
