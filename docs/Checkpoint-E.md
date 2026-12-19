# LOGISTICS Checkpoint E

[Prototype MVP requirements](LOGISTICS_Prototype_MVP_v0.1.md)

## Requirements traceability

| Requirement | Verification |
|---|---|
| WORLD-01 | Existing region, market labels and bridge retained. Western survey is visible and remains on the west bank. Full on-foot traversal is part of manual review. |
| CAM-01 | Desktop map and simulated iPhone tap, drag, zoom and return to avatar mode. |
| CO-01 | Fresh profile started with 500 credits and one ox cart. Recovery fixture covered insufficient funds, reserved expenses and a replayed advance. |
| INF-01 | Two previews show the endpoints, price, distance, ox round-trip estimate and build time. Invalid options, locked assignments and repeat commissions were rejected. |
| INF-02 | Automatic construction and a five-second work-post contribution were exercised. Interrupted work resumed from its saved progress. |
| INF-03 | Direct and Western can be previewed separately. Western was commissioned, paved and verified in both routing directions. |
| FLEET-01/02 | Ox cart and wagon purchases and freight cycles exercised. Prior A–D coverage includes the depot route and the Kingston markets. |
| MARKET-01 | Zero supply and zero demand returned wait reasons without revenue. Departure expenses were reserved, and replaying delivery or return settlement did not pay twice. |
| CONT-01 | Starter grain contract earned its one-time bonus and established the service. |
| SERVICE-01 | The 8-unit contract established recurring grain freight. The service continued to earn revenue. |
| UI-01 | Clickable objectives link to the first road or Fleet. Road actions hide while Fleet is open. Desktop and simulated iPhone input were tested. |
| TECH-01 | The Horse Wagon unlock and purchase succeeded as separate transactions. A replayed purchase and an unaffordable second wagon did not create vehicles. |
| EVO-01 | Rivercross opened one freight market and one wagon stand. Repeated grain deliveries did not duplicate them. |
| SAVE-01 | A D cloud record passed E validation read-only. The E cloud fixture restored interrupted construction and a paid wagon return in separate fresh Studio sessions. Storage fault injection and outbound rollback were covered in D. |
| QA-01 | Internal Studio checklist below. Fresh-player timing, physical phones and lower-end performance need evaluation. |
| CAM-02, SERVICE-02, WORLD-02 | Optional stretch items deferred. |

## Configuration and economy

| Alignment | Price | Distance | Ox round trip |
|---|---:|---:|---:|
| Direct | 100 credits | 240 studs | about 17 sec |
| Western | 65 credits | 331 studs | about 21 sec |

Both take 30 seconds to commission automatically. Western leaves 435 credits at startup and Direct leaves 400. The depot freight route is already open if the player prefers to save the full 500. Vehicle prices, commodity rates, expenses, rewards, starting credits and technology requirements are unchanged.

- Rivercross's opening backlog covers the first contract. Once that backlog clears, its 1.5 units per minute of new demand limits growth more than either road's speed. Ask testers whether they notice that tradeoff before increasing demand or changing road prices.
- A continuously operated starter cart can satisfy the 16-unit technology threshold much sooner than 20–30 minutes on paper. Since that time target includes discovery and optional play, measure it with fresh players before increasing the threshold or slowing the first route.
- Check whether players understand the dispatch advance and the free depot route after spending early credits. The advance is repaid from freight and cannot be invested.

## Run log

- The regular-rate Studio route reached a paid delivery and the 8-unit service comfortably inside five and ten minutes. The observer attached after the assignment and recorded the first payout 8 seconds later and service establishment 73 seconds later. These observer times exclude part of the approach and the time spent choosing and building the road.
- A deterministic run with unmodified market rates and one ox cart on the Western road measured 28 seconds to first unload, 93 seconds to service, 6:01 to technology eligibility, 8:01 to funds for both unlock and wagon, and 8:41 to Rivercross expansion. The clock starts at assignment with construction paid, and models freight movement and waiting. It excludes discovery, construction and input time.
- At 600 Studio server Heartbeat samples, p95 frame interval was about 18 ms. The world had 634 descendants during the starter route run. This is a Studio smoke measurement and does not establish device frame rates or scale limits.
- Checkpoint E used the authorized private universe and the separate `CheckpointE_20261219_MCP_01` DataStore scope. The Checkpoint D test profile was read only to verify legacy direct-road compatibility. No earlier profile was reset.
- After measuring the normal-rate route, a runtime-only fixture accelerated commodity replenishment to exercise the technology, town and wagon stages in the same playtest. Repository balance rates were unchanged.
- The E cloud return restored the Western road with 26 sections. The wagon's four-unit load earned 48 credits before shutdown. After restart, the eight-credit return expense moved the treasury from 99 to 91 exactly once, and the paused ore reassignment survived. The bonus remained at 100. The final record had no active lease.
- The Studio Output showed no runtime errors in the verification run. The private place remained on its existing published version. The E sources are in the repository and the connected Studio edit session.

## Manual evaluation

1. Start a fresh test profile. Without coaching, find the first road using the objective. Compare both alignments and commission one. In a separate run, skip the road and see whether Fleet makes the existing depot route discoverable.
2. Assign the starter cart, watch a full trip and switch between Map and Explore. Locate stock and demand by selecting the farm and town. Note the elapsed time to first delivery and contract completion.
3. Let the service continue, then pause or reassign a vehicle. Try buying without enough money. Review Technology, unlock the wagon and purchase it separately. Watch Rivercross at its freight and technology milestones.
4. In the authorized private experience, use a dedicated test profile and stop at each of three points: while construction is unfinished, after unloading on the return leg, and before unloading outbound. Rejoin and compare the alignment, remaining work, status, vehicles and ledger.
5. Repeat the discovery loop on a real phone. Capture blocked taps, unreadable labels, overlap and unintended camera movement. Record whether players meet the five-minute delivery and ten-minute service goals and reach the technology milestone around 20–30 minutes.

## Evaluation gate

Proceed with a small, moderated evaluation. The Studio results support testing the core loop. Use the first sessions to calibrate technology pacing and touch usability. Leave the current estimates and market limits visible so testers can explain why they chose each road.

The prototype still permits vehicle overlap on shared lanes. Physical-device performance, newcomer timing percentiles and broad hardware coverage remain open. Checkpoint E reads Checkpoint D saves, including its direct road. Use the Checkpoint E scripts to reopen profiles saved with the new Western alignment.
