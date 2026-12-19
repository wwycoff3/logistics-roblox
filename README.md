# logistics-roblox
A Roblox transportation tycoon spanning animal-powered freight to interplanetary logistics.

The current private prototype is [Checkpoint E.3](docs/Checkpoint-E3.md). It adds regional weather, fixed signage, slower vehicles, shared traffic queues and an optional dog companion to the existing freight and company simulation.

## Studio layout

| Repository folder | Studio destination |
|---|---|
| `src/shared/LogisticsShared` | `ReplicatedStorage.LogisticsShared` |
| `src/server/LogisticsServer` | `ServerScriptService.LogisticsServer` |
| `src/client/LogisticsClient` | `StarterPlayer.StarterPlayerScripts.LogisticsClient` |
| `tests` | [Server-only test setup](docs/Checkpoint-E3.md#validation-record) |

Use the existing place with its SpawnLocation. Strip file suffixes when mapping scripts. The `.legacy.luau` files are Scripts, `.local.luau` is a LocalScript and other Luau files are ModuleScripts. Keep the existing Company script attributes when updating. Use an [isolated test scope](docs/Checkpoint-E1.md#authorized-developer-reset) for cloud playtests.

Open **Routes** with R to assign the starter ox. M opens the map, F opens finances, V opens vehicles and T opens technology. The [MVP](docs/LOGISTICS_Prototype_MVP_v0.1.md) records the original goals.
