# LOGISTICS | Game Design Document
**Version:** 0.1 · December 19, 2026  
**Platform:** Roblox  
**Status:** Product direction baseline; living document  
**Working title:** LOGISTICS

## 1. Purpose and authority

This document is the long-term product design source of truth for LOGISTICS. It records the product owner's confirmed decisions, durable design principles and longer-term intentions. It is not a specification to implement all proposed features immediately.

Use this document alongside the development roadmap and the current checkpoint specification. The GDD answers **what we are building and why**; the roadmap establishes sequencing; checkpoint specifications define implementable requirements, tuning and acceptance tests. Technical decisions belong in repository architecture and engineering documentation. Update this document when the product owner approves material changes to the vision or design.

The original prototype baseline is `LOGISTICS_Prototype_MVP_v0.1.md`. The conversation through E.3 and the subsequent product design discussion establish the decisions in this revision. The product owner accepted E.1 and E.2; E.3 is under testing at the time of writing. This document does not assert that unverified features are implemented.

## 2. Vision

**Enable players to build, experience and evolve their own transportation empires, from humble animal-drawn carts to interplanetary networks.**

**Player promise:** Everything you build comes to life.

LOGISTICS is an exploration- and progression-driven transportation tycoon. Players start a modest company, establish automated transportation services, improve infrastructure, discover new places and technologies, and see their company and the world around it transform over time. They can participate physically or manage their network strategically. A growing company should become more personally meaningful, not simply more profitable.

### Audience and experience

Designed for Roblox tycoon players, with accessible entry-level gameplay and optional strategic depth. The intended experience is relaxing, rewarding, interactive, visually satisfying and conducive to long-term attachment. The game should not become an accounting simulator with a transportation theme.

### Prioritized product pillars (confirmed)

| Priority | Pillar | Player motivation | Design implication |
|---|---|---|---|
| 1 | Progression | I want to reach the next technology, capability or era. | Make advancement visible and unlock qualitatively different possibilities. |
| 2 | Discovery | I want to explore new places and uncover opportunities. | Reward curiosity; create a meaningful world beyond the next menu. |
| 3 | Ownership | I want to build something uniquely mine. | Personalize companies, assets, companions and visible history. |
| 4 | Social | I want to share this experience with others. | Support cooperation and player identity as the game evolves. |
| 5 | Optimization | I want to build a more efficient network. | Offer depth for interested players without requiring complex micromanagement. |

This is a trade-off hierarchy, not a strict implementation sequence. Lower-priority pillars should complement, not undermine, higher-priority ones.

### Design principles

- Make investments, milestones and the impact of transportation visible in the world.
- Establish a service once; let it operate automatically while the player pursues the next opportunity.
- Preserve the player's freedom to explore and manage at their own pace.
- Make technology change capabilities and scale rather than only increasing numerical rewards.
- Avoid compulsory repetitive chores, punishing setbacks and unnecessary travel.
- Prefer intuitive physical interactions backed by convenient strategic management interfaces.
- Preserve earlier investments and the company's history wherever practical.
- Favor simple, expandable systems. Do not confuse a future design direction with permission to build it now.

## 3. Core gameplay

### Moment-to-moment loop

Discover an opportunity → assess its requirements → acquire or assign a vehicle → establish or improve the corridor → observe automated transportation → receive rewards → reinvest or explore.

### Long-term loop

Unlock technology → invest in infrastructure and services → connect and serve new markets → towns grow and modernize → new opportunities emerge → repeat at increasing scale.

Automation should continue as the player explores, visits vehicles, interacts with companions, or manages the company. The player may help directly, but manual participation should be optional rather than a prerequisite for routine operations.

### Player perspectives

- **Embodied exploration:** Third-person avatar movement, travel, world interaction, vehicle observation and riding, companion interaction.
- **Management:** Strategic map and accessible menus for finances, routes, vehicles and technology.
- **Headquarters:** A physical operational center that communicates the company's status, identity and network activity, including convenient fast travel.

## 4. World architecture (confirmed)

### Original fictional universe

The world is entirely fictional, not a compressed representation of Earth. Geography, settlements, climate, cultures, landmarks and eventual extraterrestrial destinations can be designed to serve discovery and transportation gameplay. Historical technological evolution may inspire the visual direction without requiring real-world geography or literal historical reenactment.

### Nested geographical scales

| Scale | Illustrative focus |
|---|---|
| Local | Buildings, producers, routes, towns, individual vehicles and avatar exploration |
| Regional | Connected towns, resource networks, regional hubs and major corridors |
| Continental | Large-scale transportation networks and interregional commerce |
| Planetary | International or intercontinental trade, ports and aviation |
| Interplanetary | Orbital terminals, planetary settlements and space transportation |

The local and regional scales are the prototype focus. The larger scales express the long-term vision, not current implementation commitments. Transportation modes naturally operate at different scales; a mode's typical scale need not be a hard geographical restriction.

World data distinguishes stable place, region and corridor identities from local world coordinates. E.6 pairs full-sized local settlements with a separate, compressed overland landscape. Natural gateways connect the representations. The avatar keeps its size, movement and companion, with a wider view on the overland road. Company services continue across both representations.

### Hybrid world generation

| Handcrafted foundation | Variable secondary elements |
|---|---|
| Major geography and boundaries | Weather conditions and timing |
| Major settlements, landmarks and corridors | Companion discovery locations |
| Regional identity, climate and major resources | Optional discoveries, collectibles and secondary opportunities |
| Meaningful logistical challenges | Selected environmental details and operational disruptions |

The world should have a recognizable identity, while individual journeys retain surprise. Randomization must not create unreachable opportunities or progression soft-locks.

### Starting location

E.5 confirms Agricultural Valley and the Mountain District as the first two playable regions. Mountain terrain is walkable before the company invests in freight access. Forest and Coast have regional identities for future development.

Initially, companies start at a fixed location in the existing prototype region, including the depot/headquarters, Rivercross, Kingston and surrounding producers. A consistent start helps onboarding and balancing. In the future, players may choose a starting region with distinct geographic and commercial advantages.

Regional themes such as agricultural valleys, forests, mountains and coastal areas are examples for future design, not a fixed world map.

## 5. Progression and technology (confirmed)

### Era milestones with branching technology

Players reach major technological milestones that mark new eras, then independently unlock technologies across branches. They need not complete every technology in an earlier era to advance. Earlier assets and technologies remain useful where appropriate.

Illustrative eras: animal-powered → industrial → motorized → global/advanced → space. Exact subdivisions, names and playable features require future approval.

| Initial branch | Prototype technologies | Illustrative future expansion |
|---|---|---|
| Vehicles | Ox cart, horse wagon | Trucks, specialized freight, automated vehicles |
| Infrastructure | Rough trails, graded roads | Gravel, paving, highways, bridges, tunnels, terminals |

Future branches may include rail, maritime, aviation, space, warehousing, communications and dispatch, engineering, and energy/propulsion. These are extension points; no timeline or scope is implied.

Technology should unlock qualitatively different possibilities, such as greater range, new terrain, new modes, greater volume or new forms of commerce. A technology unlock is distinct from purchasing a vehicle or constructing infrastructure using that technology.

### Hybrid unlock prerequisites

Use a meaningful combination of:

- Company credits and investment.
- Prerequisite technologies.
- Operational achievements and company milestones.
- Geographical or technological discoveries.
- Physical infrastructure or other capabilities where appropriate.

Do not introduce a separate research currency at this stage. Avoid arbitrary grind requirements. Essential progress should have understandable, achievable requirements, while optional discoveries can add alternate opportunities.

## 6. World growth and technological modernization (confirmed)

World evolution is a core expression of the player's impact. It is not merely a notification or cosmetic reward.

**Town development** reflects economic activity, goods delivered, connectivity and market growth. It may produce more buildings, population and demand.

**Technological modernization** reflects available era technologies, local adoption and investment. It may change architectural styles, industries, transportation infrastructure and visible capabilities.

These are separate dimensions. A prosperous early-era town may differ from a small later-era settlement.

Era milestones make technologies available across the world, but individual towns modernize as the technologies reach them through economic activity and investment. Not every town changes instantly. Preserve recognizable historical features where practical, such as older buildings, streets, former depots and early company assets.

Example visual evolution: timber settlement and rough trails → brick industrial buildings and railway facilities → motorized streets and warehouses → modern distribution hubs → advanced space infrastructure. The exact artwork, thresholds and local modernization formulas are future design work. Detailed historical art remains deferred in the prototype.

## 7. Discovery system (confirmed)

Discovery is central to the player's motivation. The confirmed approach is hybrid: information provides leads and can reveal general locations, while physical exploration reveals details, optional rewards and unexpected opportunities.

| Discovery category | Examples |
|---|---|
| Geographical | Towns, regions, landmarks, islands, mountain passes |
| Commercial | Producers, resources, demand, corridors, contracts |
| Technological | Inventors, workshops, potential breakthroughs |
| Companions | Adoptable animals and regional discoveries |
| Cultural | Artifacts, secrets, collectibles, local landmarks |

The player may receive leads via a map, contract, NPC or report. A visit may reveal additional features beyond the initial lead. Business-critical opportunities should have reasonable discovery alternatives, avoiding a compulsory walking simulator. Some technologies can intentionally require meaningful discovery.

Exploration should remain possible even before the company has the capability to commercially serve every location, where practical. This is a design recommendation to preserve aspiration; specific region boundaries and travel rules are to be specified.

Fog of war, discovery recording, map reveal rules and fast-travel unlock conditions are proposed E.4 design areas, not completed or fully specified behavior.

## 8. Guided sandbox and objectives (confirmed)

A primary progression path guides players from startup to larger-scale operation. Optional activities and independent business decisions remain available.

| Objective category | Example |
|---|---|
| Primary progression | Establish the first recurring transportation service |
| Commercial contract | Deliver a specified quantity of goods |
| Discovery | Explore an undiscovered settlement |
| Achievement | Acquire a fleet of several vehicles |
| Personal | Discover and adopt a companion |

Objectives should explain the next meaningful action, celebrate accomplishments and avoid unnecessary deadlines or penalties. Players should not be forced to complete every objective in a linear campaign.

Company milestones, rather than an arbitrary XP grind, are the preferred foundation for advancement. A generalized XP or level system is not a confirmed requirement.

## 9. NPCs and world population (confirmed)

Start with interactive NPCs and gradually progress toward living NPC societies.

| Phase | Capability |
|---|---|
| Interactive characters | Named NPCs provide contracts, information and discovery leads |
| Ambient population | Residents visibly walk, work, shop and gather |
| Economic participants | Residents have roles, jobs and economic needs |
| Living societies | Evolving population, employment, migration and community development |

Only the first phase is proposed for the next checkpoint. Producer, merchant, inventor, town leader, traveler and animal caretaker are illustrative archetypes, not a commitment to implement all at once.

NPCs should contextualize opportunities and make the world feel personal rather than duplicate every management screen. Their eventual societal systems should complement gameplay without turning the player into a compulsory city manager.

## 10. Transportation, infrastructure and economy

### Accepted prototype direction

- Vehicles and infrastructure operate automatically once a service is configured.
- Guided contracts introduce new markets; recurring services generate ongoing economic activity.
- Supply and demand limit payable freight. More vehicles must not automatically create unlimited revenue.
- Infrastructure has visible quality and can be improved to increase speed and supported fleet capacity.
- Physical corridor capacity is shared by services using that corridor, not independently duplicated for each commercial route.
- Operational disruptions create optional opportunities to intervene; the player can wait for automatic recovery.
- Purchased infrastructure and assets should remain meaningful when upgrading to newer technology.
- Genuine vehicle queuing and collision avoidance are part of E.3 testing; implementation evidence is separate from product intent.

### Economy philosophy

E.5 confirms that interregional trade can open new development while local markets remain viable. Reusable regional accomplishments track discovery, connection, service, company presence and development. A regional depot is a physical branch of the same company, with one primary headquarters and unified finances. The initial depot uses a predefined site and existing route and fleet operations.

E.6 establishes caravans as the first dedicated interregional mode. A named leader and attached vehicles move as a formation, use shared road capacity per physical vehicle, and carry freight directly from producer to customer. Players can walk, run or board an eligible automated caravan along the overland pass. Regional exploration remains open. A representative gives the company an introductory opportunity, and a successful delivery opens recurring services and a regional office. Continued trade can bring visible roadside development. Optional overland landmarks and peaceful encounters reward exploration and introduce the geography.

Keep decisions understandable at a glance. Financial reporting distinguishes revenue, operating expenses and profit from capital investments and cash flow. Advanced optimization can reward interested players, but economic complexity must not impede exploration, progression or casual enjoyment.

Current tuning (prices, speeds, road capacity, disruption probabilities and milestone thresholds) lives in the current checkpoint specification and configuration, not the GDD. It is subject to playtest-driven adjustment.

## 11. Ownership, immersion and social experience

### Ownership

Company and vehicle identity should matter. Initial personalized features include company and asset names, physical headquarters and companions. World interactions should have visible, intuitive affordances; convenient remote management remains valuable.

Potential future features include headquarters expansion, company colors and logos, vehicle liveries, achievement and history displays, and additional collectibles. These are candidates, not approved implementation scope.

### Immersion

Time of day, weather, visible transportation activities, building signage and companions make the world feel alive. E.3 introduces atmospheric regional weather, vehicle movement refinements and the initial dog companion. Weather-related economic effects and pet economies are not part of that checkpoint.

### Social

Social gameplay is a higher priority than deep optimization in the long-term product hierarchy, but does not need to be introduced before the single-player experience is validated. Potential models include shared worlds, cooperative companies and commercial partnerships. The final multiplayer ownership and economic model is unresolved. Do not build competitive multiplayer or company roles without deliberate product and technical design.

## 12. Interface and interaction conventions

The world is the primary physical interface; the HUD is the convenient management layer. Keep gameplay visible.

- Compact floating right-aligned HUD: clock, finances (F), map (M), routes (R), vehicles (V), technology (T).
- Click/tap and keyboard shortcuts provide equivalent supported functionality.
- Significant unread information warrants an exclamation badge; ordinary routine transactions do not.
- Brief, mostly transparent ambient event messages appear on the left; actionable information remains retrievable.
- Company headquarters provides operational awareness and fast travel rather than duplicating every menu.
- Direct world-object interaction supports inspection and naming, with authorized remote alternatives.
- Ensure desktop and touch accessibility, text-input focus, readability in varied lighting and sensible interaction feedback.

Specific layouts and UI acceptance tests belong in checkpoint specifications.

## 13. Delivery and validation principles

Roblox Studio validation, automated regression tests and actual human playtesting are distinct. Do not claim human or physical-device validation unless performed.

- Maintain authoritative server-side economic, progression, ownership and persistence rules.
- Preserve existing player progress during migration; destructive tests use isolated authorized profiles.
- Keep permanent engineering instructions, architecture, tests and progress records in the repository.
- Implement in incremental validated Git checkpoints; document ongoing progress and unresolved risks.
- Prefer deterministic automated regression tests; delegate bounded implementation and validation work to efficient models where supported, escalating significant architecture, security and persistence issues.
- Validate usability and enjoyment with real new players before a major expansion or public release.

Original MVP playtest hypotheses: first delivery within approximately five minutes; meaningful recurring service within ten minutes; first Horse Wagon milestone within twenty to thirty minutes. These are targets to test, not proven requirements or evidence of actual retention.

## 14. Design boundaries and unresolved decisions

The following need deliberate future decisions rather than assumptions:

- Exact world map, scale transitions, geographic identities and region boundaries.
- Detailed era names, milestone definitions, branching technologies, unlock costs and pacing.
- Discovery reveal radius, map visibility, fast-travel conditions and reward rules.
- NPC dialogue, quest implementation, simulation detail and population model.
- Town modernization rules, visual asset strategy and historical continuity.
- Multiplayer cooperation, ownership, permissions, economies and conflict management.
- Monetization, public launch strategy and platform-scale operations.
- Brand identity, production art style, accessibility targets and launch metrics.

## 15. Product decision register

| ID | Confirmed direction |
|---|---|
| PROD-01 | Priority order: progression, discovery, ownership, social, optimization |
| WORLD-01 | Original fictional universe |
| WORLD-02 | Nested geographical scales |
| WORLD-03 | Handcrafted foundation with randomized secondary elements |
| WORLD-04 | Fixed starting location initially; player selection in future |
| PROG-01 | Era milestones with branching technology |
| PROG-02 | Hybrid modernization and visible local world evolution |
| PROG-03 | Technology prerequisites combine investment, achievements, discovery and capabilities; no separate research currency for now |
| DISC-01 | Hybrid information-led and physical discovery |
| NPC-01 | Interactive NPCs initially, laddering toward living societies |
| OBJ-01 | Guided sandbox with primary and optional objectives |

## Revision history

| Version | Date | Description |
|---|---|---|
| 0.1 | 2026-12-19 | Consolidated original vision, accepted prototype direction and confirmed post-E.3 product decisions. Proposed E.4 implementation scope remains separate. |
| 0.1 E.5 addendum | 2026-12-19 | Recorded approved regional expansion, commercial access and unified regional depot decisions. Checkpoint E.5 governs current implementation. |
| 0.1 E.6 addendum | 2026-12-21 | Recorded physical overland travel, caravan formations, regional footholds, standardized offices and peaceful roadside discovery. |
