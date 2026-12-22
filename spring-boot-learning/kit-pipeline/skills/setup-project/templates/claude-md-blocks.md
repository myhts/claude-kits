<!-- /setup-project appends these two blocks to the project's CLAUDE.md (or AGENTS.md if that's the file the
project already has). Fill the <...> parts; keep each block this short: CLAUDE.md is loaded every turn, so it holds
pointers, not rules. -->

## Agent skills

### Issue tracker

GitHub Issues for this repo, through the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

`ready-for-agent` marks tickets from `/to-tickets`; `wayfinder:map` and `wayfinder:<type>` mark planning maps and their
decision tickets.

### Domain docs

<Single context: `GLOSSARY.md` and `docs/adr/` at the root | Several contexts: `GLOSSARY-MAP.md` at the root>. See
`docs/agents/domain.md`.

## Pipeline

Stack, commands and build mode: `docs/agents/stack.md`. Choose the path by size:

- **Tiny change** (one idea, easy to redo): make it, then open a PR.
- **Anything bigger:** `/grill-with-docs` first; for an event-driven domain it also loads `event-storming`.
- **Bigger than one session, or foggy:** `/wayfinder`, then `/to-spec` and `/to-tickets`.
- **Each ticket:** `/implement <ticket>`. **Each PR:** `/human-review <PR>`, then the human merges.
- **Design card:** `/implement` shows one screen before any code: a sketch, each part and its job, and the
  decisions that are yours. Nothing is built until you agree it.
- **Traces:** each PR comes with a short trace in `docs/traces/`. It opens with that card and what was built
  differently, and its command has already run. Read them in the order `docs/traces/README.md` gives;
  `/pipeline:trace run` runs them all again.
- **Simple means less behaviour, not fewer files.** Each file has one job. A plan, spec or ticket says what the work
  does; it never fixes a list or a number of files.
- **Between phases:** continue if the next phase needs this one's reasoning; otherwise clear, hand off, use a subagent
  or compact, in that order. End each phase by naming the next command, and whether to `/clear` first.
- **The source:** <keep this line only when the stack card names a source> the work answers `<source>`. Every user
  story and acceptance criterion names the line of the source it comes from. Anything else is listed apart, as
  "beyond the source", for the human to take or leave.

<!-- For the small size, write this Pipeline block in place of the one above, and leave out "Agent skills": a small
project has no tracker or domain docs. -->

## Pipeline

Stack, commands, size and build mode: `docs/agents/stack.md`. This project is **small**: the plan is one page,
`docs/scope.md`.

- **Scope:** build only what has a row on the scope page. Anything else, however sensible, is proposed as a line
  under "Not built" and stays out until the human moves it.
- **Each slice:** `/implement scope`. **Each PR:** `/human-review <PR>`, then the human merges.
- **Design card:** `/implement` shows one screen before any code: a sketch, each part and its job, and the
  decisions that are yours. Nothing is built until you agree it.
- **Traces:** each PR comes with a short trace in `docs/traces/`. It opens with that card and what was built
  differently, and its command has already run. Read them in the order `docs/traces/README.md` gives;
  `/pipeline:trace run` runs them all again.
- **Simple means less behaviour, not fewer files.** Each file has one job. A plan, spec or ticket says what the work
  does; it never fixes a list or a number of files.
- **Tiny change** (one idea, easy to redo): make it, then open a PR.
- **Not used here:** `/grill-with-docs`, `/to-spec` and `/to-tickets`. They belong to the full size;
  `/setup-project size` switches.
- **Between phases:** start each command in a fresh session (`/clear`). End each phase by naming the next command.
