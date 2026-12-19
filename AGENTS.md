# LOGISTICS development instructions

Read [ARCHITECTURE.md](ARCHITECTURE.md), [TESTING.md](TESTING.md), [PROGRESS.md](PROGRESS.md), and the relevant checkpoint record before changing code. Inspect Git status and preserve unrelated work. Keep changes scoped to the requested checkpoint.

## Product vision and implementation scope

The [LOGISTICS Game Design Document v0.1](docs/LOGISTICS_GDD_v0.1.md) is the authoritative source for product vision and design direction. Use it to guide design decisions within the active checkpoint.

Use the approved checkpoint specification to determine implementation scope, requirements, tuning and acceptance criteria. Future concepts in the GDD require explicit product-owner approval for the active checkpoint before implementation. If the specification is ambiguous or conflicts with the GDD, raise the issue before implementing the affected work.

## Models and delegation

| Work | Agent | Model and effort |
|---|---|---|
| Default development, routine fixes, tests and docs | developer | GPT-6.2 Sol, medium |
| Cross-system design, persistence or security review, difficult diagnosis | architect | GPT-6.3 Astra, high |
| Repeatable regression runs and evidence review | qa | GPT-6 Luna, low |
| Rendered UI and world review | visual_qa | GPT-6.1 Terra, medium |

Use Sol for ordinary lead work. Delegate independent tasks when specialized review or parallel execution justifies the cost. Use Astra selectively. Give agents the revision, specific paths or procedures, expected results, output format, and escalation criteria. Give each edited path one owner and each mutable Roblox Studio session one operator at a time. Keep delegation to one level by default. The lead owns integration, verification and commits.

Have QA independently run or verify high-risk acceptance checks. Route visual checks to visual_qa when a viewport or captures are available. Both roles leave production code and test assertions untouched. For unavailable models, select an efficient supported alternative and record the actual assignment. If delegation is unavailable, run the applicable checks directly and label them as such.

## Checkpoint workflow

1. Review project instructions, architecture, current diff and the last checkpoint.
2. Identify affected systems and risks. Define observable acceptance criteria and required tests.
3. Implement small, independently testable increments. Reuse the existing runner and fixtures. Add regression assertions for changed behavior.
4. Run targeted checks after each increment. Record expected and actual outcomes, environment, and pass, fail, blocked or untested status.
5. Update PROGRESS.md with the current revision or dirty paths, verified work, known failures, and the exact command or action that resumes work.
6. Commit validated increments by explicit path. Review staged content and preserve unrelated staged and unstaged changes. Keep known broken work out of completed checkpoints.
7. Run the relevant broader suite and independently verify sensitive invariants. Escalate complex or repeated unexplained failures to architect with a reproduction, evidence, and suspected boundary.
8. Document remaining manual and physical-device checks, then write the checkpoint completion record with scope, tests and known limits.

If a reliable usage signal shows the session is near its limit, finish the current safe increment and record the resume point. After interruption, inspect Git history, the current diff, PROGRESS.md and the last test results before resuming.

## Persistence and security

- Preserve server ownership, request validation, text filtering, lease checks and idempotent settlement.
- Preserve legitimate profiles, purchased assets and infrastructure. Test old schemas and safe retry or rejoin paths when altering persistence.
- Default to detached fixtures or the in-memory adapter. Use a dedicated disposable private scope and profile for cloud integration and reset tests. Preserve reset authorization and confirmation. Restore Studio settings after the run.
- Keep production profiles, credentials and private player data out of fixtures, logs and repository configuration. Keep public experiences out of development publishing.
- Record automated, Studio integration and human playtest evidence separately. Report blocked and untested checks explicitly.
