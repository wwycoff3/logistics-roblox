# LOGISTICS Checkpoint E.5

Regional expansion, interregional commerce and company growth · 19 December 2026

[Game Design Document](LOGISTICS_GDD_v0.1.md) · [Checkpoint E.4](Checkpoint-E4.md)

## Implementation status

| ID | Result |
|---|---|
| E5-01 | Agricultural Valley and Mountain District share a continuous world. Forest and Coast are future destinations on the regional map. |
| E5-02 | The mountain district adds an uphill pass, a mining plateau, crags, pines, a village, a quarry, an overlook and an independent weather zone. |
| E5-03 | The M map switches between regional cards and pannable, zoomable local maps with discovered sites and vehicle positions. |
| E5-04 | Interregional routes follow existing road and queue rules. Freight and empty positioning across the pass require a completed grade. |
| E5-05 | Grain, ore and cut stone have bounded markets. Highridge develops after ten units of imported Valley grain and opens stone exports to Kingston. |
| E5-06 | Two guides reveal the mountain network and gravel engineering. The overlook, producers, roads and village can be found on foot. The existing dog follows across the pass. |
| E5-07 | Gravel Road research and phased resurfacing are available. Graded speed and capacity remain active until resurfacing completes. |
| E5-08 | Discover, Connect, Serve, Establish and Develop use the existing objectives and notification interfaces and persist by region. |
| E5-09 | Ridge Depot provides physical ownership, a local dispatch prompt, filtered company naming, vehicle deployment and travel to and from headquarters. |

## World and map

Agricultural Valley keeps the `starting` ID. The continent contains `starting`, `mountain`, `forest` and `coastal`. Map bounds live in Region. Parent relationships and discoveries live in JourneyConfig. The mountain map and weather use the plateau and pass boundaries. The approach rises 52 studs over 140 studs of horizontal run, from valley elevation 10 to ridge elevation 62. Players can cross the pass before spending credits. Forest and Coast have no physical content, freight routes or travel entry points.

Highridge, North Mine, Highridge Quarry, Ridge Overlook and Ridge Depot use stable IDs. The regional map summarizes discovery, pass access, active interregional service and company presence. The local views retain discovery gating, vehicle markers and the player position in the current region. The existing HQ dispatch map remains available and links to the strategic map for regional detail. Dog adoption stays in the two original towns.

## Transportation, gravel and trade

| Factor | Tuning |
|---|---|
| Base speed | Existing 34.2 studs/s ox and 54.9 horse |
| Terrain | Flat 1.00×, rolling 0.90×, mountainous 0.70× |
| Road quality and assignment slots | Unimproved 0.20× / 2, graded 1.00× / 4, gravel 1.25× / 8, future paved 1.50× / 16 and highway 2.00× / 32 |
| Gravel research | 140 available credits, a completed road grade and Iona's engineering lead |
| Gravel construction | 90 credits, 35 seconds, completed grade required. Uses the existing optional assistance rules. |
| Mountain Pass | 100 credits and 30 seconds to grade. No charge or technology prerequisite for walking. |
| Ridge Depot | 120 credits and 30 seconds. Requires a known site and a usable Mountain Pass. |

RoadNetwork applies base speed × road quality × terrain for simulation and forecasts. The original valley corridors are flat to preserve accepted pacing. Traffic still uses directed lanes, shared yards, vehicle lengths, stop and release rules. Resurfacing recolors the existing road sections with a pebble material and keeps their geometry, bridges and reservations. It takes effect on completion and refreshes trip estimates.

| Opportunity | Conditions and effect |
|---|---|
| Valley grain to Highridge | Known route and graded pass. Pays 22 credits per delivered unit. Imported grain drives Highridge development. |
| North Mine ore to Kingston | Known route and graded pass. Shares Kingston's existing ore demand with the Valley mine. |
| Quarry stone to Highridge | Local service with its own bounded stock and demand. A positioning trip from the Valley still requires the graded pass. |
| Quarry stone to Kingston | Opens when Highridge develops. Pays 18 credits per delivered unit against bounded demand. |

Grain to Highridge starts with ten units of available demand and replenishes two per minute. Highridge development expands demand and opens the stone export. Shipment booking, payment, round-trip cost, repair and contract rewards remain on the existing ledger and reservation path. Local stone deliveries can fund the company and do not count as imported grain.

## Regional progression and depot

Reach Highridge, grade the pass, deliver an interregional shipment, complete the depot or import enough grain to develop Highridge. Stages are independent saved accomplishments. Establish can precede Serve. The guides provide the initial expansion lead and engineering information without adding new currencies.

Ridge Depot is one predefined site with visible work and a permanent company sign. Its dispatch prompt opens the unified management views. The name interaction uses the existing filtered company name and updates both locations. Its return post leads to the primary HQ. After completion, HQ offers depot travel. Deploy sends an idle unassigned vehicle along the actual network to the regional yard. The empty transfer uses regular traffic slots and generates no shipment. It does not force freight routes to visit a depot each cycle.

## Persistence

Schema v1 adds optional gravel ownership, road quality and project target, regional stages and freight counts, the depot timer, and a pending vehicle deployment destination. E.4 roads still load as graded. Existing unfinished grading projects keep their timers. New upgrade saves restore the grade under the work. Depot and deployment records require a valid pass, and deployment requires a completed depot. A saved empty transfer restarts at its last node. The reset factory supplies original valley starting assets without mountain construction, gravel or completed expansion stages. Legacy travel applies only to the original towns.

## Validation

Use [TESTING.md](../TESTING.md) for the full suite and private Studio setup. E.4 baseline passed **35/35**. E.5 passed **42/42** with cloud saves disabled, including terrain composition, pass access, interregional finances and growth, a stopped leader and queued follower on the pass, gravel project restore, depot deployment across a serialized save, and old profile compatibility.

The pregraded network simulation reached first interregional unload at 63.75 seconds and Highridge development at 480.55 seconds from dispatch. Existing E.4 starter simulations continue to pass. In scripted Studio movement, the avatar ran from the Kingston outskirts to Highridge in 19.6 seconds on the unimproved pass. The dog stayed roughly five to seven studs away at sampled waypoints. This traversal sample excludes discovery of the approach and travel to Kingston.

The live construction and freight probe timed from the engineering choice before commissioning the pass. Connect took 30.8 seconds, gravel research 31.3 seconds and depot establishment 60.9 seconds. A trail-heavy grain trip paid 44 credits for two units and marked Serve at 237.3 seconds. The pending return held four credits. The regression run separately verified return settlement. The live run did not finish Develop. The pregraded simulation provides its timing.

Studio showed a Sunny Highlands state alongside a Rainy Mountain District. Forced rain rendered on the mountain client. The depot travel destination and filtered sign were exercised. A 120-Heartbeat server sample recorded about 18.0 ms p95 and 908 region descendants in that one-player fixture. These are frame intervals from Studio, not a device or large-fleet performance benchmark.

A synthetic profile in an empty isolated private scope reopened with 256 credits, a gravel pass, an active second gravel project, a completed depot, saved regional accomplishments and a deploy order in motion. The authorized reset rejected the missing operator and wrong target. After confirmation and rejoin, treasury returned to 500, the starter fleet to one ox, and expansion, gravel and depot progress to their starting states. Studio's original scope and settings were restored.

Desktop visual QA reviewed both map scales, the regional status card and future destinations. It found a player pin overlap, addressed by offsetting the nearby label. Simulated portrait touch opened the regional map on an iPhone 17 Pro preset at 401 × 720. All four cards fit and future cards were disabled. Full mobile touch and physical device testing remain open.

The lead and two bounded client/world implementers used GPT-6.2 Sol. GPT-6.3 Astra implemented the infrastructure and persistence changes. GPT-6 Luna independently ran the initial 41-case E.5 suite and GPT-6.1 Terra reviewed desktop maps. No specialist model substitutions were used.

## Manual desktop and mobile checklist

1. Explore from the Valley to Highridge before grading, on foot and with the dog. Walk the road in both directions and inspect the overlook, mine, quarry and depot site. Check hillside transitions and night visibility in different weather.
2. Use M to switch scales. Try both playable local views, panning, zooming, tracking vehicles, discovery changes and the two future destination cards. On a phone, repeat in both orientations and check touch responsiveness.
3. Talk to the guides. Attempt an interregional assignment before construction, grade the pass, and dispatch freight in both directions. Try concurrent shipments, disruption, repair and a redirect. Reconcile the round-trip ledger.
4. Research gravel, start work on an active corridor, and verify that existing vehicles continue with the previous capacity and speed until completion. Check appearance and estimates before and after.
5. Build Ridge Depot before or after the first interregional delivery. Try duplicate construction, the name prompt, travel, return and empty fleet deployment. Interrupt work or transfer in an isolated scope and compare the restored state.
6. Time new players independently from scripted runs. Record discovery, connection, first service, depot, gravel and development. Check whether the map makes the next useful action easy to find.

### Playtest fixes

- Mountain Pass now has two slope-aligned tracks. Finished grading and gravel retain distinct track markings over the full road surface.
- Open **M → Roads** to select a discovered corridor by name and inspect construction options. This works from either map scale.
- Select an explored town on the local map to fast-travel from HQ, another explored town's return post, or the completed Ridge Depot yard. Visiting a new town still unlocks its destination.
- The dog uses a slower run cadence and smoother transitions with the same following speed.

## Limitations and E.6 decisions

Two regions share one server and one loaded company. The depot has a unified ledger and empty relocation. Freight transfer, local warehouse inventory and other regions remain future work. Production mobile performance, long-session traffic saturation and first-time pacing need human evidence. For E.6, review the pass's importance when several routes compete, the legibility of local versus regional maps, and whether the depot's dispatch role warrants more regional status detail.

## Files

| Area | Changes |
|---|---|
| Shared | Region, Climate, JourneyConfig, RoadNetwork, TechnologyRules, Tuning |
| Server | Added Infrastructure and RegionalDepot. Updated Company, CompanyData, Fleet, FreightConfig, FreightEconomy, Journey, Landscape, PlayerOperations and Progression. |
| Client | Overview, Management, JourneyUI, FleetPanel and DispatchPanel |
| Tests | CheckpointE5_Test added. CheckpointE2_Test now checks every corridor with the configured terrain factor. FleetFixture restores depot completion for deployment tests. |
| Documentation | Checkpoint-E5.md, PROGRESS.md, ARCHITECTURE.md, TESTING.md, README.md and the GDD E.5 addendum |
