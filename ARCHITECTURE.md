# LOGISTICS architecture

The private Roblox prototype runs one authoritative company per server. See the [Studio source layout](README.md#studio-layout) and [E.5 design and validation record](docs/Checkpoint-E5.md).

| Layer | Modules and ownership |
|---|---|
| Shared definitions | ReplicatedStorage.LogisticsShared holds Region, Tuning, RoadNetwork and WorldClock. E.3 adds Climate. Server and client use shared route and speed calculations. |
| Server entry point | Company loads and validates the profile, generates the region, owns the simulation loop, and validates client requests. It calls PlayerOperations for travel, riding and names. Landscape owns model creation. |
| Freight and progression | Fleet advances journeys and calls FreightEconomy to reserve, deliver and settle shipments. Accounts records actual money movements. FreightContract and Progression track one-time rewards, recurring service, tech and market growth. |
| E.3 server systems | Traffic handles lane and yard reservations separately from corridor assignment limits and markets. Weather publishes regional conditions. Companions owns adoption and naming. |
| E.4 discovery and progression | JourneyConfig defines geographical ancestry, guides and milestones. Journey owns discovery and milestones. JourneyNPC validates proximity and dialogue actions. TechnologyRules evaluates prerequisite rows for both Progression and Management. JourneyUI reads replicated state and links to existing interfaces. |
| E.5 expansion | Region defines the playable district bounds and connected network. Infrastructure applies grade and gravel projects. RegionalDepot manages one predefined owned facility. Fleet uses the same deterministic road movement for freight and empty depot transfers. |
| E.6 geographical scales | Geography maps stable region, town and corridor IDs to gateways in the local world and a separate overland scene. Overland builds the miniature representation. PlayerOperations validates and performs transitions for the loaded company. OverlandView adapts the existing avatar camera and displays journey status. |
| Client presentation | Overview coordinates HUD, Routes, Finances, Map, Vehicles and Dispatch. WorldAssets binds model interactions. E.3 clients render local weather and the owner's companion. Requests represent player intent. Server results are authoritative. |

## Simulation and persistence

- Vehicle progress, operating phases, accrued costs and revenue are server-owned. A completed unload pays once. A delivered return settles one reserved trip cost. Assignment capacity is separate from physical traffic and available stock or demand.
- CompanyStorage acquires a per-profile lease and writes through a local or cloud adapter. CompanyData validates and captures the versioned profile. Save schema v1 records ownership, funds, vehicles, roads, market and progression state. E.3 adds companion adoption, town and filtered name.
- Undelivered cargo rolls back to pickup. Delivered returns retain their unpaid operating cost. Transient lane and yard reservations, weather and pet positions rebuild at load.
- E.4 adds a journey record with discovery levels and sources, completed milestones and legacy town travel permission. The server derives current objectives from completed milestones and existing freight state. Fresh and legacy defaults differ. Legacy migration preserves access and reconstructs only accomplishments supported by saved state.
- E.5 combines road and terrain factors in RoadNetwork. The pass needs a finished grade for commercial and empty fleet movements. Saves add regional progress and trade, gravel ownership and project target, depot remaining time and pending vehicle relocation. A depot transfer resumes from its saved departure node, without a freight booking.
- The E.6 local road network remains at its original coordinates and continues to drive freight and regional state. The overland scene is an atomic streamed model away from that network. It has no separate economy, fleet or profile. The loaded player keeps the same character and companion ownership. Gateway origin is temporary session state. Death, successful fast travel or a new server returns the avatar to the local camera and controls.
- Preserve server validation, broadcast text filtering, safe migration and reset authorization. Cloud and destructive tests require private disposable scopes. See [safe test setup](TESTING.md#safe-studio-setup).
