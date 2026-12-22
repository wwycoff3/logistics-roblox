# LOGISTICS Checkpoint E.6

Overland Adventures, Regional Relationships & Transportation Formations

[Game Design Document](LOGISTICS_GDD_v0.1.md) · [Checkpoint E.5](Checkpoint-E5.md)

Gameplay Phases 1–4 are committed through `8653b26`. Phase 5 completed the private Studio regression, cloud rejoin and reset, and desktop scenery checks. Product-owner acceptance on desktop and physical mobile remains open.

## Status

| ID | Implementation |
|---|---|
| E6-01 | Agricultural Valley and Mountain District have full-scale local sites and a separate miniature overland pass. Studio exercised a round trip using the same avatar, companion and company. |
| E6-02 | Caravan Transportation technology, distinctive leaders, supporting vehicle assignments, one freight service per formation, shared capacity and overland boarding. |
| E6-03 | Mountain Pass Waystation develops off the travel lane after eight interregional freight units and persists as a journey milestone. |
| E6-04 | Highridge trade representative, introductory grain service, established access, trusted access and E.5 migration. |
| E6-05 | Shared headquarters and Ridge Depot building component, regional dispatch map, operational status, signage and fast travel. |
| E6-06 | Physical departure and arrival prompts, walking and running, camera change, ride status and safe dismount. |
| E6-07 | Optional Pine Shelf and Split Rock detours with visible landmarks, persistent discovery and journal descriptions. |
| E6-08 | Sera offers trail advice each session. Bryn appears on a configured random roll. Both use the existing NPC and discovery systems and record advice once. |

## Geographical representation

The server keeps E.5’s full-scale settlement and road coordinates as the reference for movement, freight reservations, construction and discovery. `Geography` links the same region, town and Mountain Pass IDs to separate overland coordinates. The overland scene compresses the distance between miniature Kingston and Highridge and has its own walkable road and scenery. Forest and Coast remain future destinations in the existing map.

Use the Valley pass marker east of Kingston and the corresponding departure marker west of Highridge. On arrival, use the prompt at the miniature settlement to enter its local site. The server checks the current scale, loaded company, living character, range and riding state and limits overlapping transitions. Walk and run use the existing avatar controller. Camera and companion tracking recover at transitions. Death and rejoin start locally. Eligible fast travel uses the existing company permissions.

## Caravan transportation and riding

Caravan Transportation requires recurring Rivercross grain service, Highridge knowledge, a graded Mountain Pass and 110 available credits. A leader costs 185 credits. It starts with two cargo units and costs six credits per return. The initial support limit is one ox cart or horse wagon. A leader requires a support vehicle for interregional assignment. Attached vehicles retain their original IDs, names and ownership. Regrouping idle vehicles at the leader’s yard requires a usable network connection.

The leader uses the lowest member speed, sums member capacity and trip cost, and reserves one corridor slot per physical member. Every distinct corridor on the union of the current freight route and queued redirect is counted once per member. Positioning legs use lane and apron reservations. Queuing accounts for the leader and its support, and support wagons follow sampled leader positions through bends. The formation uses existing direct delivery, market limits, disruption recovery and financial settlement.

A miniature caravan appears as its authoritative formation traverses the mapped pass while the player is overland. Board by approaching its leader. The interface shows direction, pass progress and an estimated remaining crossing time. The estimate pauses for a queued formation. A dismount or an interrupted crossing releases the avatar safely beside the route. At the end of the mapped pass the player can enter the local site through its usual gateway.

## Trade relationships and offices

Any player can explore Highridge. Meet Elin to become acquainted, then accept the introductory Valley grain delivery for provisional access. One active or queued introductory service is permitted before the first paid unload establishes the partnership. Existing road and market requirements still apply. Once trade develops Highridge, its stone export becomes available and the company reaches the trusted tier. Regional discovery, grading and company milestones can develop alongside the relationship.

Headquarters and Ridge Depot use the same enterable CompanyOffice layout and interaction checks. The regional office has its own materials and signs, a dispatch desk with a regional operations summary, filtered company signage, and access to the local map, regional map, vehicles, routes, finances, technology and fast travel. Headquarters continues to offer company-wide dispatch. Both offices represent one company and one ledger.

## Roadside development, discoveries and encounters

After eight interregional freight units, the Mountain Pass Waystation appears on a side path with a shelter, bench and lanterns. The notification attributes it to freight activity. One saved milestone controls its appearance and keeps the road clear. The waystation has no freight inventory or economic transaction.

Pine Shelf and Split Rock are optional physical detours with stable discovery IDs. Sera always visits the pass and can reveal Pine Shelf. Bryn has a 65% chance to appear in a session and offers a lead on Split Rock. An eligible traveler is placed before use, and the server validates the scale, traveler and avatar proximity when recording advice. Advice adds a lead to the journal. Visiting a landmark upgrades it to explored. The stored records deduplicate progress across sessions and interactions.

## Persistence and migration

The existing schema adds optional caravan research and supporting vehicle IDs and a saved Mountain relationship. Companions, names, vehicles, projects, existing facilities and current and pending routes keep their prior records. Save validation rejects duplicate supporting vehicles and independent work on supports. Loading rebuilds membership before resuming assignments. Undelivered cargo follows the existing rollback path. A delivered return retains its single previously reserved cost. Overland discoveries, encounter completion and waystation development use the existing Journey save record.

E.5 records with reliable evidence of mountain routes, freight, regional ownership or developed Highridge retain commercial access. Starting profiles receive the unknown tier, one independent ox and no caravan assets. Detached cases cover legacy records. The live cloud run used one synthetic E.6 profile.

## Validation

| Evidence | Result |
|---|---|
| Phase 1 regressions | 46 passed in private Studio with in-memory saves. Independently run by GPT-6 Luna/low. |
| Phase 2 regressions | 10 targeted and 56 full-suite cases passed with in-memory saves. |
| Phase 3 regressions | 7 targeted and 63 full-suite cases passed with in-memory saves. |
| Phase 4 regressions | 3 targeted and 66 full-suite cases passed with in-memory saves. |
| Final independent regression | GPT-6 Luna/low repeated the full private Studio suite with cloud saves disabled. 66 passed, 0 failed. |
| Phase 5 source and regression | The lead checked all 60 Studio source and test entries against `8653b26` before Play. Server `require(game.ServerStorage.UnitTest.RunUnitTest)(nil, 20)` reported 66 passed, 0 failed in 3.729 seconds with `CloudSaves=false`. |
| Phase 1 live round trip | Used the four prompts, discovered Highridge, observed the existing starter cart deliver 2 units, and returned to the Valley with the dog 4.8 studs away. |
| Phase 2 live caravan | A synthetic funded profile researched, purchased, attached and dispatched through the normal server requests. The leader showed 4 units, 34.2 studs/s, 10 credits operating cost and 2 pass slots. Ride progressed from 11% to 21% toward Mountain and dismounted safely. A later ledger sample showed 28 units, 616 credits revenue, 70 settled credits of operating expenses and 10 credits reserved. |
| Phase 3 live trade and office | A synthetic company reached Highridge as unknown, gained provisional access through the validated choices and attained established status after a 44-credit paid unload. Entered Ridge Depot through its doorway, opened the desk prompt, saw one active regional service, and traveled to headquarters and back. |
| Phase 4 landmarks and world development | Recorded both landmarks and opened Sera’s encounter through the prompt. A repeat choice returned the existing completion message. A pregraded fixture went from six to eight delivered units and loaded exactly one waystation beside the road. |

### Phase 5 cloud rejoin and reset

The lead used the existing cloud adapter in private Studio universe `10790463208` and the fresh non-global scope `E6_STUDIO_mxy7l7cf`. The seed was schema-validated and written only when the disposable profile key was empty. Normal Cloud Play restored 676 credits, 176 freight revenue, a 10-credit reserved return, the ox attached to the caravan leader, established Highridge trade, Ridge Depot, both landmarks, Sera’s completed encounter and the waystation model.

The caravan finished the saved return and left service. A separate Cloud Play restored 666 credits, 176 freight revenue, 10 operating expenses and zero reserve. The formation, trade tier, depot, discoveries and waystation persisted, and the avatar started locally. This verified a single charge and no duplicate delivery revenue across rejoin.

The [server reset procedure](Checkpoint-E1.md#authorized-developer-reset) rejected a missing operator and a wrong target. Requesting the challenge left the profile intact. A mismatched confirmation and a retry with its consumed token were rejected. A new challenge confirmed the reset for the allowlisted operator and the loaded profile in the disposable scope. The next Cloud Play loaded 500 credits, zero freight revenue, expense and reserve, one independent ox, unknown trade access, and no caravan research, depot, landmark, encounter or waystation progress. GPT-6 Luna/low independently reviewed the observed evidence against the expected save and reset behavior.

Play stopped after verification. The lead restored the 37 temporary Studio source changes and all five original cloud/reset attributes, and verified the 60-entry source state against its pre-run manifest. The disposable scope contains the reset starting profile.

## Progression timing

| Milestone | Measurement |
|---|---|
| First overland journey | 0.07 seconds from the gateway’s scripted prompt input to the scale change in one warm Studio run. Onboarding and finding the gateway were outside this sample. |
| Discover Mountain District | 14.2 seconds of scripted walking from the overland Valley arrival to the Highridge gate. Return run took 9.5 seconds. |
| Establish a commercial foothold | 146.3 simulated seconds from starter dispatch, including local freight and first caravan delivery. |
| Unlock Caravan Transportation | 75.4 simulated seconds from starter dispatch. |
| Establish a caravan service | 82.5 simulated seconds from starter dispatch. The five live requests from research through assignment took 2.05 seconds with funded and progressed prerequisites. |
| First corridor development milestone | 250.5 simulated seconds from starter dispatch. The live development probe observed it about 56 seconds after assigning a cart with six prior interregional units. |

The deterministic progression sample uses a pregraded, connected network and 0.1-second simulation steps. It scripts discovery and the introductory meeting at 15 seconds and starts counting at first dispatch. Timings omit construction, pathfinding by a new player and reading time. No human onboarding timing was collected.

## Performance and manual checks

The first overland scene had 55 descendants before landmark and encounter content. A later one-player Studio sample measured 1,066 local and 134 overland descendants with the waystation active. The 120-Heartbeat sample had a p95 of 18.0 ms. The scene left Workspace on death and the avatar respawned locally. These are Studio observations.

Visual QA reviewed the portrait HUD at 401 × 778 with no clipping. GPT-6.1 Terra/medium reviewed Phase 5 desktop captures at 1571 × 586. The captures rendered the headquarters and sign (`E6_Desktop_HQ`), the overland road and miniature settlement (`E6_Desktop_Overland`), Pine Shelf and Sera (`E6_Desktop_Pine`), and the waystation shelter, lanterns and side path clear of the road (`E6_Waystation_Desktop`). The tester used scripted positioning and the normal keyboard gateway input. Split Rock was visible on approach, with the dog label overlapping the stone and the landmark label obscured at the sampled angles (`E6_SplitRock_Approach`). Physical mobile and first-time human playtesting remain pending.

1. On desktop and physical mobile, find both gateways without test coordinates. Walk and run overland, rotate and zoom the camera, and return with the dog. Repeat after respawning.
2. Unlock a caravan, attach and detach eligible wagons, attempt a full corridor, watch spacing through bends and queues, then board and dismount using both desktop and touch interaction. Compare the trip with the financial ledger.
3. Enter Highridge before establishing trade. Find Elin, read the commercial requirements, start the trial and inspect status after the first delivery. Repeat interactions and reopen an E.5 profile in a dedicated scope.
4. Walk through Ridge Depot’s doorway. Verify the sign, dispatch, regional conditions, important issues, map scale selection and fast travel in each direction.
5. Find the optional landmarks and talk to a traveler. Rejoin and confirm discoveries and the waystation persist. Verify that freight and vehicle movement continue without interaction.
6. On mobile, repeat in portrait and landscape. Check reachability of prompts, sprint, dismount, map controls, sign and status text at daytime and nighttime.
7. Time new players separately from Studio automation. Record what they tried, where they hesitated and how long prerequisites took.

## Limits and E.7 considerations

The prototype has two playable regions and one overland crossing. No extra freight inventories, transfers, eras or hostile encounters are in E.6. Caravan riding presents the pass section of a commercial trip. The local E.5 freight road remains available for the simulation. On E.7 review how formation membership, weighted corridor capacity, relationship requirements and office map scope read on touch screens.

## Files and delegation

Phase 1 commit `d7da6f2` adds `Geography`, `Overland`, `OverlandView` and gateway tests, and integrates Company, PlayerOperations, WeatherView, CompanionView and Overview. Phase 2 commit `9389571` adds `OverlandVehicles` and caravan tests, and updates fleet, traffic, company save data, technology, landscape and management panels. Phase 3 commit `0069f46` adds `RegionalRelations`, `CompanyOffice` and their tests, with integration in the company, progression, fleet, NPC, depot, player, dispatch and map paths. Phase 4 commit `8653b26` adds `OverlandConfig`, `OverlandLandmarks`, `OverlandJourney` and `OverlandWorld_Test` with company, journey, player and client integration.

GPT-6.3 Astra/high reviewed fleet, persistence and access boundaries and implemented detached save and relationship modules and tests. GPT-6.2 Sol/medium agents implemented caravan UI, overland caravan projection and riding, office integration and overland landmark models. GPT-6 Luna/low independently ran the Phase 1 and final suites and reviewed Phase 5 cloud evidence. GPT-6.1 Terra/medium independently checked the rendered desktop scenery. The lead ran the remaining Studio checks recorded above.
