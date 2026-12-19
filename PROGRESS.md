# LOGISTICS progress

## Current checkpoint

E.4 builds on E.3 commit `5371b12`. The E.3 baseline passed 29/29 tests again in private Studio with in-memory saves. E.3 human acceptance and physical mobile retesting remain pending. See the [E.3 checkpoint](docs/Checkpoint-E3.md).

The E.4 server foundations and six new cases passed 35/35 in the first regression run. Client integration and final verification are in progress. Resume by syncing the E.4 source and `CheckpointE4_Test` to private Studio, running the full suite, and checking map, objectives, dialogue and travel in Play with cloud saves disabled.

## Development workflow

- Added repository instructions, project agent roles, an architecture guide and repeatable test instructions. Workflow files are tracked separately from the preexisting E.3 gameplay work.
- Reused the E.2/E.3 suite and added four storage and companion cases. The runner now fails on an empty selection and cancels timed-out yielding cases.
- Studio results with cloud saves disabled were **29 passed, 0 failed**. A delegated QA run on GPT-6 Luna/low independently returned **4 passed, 0 failed** for `PersistenceCompanion`. The empty-filter failure was checked separately.
- The current session model catalog lists all four requested model IDs and efforts. Codex CLI 0.179.0 loaded the project Sol/medium default and invoked the named `qa` role in a regular read-only session. The project enables the CLI's stable multi-agent feature. Use a regular session for delegation. An ephemeral run failed because its parent rollout was absent.

## Remaining checks

- Run physical desktop and mobile product-owner acceptance for E.3. Use the existing checklist and keep human evidence separate from Studio results.
- Run live purchase eligibility and request replay, real text filtering, cloud rejoin and reset when those systems change. The detached runner does not automate those entry points.
- Start the next increment from the instructions in [AGENTS.md](AGENTS.md). Record the commit or dirty paths, targeted checks, and exact resume action here before pausing. Run the [full suite](TESTING.md#unit-and-simulation-tests) before checkpoint handoff.
