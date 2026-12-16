---
name: setup-project
description: "Set up a repository for the delivery pipeline: stack card, tracker and domain docs, coding standards, CLAUDE.md pointers, the pack plugin, labels, PR checks, and a GitHub ruleset that protects main. Run once per repo, before the other pipeline skills; with the argument protect, it only adds or updates the protection; with review-models, it only asks which model each reviewer runs on; with protected-paths, it only asks which files and folders Claude must not read; with size, it only asks whether the project is small or full; with scope and a source document, it only drafts the one-page plan of a small project."
disable-model-invocation: true
---

Prepare this repository so every pipeline stage knows its stack, its commands, its tracker and its build mode. The
result is a handful of small files the other skills read; nothing here writes application code.

With the argument `protect`, do only step 1's GitHub bullet and step 5.

With the argument `review-models`, do only question 6 of step 2. Show what the stack card says now, ask, then write
the answer into the card's "Review models" section (add the section from the template if the card has none) and
repeat the note on how to change it.

With the argument `protected-paths`, do only step 1's last bullet and question 7 of step 2. Then run the script with
the human's entries, show what it printed, and bring the card's "Protected paths" section in line (add the section
from the template if the card has none).

With the argument `size`, ask only the size question of step 2 and write the answer into the card's "Size" section
(add the section from the template if the card has none). Going from small to full, carry on with steps 2 to 5 for
what the small size left out. Going from full to small, rewrite the Pipeline block and draft the scope page; delete
nothing.

With the argument `scope <source>`, do only "The scope page" below. If `docs/scope.md` still has unticked slices,
ask whether the new work replaces them or joins them. A page with every slice ticked is replaced: git keeps it.

**A fresh session.** If this conversation already holds other work (the explorer, say), mention it in one line and
suggest `/clear`, then the same command again: the setup reads the repository, not the conversation. Carry on if the
human says so.

Files this skill fills in live beside it: [templates/stack.md](templates/stack.md),
[templates/scope.md](templates/scope.md), [templates/CODING_STANDARDS.md](templates/CODING_STANDARDS.md), [templates/claude-md-blocks.md](templates/claude-md-blocks.md)
and [templates/github/](templates/github/). The tracker and domain doc templates come from the upstream skills:
`${CLAUDE_PLUGIN_ROOT}/upstream/setup-matt-pocock-skills/issue-tracker-github.md` and `domain.md` in the same folder.

## 1. Explore

Look before asking. Record what you find:

- **Stack:** `pom.xml` or `build.gradle*` with Spring Boot → `spring`. Any other stack → `none` (a TypeScript pack is
  planned; until it exists, TypeScript repos use `none` too). More than one stack in the repo → ask which one the
  pipeline should follow.
- **Commands the repo already has:** `mvnw`, `package.json` scripts, a Makefile, the CI workflow. These become the stack
  card's commands; prefer what exists over inventing.
- **Existing files:** `CLAUDE.md` or `AGENTS.md`, `docs/agents/`, `GLOSSARY.md` or `GLOSSARY-MAP.md`, `docs/adr/`,
  `CODING_STANDARDS.md`, `.github/workflows/`, `.claude/settings.json`.
- **GitHub:** `gh repo view --json nameWithOwner,visibility,defaultBranchRef`. Confirm it's the user's own repo.
- **Tools:** `gh --version` (2.94 or later gives native sub-issue and blocking flags; older versions use the `gh api`
  fallbacks in the tracker doc, and work), `claude plugin marketplace list` (is `kits` registered, and from a GitHub
  repo or a local directory?).
- **What Claude shouldn't read:** `bash "${CLAUDE_SKILL_DIR}/protected-paths.sh" --suggest`. It lists what looks like
  secrets or client data, from file and folder names alone. Never open anything it names, to check it or for any
  other reason: the human says what it holds.

Done when every bullet has an answer or a "not present".

## 2. Ask, in one round

Present the findings, then ask the open questions together, each with your recommended answer. A "yes" accepts the
recommendation.

**First, the size.** It decides what else is asked and written. Still ask in one round: put the size and the
questions of the size you recommend together, and ask the rest only if the human picks the other size.

- **small:** hours to a couple of days, one person, and one source document that says what to build: a brief, a
  task, a page. Recommend it when such a document exists and the work fits about 12 requirements.
- **full:** a product, or work with no source document. Recommend it otherwise. It is the path below, unchanged.

For **small**, ask only these, then follow "The small size" below in place of steps 3 to 5:

- question 1, the pack;
- the **source**: a path or a link;
- the **budget**: time on the clock, such as "3 hours" or "2 days", or none;
- question 7, only when `--suggest` printed something.

Everything else takes its default without a question, and the card says how to change each: build mode `deliver`,
a PR budget of 400 lines, `code-reviewer` on Sonnet at high effort with the other reviewers on the session's model,
traces `local`, no CI checks, no tracker or domain docs.

For **full**, ask all seven. When the work answers a source document, ask for it too: it goes into the card and the
Pipeline block. Traces are `committed` without a question; the card says how to change it.

1. **Pack**: the detected one. If it's `none`, say what that means: every stage, agent and the merge guard work the
   same; what's missing is stack knowledge. There's no review checklist (offer to put the stack's main rules into
   `CODING_STANDARDS.md` now) and no verified templates (`/deploy` writes from a described shape instead).
2. **Default build mode**: learn (the learner writes the code), build-with-me (small blocks the human checks), or
   deliver (the implementer builds whole tickets). Recommend learn for a learning project, build-with-me when the human
   wants to learn while shipping, deliver otherwise.
3. **Domain layout**: one context (one `GLOSSARY.md`) unless the product clearly has separate languages; Event Storming
   can split it later.
4. **PR budget**: 400 changed lines.
5. **Write the CI checks** (`pr-size`, `human-review`, and the pack's CI if the repo has none): yes.
6. **Review models**: which model and effort each reviewer runs on in `/implement`'s automated review. Show the
   template's "What was measured" note and its `blind-reviewer` note as they are, then offer:
   - `code-reviewer` on Sonnet at high effort, every other reviewer on the session's model. Recommend this: it is
     the one setting that has been measured.
   - Every reviewer on the session's model, as before.
   - A setting per reviewer. Say which ones are unmeasured, and for `blind-reviewer` give the template's reason for
     leaving it alone unless the human has to.

   Say that this is asked once: the answer goes into the stack card, no ticket stops to ask again, and the card says
   how to change it later.
7. **Protected paths**: the files and folders Claude must not read. Show what `--suggest` printed as a table, and
   recommend every `default`, `keys` and `folder` line. For each `maybe` line, ask whether the data is real or
   invented. Then ask what else in the repository holds secrets, client data or personal data. Show the template's
   "What a rule stops" and "What it doesn't stop" notes as they are. Say that this is asked once: the rules go into
   `.claude/settings.json`, the list into the stack card, and the card says how to add to it later.

Done when the user has answered or accepted the size and every question that size asks.

## 3. Show the plan, then write

List every file you will create or edit, one line each, and wait for an OK. Edit existing files in place and leave
everything you weren't asked to change as it was.

- **`docs/agents/stack.md`** from the template. Fill each command from step 1, run the fast ones once (compile or
  typecheck, one test file) to confirm they work, and mark missing ones "not set up yet". Name the pack's files as
  `<plugin>@kits: <path inside the plugin>`. For `spring`, the review checklist is
  `spring@kits: .claude/skills/spring-boot/review-checklist.md` and the templates are
  `spring@kits: .claude/skills/build-templates/`. Anyone reading the card finds the plugin's folder with
  `claude plugin list --json` (its `installPath`). Fill "Size" and its source. Fill the "Review models" table from question 6 and keep its
  three notes. Fill the "Protected paths" list from question 7, one entry a line with what it holds, and keep its
  notes. Fill "Traces": `local` for the small size, `committed` for the full one.
- **`.gitignore`:** when traces are `local`, add `docs/traces/` to it, with a comment line saying why: "traces stay on
  this machine (docs/agents/stack.md, Traces)".
- **Protected paths:** run `bash "${CLAUDE_SKILL_DIR}/protected-paths.sh" <entry>...` with the entries from question
  7, and show what it printed. It writes a rule for each into `.claude/settings.json`, only adds, and leaves every
  other setting as it was. If the human wants nothing protected, skip it and write "none" in the card.
- **A front end in the repository** (a `package.json` with React, whatever the pack): name
  `spring-web@kits: .claude/skills/react-frontend/SKILL.md` in the card's review checklist when that plugin is
  installed. Then add the two size limits from its "One job per component" section to the project's linter config,
  unless they're there, and run the linter. Code already over a limit: list the files and lines, leave the limits as
  they are, and propose the split as the first ticket or slice.
- **`docs/agents/issue-tracker.md`** from the upstream GitHub tracker template, and **`docs/agents/domain.md`** from the
  upstream domain template, set to the chosen layout.
- **`CODING_STANDARDS.md`** from the template, only if the repo has none.
- **`CLAUDE.md`** (or the existing `AGENTS.md`): append the two blocks from `claude-md-blocks.md`, filled in. Replace an
  existing `## Agent skills` or `## Pipeline` block rather than adding a second one.
- **Plugins for this project:**
  - Run `claude plugin marketplace add <toolkit source> --scope project`. Use `owner/repo` when `kits` is registered
    from GitHub, or the local directory path otherwise.
  - Then run `claude plugin install pipeline@kits --scope project`, and `claude plugin install <pack>@kits --scope
    project` unless the pack is `none`. These write `.claude/settings.json`, so collaborators get the same plugins.
- **`.github/workflows/`:** copy `templates/github/pr-size.yml` and `templates/github/human-review.yml`. If there is no
  CI yet, copy the pack's `ci-github-actions.yml` as `ci.yml` and fill its placeholders from the stack card. With no
  pack, write a short `ci.yml` instead: on pull requests and pushes to `main`, check out, set up the toolchain at the
  version the repo pins, then run the stack card's lint and full verify.
- **Labels:** create `ready-for-agent`, `size/large`, `wayfinder:map`, `wayfinder:grilling`, `wayfinder:research`,
  `wayfinder:prototype` and `wayfinder:task` with `gh label create <name> --force`.

Done when every listed file exists with no `<...>` placeholders left, and each command in the stack card has been run
once or is marked "not set up yet".

## The small size

In place of steps 3 to 5. List the files first and wait for an OK, as in step 3.

**Write** the stack card (as in step 3, with "Size" set to small and its source), the linter's size limits when there
is a front end (as in step 3), the `.gitignore` line for local traces, the small Pipeline block from
`claude-md-blocks.md` (no "Agent skills" block), and the plugins. Run the protected-paths script when question 7 was
asked. **Don't write** the tracker and domain docs, `CODING_STANDARDS.md`, the workflows, the labels or the ruleset:
`/pipeline:setup-project size` adds them if the project grows.

### The scope page

Draft `docs/scope.md` from [templates/scope.md](templates/scope.md). The page is the whole plan, so what it leaves
out is not built.

1. **Read the whole source.** Fetch a link. If any part can't be read, say which part and ask for it; never fill a
   gap from what such documents usually say.
2. **What is built:** one row per thing the source asks for, close to its words, in its order. Nothing else gets a
   row. "Built" is the simplest behaviour that does it, with no file names and no number of files: the code's
   structure follows the pack's skills, and a plan that fixes it ends up defending it. "Proved by" names a test at
   the highest seam that can show it; rows may share a test, and what the source calls optional is marked so.
3. **Decided:** only a question the source leaves open that changes what is built. At most five, each with your
   recommended answer: the simplest one that meets the source.
4. **Not built:** every line the source rules out, then everything you were about to add that has no line: sign-in,
   containers, deployment, a second database, styling past usable, extra error cases. Mark those "not asked".
5. **Slices:** two to five, in build order. Each is a thin path through every layer that can be shown working on its
   own, and fits one pull request under the PR budget. Each names its rows, a time target in minutes, the slices it
   comes `after`, and what it is done when. Project set-up belongs to slice 1. The targets add up to about five
   sixths of the budget; the rest is for the whole read (`/implement whole`), running it once and writing notes. Mark
   one slice `cut first`: the one the source needs least.
6. **Is it small?** More than about 12 rows or 5 slices isn't. Say so, and offer the full size or a smaller cut.
7. **Show the page and wait.** The human cuts and corrects it. On their OK, write `Started` as the time now
   (`date -u +%Y-%m-%dT%H:%MZ`): the budget counts from there.

**Hand over** in a few lines: the files written, the slices with their targets, how to change the size
(`/pipeline:setup-project size`), and the next command in a fresh session: the human commits these files, then
`/pipeline:implement scope`. `/pipeline:next` shows the budget and what is left of it.

## 4. Hand over

Tell the user, in a few lines:

- What was written.
- **Review models:** what each reviewer runs on, and the three ways to change it: edit the stack card's "Review
  models" table, run `/pipeline:setup-project review-models`, or name a setting for one review when running
  `/implement`.
- **Protected paths:** what Claude can no longer read here, the one thing the rules don't stop (the card's note),
  and how to add an entry: `/pipeline:setup-project protected-paths`.
- **Protecting `main`:** if the setup files are already on the default branch, go on to step 5 now. Otherwise the human
  commits them and merges them, then runs `/pipeline:setup-project protect`; `/pipeline:next` reminds them.
- **`gh` older than 2.94:** suggest `brew upgrade gh`.
- **What to run next,** in a fresh session (`/clear` first): `/grill-with-docs` for the first feature, or
  `/wayfinder` when the work is too big for one session. `/deploy` sets up Kubernetes when there is something to
  ship. From then on, `/next` reads the repo and names the next command whenever they're unsure.

## 5. Protect `main`

A GitHub ruleset makes the flow binding on GitHub's side too: no direct or force pushes to the default branch, every
change through a PR, and the required checks green before the merge button works. It's free on public repositories; a
private one needs GitHub Pro, Team or Enterprise (if so, say that the merge guard still stops Claude, and stop). In the
repo, at most one line of the stack card changes.

1. **Ready?** `git fetch`, then `.github/workflows/human-review.yml` must be on the default branch
   (`git ls-tree --name-only origin/<base> .github/workflows/`). A required check whose workflow isn't there yet would
   block every PR, so if it's missing, stop: the setup gets merged first.
2. **Choose the required checks** from the workflows on the default branch:
   - always `human-review`, the status its workflow sets;
   - each job that runs on `pull_request` and must pass (lint, build, tests). Its check is named by the job's `name:`,
     or by its key when there is none; a matrix job reports one check per combination, `name (value)`;
   - not the `pr-size` or `human-review` workflows' own jobs: they never block a merge;
   - not a job whose workflow filters `pull_request` by `paths`, `paths-ignore` or `branches`: a PR the filter skips
     never reports the check, and waits for it forever. Say so, and suggest removing the filter;
   - not a check under **Checks not required** in the stack card.

   When a recent PR exists, compare with its real check names (`gh pr checks <n>`): one typo blocks every PR.
3. **Show and wait for an OK:** the checks, and what the ruleset `claude-kits: main` does:
   - a PR for every change, with no approvals required: a solo owner can't approve their own PR, and `human-review` is
     the gate;
   - each check must pass, set by GitHub Actions; a status posted any other way doesn't count;
   - no force pushes, no deleting the branch, and no bypass, admins included;
   - branches needn't be up to date with `main`, unless the human wants that (`--strict`). The cost: each merge makes
     the other open PRs update, and every update needs a new review record.

   A check the human leaves out on purpose goes under **Checks not required** in the stack card, so `/next` stops
   suggesting it.
4. **Apply:** `bash "${CLAUDE_SKILL_DIR}/protect-main.sh" [--strict] <check>...`. Running it again only adds checks
   and never loosens anything. Removing a check, or switching the ruleset off, is the human's, in Settings → Rules →
   Rulesets; the merge guard stops Claude doing it with `gh api`.
5. **Report** what the script printed: the ruleset's link, its checks, and any note about a classic branch protection
   rule, which the human can delete in Settings → Branches once the ruleset looks right.

Done when the script has printed the ruleset, or the human has chosen to wait. When CI gains a job later, `/next` names
it and this step runs again.
