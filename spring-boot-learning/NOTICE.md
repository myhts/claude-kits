# Notice

This kit is derived from **claude-ai-spring-boot** by Piotr Mińkowski
(https://github.com/piomin/claude-ai-spring-boot, commit `a5d33af`, 2026-10-16), licensed under the
Apache License 2.0. A copy of the license is in `LICENSE`.

## What changed

Rewritten for **learning by building** rather than generating an app, and checked against Spring Boot 4.1.1.

Removed:
- `spring-boot-engineer` agent (it writes the whole app for you) and `devops-engineer` agent (CircleCI-specific).
- `CLAUDE.md` project rules that are personal preferences (always latest dependency versions, CircleCI,
  `pl.piomin.services`, a README update and version bump on every change).
- `.claude/settings.local.json` (it pre-approved `git commit`, `docker exec` and `docker-compose down`).

Changed:
- `code-reviewer`: read-only; teaches through findings (scenario, how to see it, principle, hint); respects the
  project's chosen architecture; checks data integrity and concurrency; knows the Boot 4 test packages.
- `security-engineer` → `spring-security-reviewer`, and its stack-neutral version `security-reviewer`: read-only,
  attack-scenario based, access control first.
- `docker-expert` + `kubernetes-specialist` → `deploy-reviewer`: read-only, explains runtime behaviour, never
  builds or applies.
- `spring-boot`, `testing-patterns`: fixed for Boot 4 (`@MockitoBean` instead of the removed `@MockBean`, new test
  slice packages, `RestTestClient`, Testcontainers 2, Jackson 3, `resilience4j-spring-boot4`); problem-details
  handling that doesn't race Boot's own handler.
- `jpa-patterns`: each pitfall shown with a query-counting test.
- `design-patterns`: the outbox example fixed (wait for broker acks before marking, `FOR UPDATE SKIP LOCKED`,
  `LIMIT`, `MANDATORY` propagation, at-least-once noted) and verified by tests; idempotent consumer added; sagas
  with compensation; CQRS with read-your-writes.
- `logging-patterns`: request id with input sanitising, propagation across threads, virtual threads and messages.
- `java-modern`: virtual threads' limits (downstream bottlenecks, pinning on 21–23 vs 24+, consumers).

Added:
- `implementer` agent: the original's code-generating role (spring-boot-engineer, docker-expert, devops-engineer,
  kubernetes-specialist), used only on explicit request, following the project's own conventions, with tests,
  verification, a teaching hand-over, a record in PROGRESS.md, and hard limits (no commits, deploys or secrets).
- `--e2e` (kit-e2e/): end-to-end testing with Playwright Test + Testcontainers (stack config, image freshness guard,
  localhost-only host guard, `stack:up` for repeated runs), the `e2e-testing` skill, the `e2e-tester` agent and a
  Playwright MCP config limited to localhost. Patterns first proven in a real project's suite.
- `transactions` skill with 18 proving tests in `kit-check` (`TransactionTrapsTest`); `distributed-systems` and
  `system-design` skills, generalised from the tested code and interview material of EventStorm, the author's private example project.
- `blind-reviewer` agent: reviews with no project context (`omitClaudeMd`, no skills, no docs), from a fingerprint of
  the stack it reads off the build files, against published best practices with cited sources. Compared with
  `code-reviewer` in `kit-check/reviewer-eval/` (3 runs each, blind grading): a draw, so both are kept.
- `build-templates` skill: Dockerfile, compose, GitHub Actions CI and Kubernetes manifests, built/run/validated.
- `mentor` agent, `learning-loop`, `resilience-patterns` and `interview-drill` skills.
- `docs/learning/LESSONS.md` and `PROGRESS.md` templates, `install.sh`.
- `kit-check/`: a Spring Boot 4.1.1 project whose tests prove the code shown in the skills.

Added 2026-10-25:
- `--ai` (kit-ai/): the `llm-engineering` skill with `evals.md`, `synthetic-data.md`, `review-checklist.md` and a
  CI eval workflow; `CLAUDE.ai.md` rules; a WireMock fake of the model for the e2e stack (`llmFake` option). Code
  shapes proven by 23 tests in `kit-check` (`com.example.kitcheck.llm`) against a local fake API.
- `--web` (kit-web/): a React + Vite + TanStack Query template and the `react-frontend` skill.
- `code-reviewer`, `spring-security-reviewer` and `blind-reviewer`: checks for code that calls a language model. The
  before/after evaluation is prepared in `kit-check/reviewer-eval/` (`prepare-llm.sh`, fixture `llm-claims`) and
  not yet run.

Added 2026-11-21:
- `kit-check/reviewer-eval/`: `prepare-arms.sh` (copies of one agent with only `model` and `effort` changed),
  `score.py --baseline` (a pass rule for such an arm), the model, cost and time of each run in `extract.py`,
  `grader-prompt.md`, and a fix to `blind.py`. First used on `code-reviewer`: Opus at high effort against Opus at
  medium and Sonnet at high; results in `results/2026-11-21-*`.
- `llm-engineering/evals.md`: cost per correct case, API errors counted apart from wrong answers, reading the
  failing cases' raw responses, and a "Choosing the model" section.
- Review models (pipeline 0.6.4): a "Review models" section in the stack card template, a sixth question in
  `setup-project` with the argument `review-models` to ask it again, and `implement` starting each reviewer with
  the model and effort the card names.

Added 2026-11-25 (pipeline 0.6.5):
- The merge guard also blocks skipping the git hooks (`--no-verify`, `git commit -n`, `-c core.hooksPath`), `rm -r`
  on the project, the home folder, `.git` or `.github`, deleting a CI workflow, and deleting data (Docker volumes,
  `DROP` and `TRUNCATE` through a database client, `dropdb`, a Redis flush). These additions are ours, not from
  `git-guardrails-claude-code`. `verify-pipeline.sh` feeds it 47 commands to block and 33 to allow.
- A weakened check (a removed assertion, a switched-off test, a CI step allowed to fail) is always a must-fix in
  `code-reviewer`, can't be contested in `implement`, and is on the `implementer`'s ask-first list.

Added 2026-11-25 (pipeline 0.6.6):
- `skills/implement/usage.sh`: the time and usage of one step, added up from Claude Code's records of the session
  and of each agent. `/implement` ends its PR comment with the table and `/human-review` ends its record with it.
  Checked in `verify-pipeline.sh` on a made-up session.

Added 2026-12-04 (pipeline 0.6.7):
- Protected paths: `skills/setup-project/protected-paths.sh` writes a deny rule for reading into
  `.claude/settings.json` for each file or folder the human names, and suggests candidates from names alone. A
  seventh question in `setup-project`, the argument `protected-paths` to add entries later, and a "Protected paths"
  section in the stack card template. Checked offline in `verify-pipeline.sh`, and against a live Claude in
  `kit-check/verify-protected-paths.sh`. The idea of limiting what an agent can reach per task comes from Monzo's
  "Building Agent Chip" (https://monzo.com/blog/building-agent-chip); the rules and the sandbox are Claude Code's own.

Added 2026-12-08 (pipeline 0.7.0):
- `/pipeline:trace`: one request followed through the code to answer one question, a ticket or a pull request.
  The skill writes `docs/traces/<id>.trace.json`; `skills/trace/tools/trace-build.mjs` checks every path and line
  in it and writes the page, and `trace-check.mjs` lists the steps whose lines have changed since. Ours. The
  example is invented. Checked offline in `verify-pipeline.sh`.

Added 2026-11-27:
- `kit/CLAUDE.md`: "Ask before" also names deleting data and removing or loosening a test or an assertion, to match
  the `implementer`'s ask-first list from pipeline 0.6.5.

Added 2026-11-01 (the stack-neutral pipeline):
- `kit-pipeline/upstream/`: 15 skills copied **unchanged** from **mattpocock/skills** by Matt Pocock
  (https://github.com/mattpocock/skills, commit `4ae2317`, 2026-10-31), MIT License, Copyright (c) 2026 Matt Pocock:
  `grilling`, `grill-with-docs`, `domain-modeling`, `wayfinder`, `research`, `prototype`, `wizard`, `to-spec`,
  `to-tickets`, `tdd`, `codebase-design`, `diagnosing-bugs`, `pr`, `retro`, `writing-for-agents`, plus the tracker and
  domain templates from `setup-matt-pocock-skills`. The only edits are two mechanical substitutions, applied and
  checked by `kit-check/verify-pipeline.sh`: `setup-matt-pocock-skills` → `setup-project`, and in `tdd` a pointer to the
  `code-review` skill → the `code-reviewer` agent. The `pr` skill's summary section credits Dex Horthy's `show-me`
  (HumanLayer); see `kit-pipeline/upstream/pr/CREDITS.md`.

  MIT License text for those files: Permission is hereby granted, free of charge, to any person obtaining a copy of
  this software and associated documentation files (the "Software"), to deal in the Software without restriction,
  including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
  copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following
  conditions: The above copyright notice and this permission notice shall be included in all copies or substantial
  portions of the Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
  INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
  IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN
  ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
  DEALINGS IN THE SOFTWARE.
- `kit-pipeline/hooks/merge-guard.sh`: adapted from `git-guardrails-claude-code` in the same repository (MIT): blocks
  merges, pushes to main/master, force pushes and destructive git commands; lets feature-branch pushes through.
- Our own: `setup-project`, `implement`, `human-review`, `deploy`, `event-storming`; `code-reviewer` made stack-neutral
  with standards and spec axes (its Spring checklist moved to `kit/.claude/skills/spring-boot/review-checklist.md`);
  `implementer` made stack-neutral with build modes; the plugin marketplace at the repository root.
