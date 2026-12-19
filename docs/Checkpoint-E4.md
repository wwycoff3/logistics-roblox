# LOGISTICS Checkpoint E.4

Discovery, company progression and guided exploration · 19 December 2026

[Game Design Document](LOGISTICS_GDD_v0.1.md) · [Checkpoint E.3](Checkpoint-E3.md)

## Scope and status

| ID | Implementation |
|---|---|
| E4-01 | Stable planet, continent, region, area, site, building and corridor records describe the existing playable world. The three weather zones double as local areas. |
| E4-02 | Strategic and dispatch maps withhold unknown pins and corridors. Known and explored markers use distinct styles. The strategic map still renders terrain and player position. |
| E4-03 | Server-owned discovery records store level and source. The current examples cover geography, freight, wagon workshop notes, the dog and a survey marker. |
| E4-04 | Company milestones recognize authoritative freight, construction, purchase, exploration, technology, pet and town outcomes. Milestones award recognition. |
| E4-05 | Shared predicates produce server eligibility and client checklist results. Horse Wagon retains its existing threshold. Tess offers an optional technology lead. |
| E4-06 | Physical visits unlock town travel and reveal regions and routes. The survey stone has a one-time achievement. A dog lead points to the owner's existing adoption town. |
| E4-07 | Three static guides have proximity prompts and repeatable, data-driven dialogue. Proximity and choice validation run on the server. |
| E4-08 | The existing objective button opens a categorized journal with the next primary objective, completion indicators and links into the management menus. |

## Architecture and player flow

- `JourneyConfig` uses stable IDs and parent references independently of `Region` coordinates. Existing route, location and weather IDs map directly into the hierarchy. The planet, continent and region are organizational records for the current playable map.
- Fresh profiles start with HQ and both versions of the grain route available. Essential sites and corridors are marked known. The server checks proximity twice a second during exploration. A known location can be promoted to explored. Roads are examined along their actual alignment outside the yards. Knowing endpoints reveals connections and markets. Expansion-gated commodities still require town growth.
- `Journey` publishes discovery, milestones and travel entitlement in a folder under the player. Normal assignment and commissioning requests check knowledge. A new company unlocks town travel through visits. Legacy saves retain access to both towns. Return posts and riding use the established controls.
- The same milestone definitions feed the journal and server recognition. Primary objectives advance by testing authoritative state, so actions completed out of order still count. Routes, infrastructure and the optional pet remain independent. The optional survey stone awards a milestone without a financial transaction.
- `TechnologyRules.evaluate` supports boolean and numeric conditions through a fact reader. Horse Wagon uses one recurring service, 16 delivered units and 400 investable credits. Unlock and wagon purchase remain separate. The optional inventor lead previews discovery-driven technology without adding a requirement to the current unlock.
- Mara at Westfield Farm explains the grain contract. Ellis at Rivercross reveals Kingston, timber and ore leads or points to the dog. Tess at Kingston supplies the workshop lead. `JourneyNPC` builds prompts and validates identity, living avatar, range and allowed choice. Existing freight simulation continues during dialogue.

## Persistence

Schema v1 gains an optional journey record with levels, sources, completed milestones and a legacy travel entitlement. It initializes during the existing lease acquisition. Legacy records keep their pre-E.4 market knowledge and both town travel destinations. Previously known access alone never counts as a physical visit. Current assets, ledger evidence and completed operational flags can recognize milestones during load without replaying transactions.

The current primary objective is derived from persisted milestones and existing contract state. Repeated NPC choices can reopen a linked interface and cannot duplicate discovery completion. Reset uses the fresh profile factory, which restores starting discoveries and the initial objective path. The reset authorization checks retain their existing boundaries.

## Validation

The 29-case E.3 baseline passed in private Studio with the in-memory adapter. E.4 passed **35/35** cases on the final run. New cases cover geographic ancestry, fresh and migrated travel, map knowledge and a local storage rejoin, milestone recognition without payouts, the preserved technology predicate, survey idempotence and NPC validation. Run it from the Studio server Command Bar using [TESTING.md](../TESTING.md).

- Scripted Studio integration rejected unvisited Kingston travel, opened it after a visit, preserved HQ return and exposed eastern markets through Ellis. Tess's choice published the workshop lead and opened Technology. A fresh starter assignment delivered in **53.95 seconds**, then established recurring service in **108.33 seconds** with one 100-credit reward. These times start at dispatch. The E.3 progression simulations still pass and measure Horse Wagon research at about 6:27 on graded Direct and 10:01 on the trail. Human research pacing remains open.
- In disposable scope `E4_isolated_1797714371397`, a separate Play session restored Kingston exploration, travel, the workshop lead and the settlement milestone at 500 credits. Reset rejected an unauthenticated operator and a wrong target. Authorized reset with confirmation reopened one ox, 500 credits and starting discoveries. Play stopped and the original scope was restored.
- Desktop visual QA reviewed the strategic map and Technology panel at 1571 × 586. The Studio capture showed an unusually dark world after exiting the map despite a normal camera position and daytime clock. In-world presentation still needs direct review. The iPhone 17 Pro simulator showed the checked Technology requirement fitting at 750 × 323 and 401 × 720. Physical phone input and complete simulated touch flows remain untested.

The lead and two bounded client implementers used Sol. Astra reviewed migration and evidence for milestone inference. Luna independently ran the full regression suite and checked guide prompts. Terra reviewed desktop visuals. The requested specialist models were available.

## Manual playtest checklist

1. From a fresh company, open Objectives and use its Routes link. Compare the map before and after visiting a producer and town. Test map drag, zoom, the M shortcut, player marker and HUD notices.
2. Try HQ travel to a known but unvisited town. Walk there, reveal it, use the town return post, then check that HQ travel is offered. Reopen a disposable profile and verify discovery and legacy travel permissions.
3. Talk to all three guides with keyboard, mouse and touch where available. Repeat choices, decline to linger, and check freight progress across the dialogue. Follow the dog lead and find the survey marker.
4. Assign the ox, grade a road, complete freight, then check service, treasury, milestones and Horse Wagon requirements. Repeat in a different order. Compare dispatch-to-delivery and first-player timing against the existing targets.
5. Test the phone-safe layout in both orientations with real touch, camera movement and scrolling. Check objective, map and dialogue readability at night and in rain. Use a disposable private scope for cloud rejoin and developer reset.

## Limits and next decisions

The one-region, one-company prototype uses hidden map information over visible terrain. Guides are static and the survey marker is handcrafted. Physical mobile usability, newcomer pacing and long-session load remain manual validation. For E.5, review whether players naturally find the map and guide leads, and whether a future technology can introduce a discovery gate without making discovery compulsory for basic operation.

## Files

| Area | Added or modified |
|---|---|
| Shared | Added `JourneyConfig.luau`, `TechnologyRules.luau` |
| Server | Added `Journey.luau`, `JourneyNPC.luau`. Updated `Company.legacy.luau`, `CompanyData.luau`, `PlayerOperations.luau`, `Progression.luau` |
| Client | Added `JourneyUI.luau`. Updated `Overview.local.luau`, `DispatchPanel.luau`, `FleetPanel.luau`, `Management.luau` |
| Tests | Added `CheckpointE4_Test.luau` |
| Documentation | Added `Checkpoint-E4.md`. Updated `AGENTS.md`, `ARCHITECTURE.md`, `PROGRESS.md`, `README.md`, `TESTING.md` |
