# LOGISTICS | Prototype MVP requirements

For current prototype behavior, see [Checkpoint E.3](Checkpoint-E3.md). [E.2](Checkpoint-E2.md) supersedes the initial road and management interface assumptions below. All corridors start as traversable trails and grading is optional. The original progression targets remain playtest hypotheses.

**Version:** 0.1 · December 18, 2026  
**Status:** Baseline for internal prototype; subject to playtest-driven revision  
**Working title:** LOGISTICS

## 1. Product direction

**Vision:** Enable players to build, experience and evolve their own transportation empires, from humble animal-drawn carts to interplanetary networks.

**Player promise:** Everything you build comes to life.

**Audience:** Roblox tycoon players, with accessible strategic depth.

**Experience:** Relaxing, rewarding, interactive and visually satisfying. The player builds systems, watches them operate, and grows by discovering new technologies. Physical participation is optional; players may commission automated work, and eventual cooperative play can let people specialize in company roles.

**Design principles**
- Make every investment visible in the world.
- Establish a service once; let it operate automatically while the player pursues the next opportunity.
- Give players meaningful but understandable choices, not compulsory micromanagement.
- Avoid punishing setbacks, repetitive chores and required travel.
- Make technology change the way the world and company work, not merely increase numbers.
- Compress physical geography while preserving a sense of travel; grow toward nested local, regional, global and space networks.

## 2. Confirmed decisions and prototype interpretations

| Topic | Direction | Status |
|---|---|---|
| Starting conditions | Small startup: limited capital, one depot and one ox cart | Confirmed |
| Freight demand | Hybrid: guided contracts introduce markets; successful deliveries establish recurring services | Confirmed |
| Infrastructure | Hybrid: major corridors predefined; local alignment adjustable within permitted segments | Confirmed direction; implementation simplified for MVP |
| World evolution | Towns grow as goods arrive and visually change across technological milestones | Confirmed direction; one visible transformation in MVP |
| Construction | Manual participation optional; commission automated work; future player role assignment | Confirmed direction |
| World scale | Compressed continuous starting region; nested scales later | Agreed in principle |
| Camera | Overhead management and third-person avatar exploration | Proposed prototype baseline |
| Multiplayer | Solo company with NPC automation now; shared company roles designed later | Proposed prototype boundary |
| Competition | AI competition is not required to prove the relaxing core loop | Proposed prototype boundary |
| Monetization | No Robux purchases in prototype | Proposed prototype boundary |

The prior browser prototype v27 is inspiration, not a binding specification. Public road competition and incumbency, detailed maintenance, market challenges and modernization can be reconsidered after the prototype.

## 3. Prototype goal and player journey

**Goal:** Test whether players enjoy creating, physically experiencing, observing and expanding an automated logistics network in Roblox.

Target session: 20–30 minutes (playtest target, not a validated estimate).

1. Spawn at a modest depot with a cart and starting capital.
2. Discover a contract to deliver grain to a nearby village.
3. Preview a required road corridor and choose to commission construction or contribute manually.
4. Assign the cart to the completed route. Observe it load, travel and unload; optionally follow it as an avatar.
5. Finish the contract and receive a clearly shown reward.
6. Convert the contract into an automated service that earns money while playing.
7. Use earnings to acquire another vehicle or open a timber/ore route.
8. Unlock Horse Wagon technology following a visible milestone and affordable investment; acquire or assign a wagon.
9. Observe a town grow or change visibly as delivery and progression thresholds are met.

Do not require manual driving, mandatory resource gathering or repetitive construction clicks to progress.

## 4. World and economy fixture (proposed, tunable)

One continuous fictional test region, not a commitment to the final fictional/Earth world decision. Two towns (Rivercross, Kingston), three producers (Westfield Farm, Timber Mill, Iron Mine), one player depot, a river or ridge and a bridge site. Provide an initial access path and at least one buildable corridor. Major links use a small node/edge network; editable local construction uses predefined valid segments rather than unrestricted mesh creation. Design around roughly 30–60 seconds per initial inter-town journey; distinguish physical movement from economic cycle duration, including loading and return travel. Test this pacing rather than treating it as fixed.

| Parameter | Initial tuning hypothesis |
|---|---:|
| Starting treasury | 500 credits |
| Starting ox carts | 1 |
| Starter road project | 100 credits |
| Base automated construction duration | 30 sec |
| Optional manual construction contribution | Short interactions, max 50% reduction in construction duration |
| Ox cart purchase | 150 credits |
| Horse wagon purchase | 300 credits |
| Ox cart capacity | 2 units |
| Horse wagon capacity | 4 units |
| Ox cart round trip | 30 sec on starter test route |
| Horse wagon round trip | 20 sec on same route |
| Freight payment | 12 credits/unit, configurable per market |
| Ox operating cost | 4 credits/completed round trip |
| Horse operating cost | 8 credits/completed round trip |
| First grain contract | 8 delivered units; 100-credit completion bonus above freight revenue |
| Horse technology | 400 credits; at least one established service and 16 cumulative delivered units |

Illustrative first-route net profit: ox 40 credits/min (2 units × 12 × 2 trips minus 2 × 4); horse 120 credits/min (4 units × 12 × 3 trips minus 3 × 8), assuming full loads, demand and supply. Cap recurring demand by market; do not allow unlimited revenue from oversupplying one town. Ensure starter route is affordable and cannot soft-lock an inexperienced player; include a recovery path if treasury is too low. Values will change as we test route lengths and pacing. All credits are fictional in-game currency.

## 5. Prioritized product backlog

P0 = essential MVP; P1 = stretch only if core is fun and stable. Release checkpoints represent increments within the prototype, not separate public releases.

| ID | Epic / feature | Priority | Checkpoint | Depends on |
|---|---|---|---|---|
| WORLD-01 | Test region, nodes, corridors and depot | P0 | A | — |
| CAM-01 | Avatar exploration and basic strategic overview | P0 | A | WORLD-01 |
| CO-01 | Treasury, new-company state and simple UI | P0 | A | — |
| INF-01 | Preview, select and commission a valid corridor | P0 | B | WORLD-01, CO-01 |
| INF-02 | Optional manual construction contribution | P0 | B | INF-01 |
| FLEET-01 | Purchase, inspect and assign vehicles | P0 | B | CO-01, WORLD-01 |
| FLEET-02 | Animated load/travel/unload/return cycle | P0 | B | FLEET-01, INF-01 |
| MARKET-01 | Supply, demand, freight payments and costs | P0 | C | FLEET-02, CO-01 |
| CONT-01 | First delivery contract, progress and completion | P0 | C | MARKET-01 |
| SERVICE-01 | Recurring service after a successful contract | P0 | C | CONT-01 |
| UI-01 | Route, contract and service status; onboarding prompts | P0 | C | CAM-01, CONT-01, SERVICE-01 |
| TECH-01 | Horse technology unlock and wagon purchase | P0 | D | SERVICE-01, FLEET-01 |
| EVO-01 | Visible town growth and technology-linked visual change | P0 | D | MARKET-01, TECH-01 |
| SAVE-01 | Persist and resume company state | P0 | D | CO-01, INF-01, SERVICE-01, TECH-01, EVO-01 |
| QA-01 | Playtest, economy balance, failure handling, PC/mobile usability | P0 | E | All P0 features |
| INF-03 | Choose limited alternative local alignment | P0 | E | INF-01, WORLD-01 |
| CAM-02 | Ride a vehicle as an avatar | P1 | E | FLEET-02, CAM-01 |
| SERVICE-02 | Service capacity upgrade / fleet details | P1 | E | SERVICE-01 |
| WORLD-02 | Additional scenic construction site | P1 | E | INF-02 |

### Acceptance criteria

- **WORLD-01:** The player can travel between the depot, both towns and all three producers. Nodes identify goods supplied or demanded. At least one unbuilt link and an alternate local alignment are visually clear; no road crosses invalid terrain without a designated bridge.
- **CAM-01:** Switch between overview and avatar controls without losing progress. Route selection works in overview. Player movement does not interrupt freight simulation.
- **CO-01:** Starting depot/cart/capital initialize exactly once; purchases cannot make treasury negative; UI reflects transactions.
- **INF-01/02/03:** Preview endpoints, permitted local alignment, cost and estimated duration. Reject invalid or unaffordable projects; charge once. Commissioning alone completes the road; a nearby player can optionally accelerate it. Completed roads connect compatible nodes; duplicate completion does not duplicate payment. At least one corridor offers a meaningful bounded local alignment choice.
- **FLEET-01/02:** Buy a cart if funds allow, assign to a compatible unlocked route, and see it load, move and unload. Purchasing and assignment are validated server-side. A vehicle cannot be assigned to concurrent independent services; travel can be represented by efficient deterministic path movement.
- **MARKET-01:** Producer stock and destination demand limit loads; delivery earns once, operating cost is applied once per completed trip, and net finances are inspectable. Zero stock/demand yields no paid cargo. User can see why a service is idle.
- **CONT-01:** Grain contract shows destination, required cargo, progress and reward. Only qualifying deliveries advance it; reward paid exactly once. No compulsory deadline in initial prototype.
- **SERVICE-01:** Completing contract establishes a recurring service automatically; player sees next departure and realized revenue/cost. Service continues while the player is online and explores; no offline earnings promised. Can pause or redirect to a valid market without destroying progress.
- **UI-01:** A new player can identify the next action, funds, relevant demand and status from a PC or touch-friendly interface. No hidden mandatory mouse gestures.
- **TECH-01:** Display unlock requirements and treasury investment separately from vehicle purchase. Only eligible players can unlock; wagon carries more and/or moves faster than cart. Prior assets are retained.
- **EVO-01:** Town visibly expands at a delivered-volume milestone and updates a small visual element at the first technology milestone. Feedback explains what changed. No city-management simulation required.
- **SAVE-01:** Restore treasury, unlocks, built links, fleet, service assignments and supported town/contract progress consistently. Rejoining cannot repeat rewards or create free vehicles. Failed load must not overwrite existing progress; failed save should be reported and retried appropriately. Mid-trip can restart safely without duplicate earnings.
- **QA-01:** Complete the end-to-end loop in Studio; test insufficient funds, invalid routes, empty stock, zero demand, concurrent requests, save/rejoin and camera switching. Validate PC controls and basic touch layout; record bugs and performance observations.
- **P1 (if attempted):** Vehicle riding must not alter payment logic; capacity upgrades must respect demand and funds; extra scenery may not break pathing.

## 6. Technical guardrails

Keep code in version control; separate configuration, simulation, persistence and presentation. Server owns money, purchases, deliveries, rewards, construction progress and permissions. Clients request actions and render representative movement; never use a client-reported arrival as proof of delivery. Represent locations and links as data with stable IDs, distinct from world coordinates and future geographic scale. Use company IDs and owner authorization from day one; do not build multiplayer role tooling yet. Use simple placeholder art and a compact map. Persist a versioned company state; validate inputs and track economic transactions to avoid duplication. Build against a private test experience. Roblox Studio validation is required; a successful code review alone is not a playtest.

## 7. Explicitly out of scope

Public launch, Robux monetization, shared competitive markets, cooperative company roles, AI rivalry, complex maintenance, disasters, real-world geography, full Steam and later eras, fully freeform road drawing, real vehicle physics, offline revenue, sophisticated city growth, and production art. Future candidates remain in discovery rather than being committed to a release date.

## 8. Decision gate and playtesting

Prototype completion requires all P0 acceptance criteria passed in Studio, with no critical data-loss, duplication or progress-blocking defect. This demonstrates functionality, not market demand.

Test internally first, then with a small opt-in group of fresh players including tycoon players if practical. For each, record time to first completed delivery, whether they can establish a service without coaching, whether they choose manual or NPC construction, whether they understand the next upgrade, points of confusion, and whether they want to continue. Observe rather than over-explain. Proposed starting targets (not evidence-based benchmarks): first delivery within 5 minutes, meaningful automated service within 10 minutes, technology milestone within 20–30 minutes for typical testers; no compulsory manual labor. Ask what was satisfying, repetitive, confusing, or missing. Refine the prototype and reassess before production investment.

**Production gate:** Does the transportation loop feel rewarding? Do players understand and enjoy growth, optional interaction, and visible automation? Is the interface and scale workable? Decide proceed, revise, or stop based on evidence. If proceeding, formalize production GDD, architecture, roadmap, security/scale plan, multiplayer model, monetization and launch metrics.

## 9. Next action

Set up Roblox Studio and a Git repository; choose source synchronization approach after checking current supported tooling. Build checkpoint A: placeholder region, company state and camera controls. Checkpoint A is not yet a complete prototype. Record every later material design decision and implementation issue in the backlog/decision log. Product owner approves major scope changes; code and test iterations remain lightweight.
