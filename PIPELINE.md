# The flow, step by step

<p align="center"><img src="docs/assets/flow.png" width="100%" alt="The flow in nine steps, grouped as plan, build, review and ship, then keep improving with /retro."></p>

Every step below has the same shape: why it exists, what you type, what Claude does, what you do, what you get, and
how you know it's done. One **example feature** runs through all nine steps:

> 📚 **The example:** a library app. *Members can reserve a title when every copy is out, and are told when a copy is
> set aside for them.*

The pills on each card say **who acts**: **YOU**, **CLAUDE**, or **CI** (GitHub Actions).

**Jump to:** [An existing project](#an-existing-project) · [0 Set up](#0-set-up-once) ·
[1 Plan](#1-plan-the-language) · [2 Event Storming](#2-event-storming) · [3 Build](#3-test-first-build-with-container-tests) ·
[4 PR](#4-a-small-pr) · [5 Reviewers](#5-two-reviewer-agents) · [6 Your review](#6-your-review) ·
[7 Merge](#7-you-merge) · [8 Actions](#8-github-actions) · [9 Kubernetes](#9-kubernetes) ·
[Keep improving](#keep-improving) · [When something goes wrong](#when-something-goes-wrong) · [Reference](#reference)

### The whole flow in commands

```text
/pipeline:setup-project              once per repo
/pipeline:grill-with-docs <idea>     1     plan the language (step 2 joins in for event-driven work)
/pipeline:to-spec                    2     the plan becomes a spec issue
/pipeline:to-tickets                 2     ...and the spec becomes small tickets
/pipeline:implement #42              3–5   build test-first, open a small PR, automated review
/pipeline:human-review #57           6     your review
  press Merge on GitHub              7     only you can
  nothing: GitHub Actions runs       8–9   test, build, staging, your approval, production
/pipeline:deploy                     once, before the first release
/pipeline:retro                      now and then
/pipeline:next                       any time: where am I, and what do I type next?
/pipeline:project-explorer           any time: how does this code work? (first, in an existing project)
/pipeline:trace <question>           any time: one request followed through the code, line by line
```

**One step, one session.** Start each command in a fresh session: `/clear`, or a new tab after a plugin update. The
exception is planning: `/to-spec` writes the spec from the grilling conversation, so `/grill-with-docs`, `/to-spec`
and `/to-tickets` run in one session. Everything else a step needs is on GitHub and in the repo, not in the last
conversation. Each step ends by naming the next command, and `/project-explorer`, `/setup-project`, `/implement` and
`/human-review` remind you if you start one in a busy session.

### Where do I start?

**Already under way?** Type `/pipeline:next`. It reads the open PRs and their review records, the ready tickets, specs
and maps, and CI on `main`. Then it shows which step you're on and names one command. Work closest to production comes
first, so what's in flight finishes before something new starts. It changes nothing.

```text
Step 6 of 9 · Your review · you/library on main · deliver mode

Plan → Storm → Build → PR → Agents → [Your review] → Merge → Actions → K8s

Next: /pipeline:human-review #57
"Reserve a title" has no review record for its head commit 1a2b3c4 yet.

Also open
- Step 3 · /pipeline:implement #43: "Notify the member" is ready: nothing blocks it.
```

**Bringing in a codebase that already exists?** Understand it first, then set it up: see
[An existing project](#an-existing-project) below.

**Starting something new?**

```mermaid
flowchart LR
    A(["New work"]) --> B{"Tiny?"}
    B -- yes --> S["Open a PR,<br/>go to step 6"]
    B -- no --> C{"More than<br/>a session?"}
    C -- yes --> W["/wayfinder<br/>map"]
    C -- no --> G["1 · /grill-with-docs"]
    W --> G
    G --> D{"Event-<br/>driven?"}
    D -- yes --> E["2 · Event Storming"]
    D -- no --> T["/to-spec<br/>/to-tickets"]
    E --> T
    T --> I(["3 · /implement"])
```

**Tiny** means one idea that's quick to review and cheap to redo, like fixing a label or a failing test. **Event-driven**
means several actors, things that happen over time, and background reactions. **More than a session** means more fog
than one conversation can clear, or a need to research or prototype before deciding.

### An existing project

**Understand the code before you change it.** Every later step builds on that: the glossary starts from the words the
code already uses, and the tickets start with any reshaping the code needs. In a codebase that's new to you:

1. **See how it works** with `/pipeline:project-explorer` (the card below).
2. **Set it up** as in [step 0](#0-set-up-once). `/pipeline:setup-project` reads the commands, CI and docs you already
   have, fills the stack card from them, and edits existing files in place. It adds a `ci.yml` only if there's no CI.
3. **Take one small change through the whole flow,** from [step 1](#1-plan-the-language). Where the code's words and
   the glossary disagree, the rename lands as its own small PR first.

| | |
|---|---|
| **You&nbsp;type** | `/pipeline:project-explorer`, optionally with a focus: `/pipeline:project-explorer focus on loans` |
| **Claude** | first checks for confidential data, secrets and shared infrastructure. Then it surveys the stack, entry points and dependencies, runs the app the normal way, and drafts a map. For each flow you pick, it runs the flow, captures and scrubs the data at every step, and proves that a breakpoint hits there |
| **You** | choose the flows (it recommends 4–8) and where the page lives: a file you open from disk, or a page inside your own front end. Later you decide whether you want concept pages and scaling labs |
| **You&nbsp;get** | `docs/explorer/explorer.html`: the architecture map, and each flow step by step with real data. Debugger configs for every part of the system. `TOUR.md`, a first hour in the debugger, and `FLOWS.md`, checkbox guides from "run it" to "break it" |
| **Done&nbsp;when** | you can follow a request through the code under the debugger, and every view on the page passes its check |

**It explains; it doesn't build.** It writes only its own folder and the debugger configs, and asks before anything
else, such as a dependency for the debugger or a dev-only failure switch for a lab. Bugs it finds are reported with a
way to reproduce them, not fixed: each fix goes through the flow as a ticket. If the app can't run on your machine,
its flows are traced from the code and marked that way.

> 📚 **In the example:** the library app already lets members borrow and return copies. The explorer traces *Borrow a
> copy* and *Return a copy*, so you watch the loan row change under the debugger before planning reservations, which
> start when a copy comes back.

<details>
<summary><b>Tips and variations</b></summary>

- **A big codebase:** it surveys each service with its own subagent on Sonnet, which only reads, and keeps the
  judgement (the map, the flows, the explanations) on Opus, so run your session on Opus. Measured: the same findings
  at about half the cost ([kit-check/explorer-eval](spring-boot-learning/kit-check/explorer-eval/)). Start with 4–6
  flows; `PROGRESS.md` lets a later session resume and add more.
- **A new project:** run it once there's something to walk through, such as the first working slice, and again after
  each phase to keep the map current.
- **Not your repository** (work, a client): install nothing without the owner's agreement, and check for confidential
  data before any of it reaches a model.
- **It needs** Node 22+, and Chrome or Chromium for the page check.

</details>

---

## 0. Set up once

**Give the repo what every step needs to know:** its stack, its commands, its tracker and how much code you want to
write yourself.

| | |
|---|---|
| **You&nbsp;type** | `claude plugin marketplace add myhts/claude-kits --scope project` and `claude plugin install pipeline@kits --scope project` in a terminal, then `/pipeline:setup-project` in Claude Code |
| **Claude** | looks at the repo (stack, existing commands, CI, docs), then asks **seven questions in one round**: pack, build mode, domain layout, PR budget, CI checks, which model each reviewer runs on, and which files and folders Claude must not read. Each comes with a recommended answer |
| **You** | answer, or say "yes" to take the recommendations. Then approve the list of files it will write |
| **You&nbsp;get** | the stack card `docs/agents/stack.md` (commands, mode, budget, review models, protected paths, deploy target), the rules in `.claude/settings.json` that keep Claude from reading the files you named, `CODING_STANDARDS.md`, the tracker and domain notes, two short blocks in `CLAUDE.md`, the PR checks (`pr-size`, `human-review`, and `ci.yml` if you had none), the labels the planning steps use and, once the setup is on `main`, a GitHub ruleset that protects it |
| **Done&nbsp;when** | every command in the stack card has run once, or says "not set up yet" |

**Then protect `main`.** Once the setup is merged, `/pipeline:setup-project protect` adds a GitHub ruleset: every
change goes through a PR, the `human-review` check and CI must pass, and nobody can force-push or delete `main`, admins
included. It's free on public repositories. When CI gains a job later, `/pipeline:next` names it and the same command
adds it. Loosening the ruleset or switching it off stays yours, in Settings → Rules.

**What Claude can't read.** The setup lists what looks like secrets or client data, from file and folder names alone,
and asks which of it Claude must not read. Each answer becomes a rule in `.claude/settings.json`: Claude's file tools
and commands such as `cat` are then refused on those files, in the session and in every agent. A command that reads
files without naming them, such as `grep -r`, still gets through; Claude Code's sandbox closes that from the same
rules, and the stack card says how and what it costs. `/pipeline:setup-project protected-paths` adds an entry later.
These are a project's defaults: an organisation enforces its own list through Claude Code's managed settings.

<details>
<summary><b>Tips and variations</b></summary>

- **Spring Boot repo:** `/setup-project` also installs the `spring` pack, which adds the Spring review checklist and
  verified build and deploy templates.
- **Any other stack:** everything works the same. With no pack, the stack-specific knowledge lives in
  `CODING_STANDARDS.md`; `/setup-project` offers to write the stack's main rules there.
- **A new Spring Boot project from scratch:** clone this repo and run `./new-project.sh my-app --pipeline`.
- **Your teammates** get the same plugins automatically: the choice is saved in the repo's `.claude/settings.json`.

</details>

---

## 1. Plan the language

<img src="docs/assets/step-1.png" width="720" alt="Step 1 of 9: plan the language">

**Agree what things are called before any code exists.** One word per concept, used everywhere: in code, tests, the UI
and tickets. Most rework starts with two people meaning different things by the same word.

| | |
|---|---|
| **You&nbsp;type** | `/pipeline:grill-with-docs` followed by the idea in a sentence |
| **Claude** | reads the code, then asks questions in rounds, each with its recommended answer. It tests every term against awkward scenarios, and writes things down the moment they're settled |
| **You** | answer, or say "yes" to accept a recommendation. You approve every term |
| **You&nbsp;get** | `GLOSSARY.md`: each term, what it means, and the words to *avoid*. Plus a short ADR in `docs/adr/` for any decision that is hard to reverse, surprising without context, and a real trade-off |
| **Done&nbsp;when** | you'd describe the feature in the same words the code will use, and no question is left open |

> 📚 **In the example:** is it a *reservation*, a *hold* or a *booking*? You settle on **Reservation** for the member's
> request (*avoid*: hold, booking) and **set aside** for a copy waiting on the shelf. "A member reserves, a copy is set
> aside, they don't collect it in 7 days: what happens?" becomes one ADR: **the copy passes to the next reservation in
> the queue.**

<details>
<summary><b>Tips and variations</b></summary>

- **The code already uses other words?** The rename lands as its own small PR *before* the feature.
- **Too much fog for one session?** Say "let's turn this into a map". `/wayfinder` creates a map issue with decision
  tickets: grilling, research (runs in the background), prototype (throwaway variants on a branch), and task. You work
  one ticket per session until no fog is left.
- **Don't let the agent own the glossary.** It proposes; you decide.

</details>

---

## 2. Event Storming

<img src="docs/assets/step-2.png" width="720" alt="Step 2 of 9: Event Storming">

**For event-driven work, map what happens over time before designing code.** That means several actors, things that
happen later, and background reactions. It pays off there, and only there. A form that saves a record doesn't need it.

| | |
|---|---|
| **You&nbsp;type** | nothing new. When the domain is event-driven, the `event-storming` skill joins the step 1 session |
| **Claude** | walks three levels with you. The **big picture**: the timeline of events and the hotspots. The **process**: command → event → policy → next command. The **design**: one card per command, each with Given/When/Then specs. A fresh subagent then checks the whole model for contradictions |
| **You** | correct the timeline, resolve hotspots, and approve the cards |
| **You&nbsp;get** | `docs/eventstorming/01–04`: the board, the processes, the command cards and their specs. The specs become tests in step 3 |
| **Done&nbsp;when** | the consistency check comes back clean |

> 📚 **In the example:** *Reserve title* → **ReservationPlaced**. *Copy returned* → policy "set it aside for the next
> reservation" → **CopySetAside** → policy "notify the member". After 7 days uncollected, the copy goes to the next
> reservation in the queue.

### Then, for every feature: spec and tickets

Event-driven or not, the plan becomes small tickets before any code is written.

| | |
|---|---|
| **You&nbsp;type** | `/pipeline:to-spec`, then `/pipeline:to-tickets` |
| **Claude** | writes a **spec issue** from the conversation (user stories, decisions, out of scope), and agrees with you **where to test**. Then it cuts the spec into thin vertical slices with blocking links: a prefactor first if the code needs reshaping, then a tracer bullet through every layer, then tickets that can run in parallel |
| **You&nbsp;get** | GitHub issues, ready for `/implement` |
| **Done&nbsp;when** | you've approved the seams and the size of each ticket |

> 📚 **In the example:** #41 pulls the queue logic out of the loan service (prefactor). #42 is the tracer bullet:
> *Reserve title* → **ReservationPlaced** → "My reservations" shows it. #43–#45 can then run in parallel.

---

## 3. Test-first build with container tests

<img src="docs/assets/step-3.png" width="720" alt="Step 3 of 9: test-first build with container tests">

**Every behaviour starts as a failing test.** The tests run against the real database and services in containers, so
green means it works rather than that a mock agreed.

| | |
|---|---|
| **You&nbsp;type** | `/pipeline:implement #42` (add a mode to change it for this ticket: `/implement #42 deliver`) |
| **Claude** | restates the ticket, and a fresh agent that wasn't in the planning reads it cold: what it thinks the ticket asks, and the decisions the ticket leaves open. Then Claude proposes the seams to test at and shows a one-screen **design card**: a sketch, each part and its job, and the decisions that are yours. Once you agree it, Claude builds one vertical slice at a time: **red, then green**. Tests go through public interfaces with Testcontainers, and mocks sit only at the system's edges. It finishes with lint and the full verify |
| **You** | settle the open decisions (the answers go on the ticket), agree the seams, and agree or change the design card. What else you do depends on the mode (below) |
| **You&nbsp;get** | a branch `ticket/42-…` whose tests went red first and then green, with the evidence kept for the PR |
| **Done&nbsp;when** | the acceptance criteria pass at the agreed seams, and the full verify is green |

<img src="docs/assets/modes.png" width="100%" alt="Three build modes: learn, build-with-me, deliver">

- **learn:** you write the code. Claude gives hints, smallest first, and its reviews teach.
- **build-with-me:** Claude first suggests which blocks you write yourself: the ideas new to you, such as a prompt, a
  tool description or an eval case. Then it writes the others, one block of at most about 60 lines at a time, and asks
  you one question about each. You reply
  **OK**, **CHANGE** (say what), **MINE** (you write it, and it's reviewed in teaching mode) or **WHY** (the mentor
  explains).
- **deliver:** a fresh implementer builds the whole ticket in its own worktree.

> 📚 **In the example (build-with-me):** block 1 is the `Reservation` decider and its first Given/When/Then test, red
> then green. The question: *"two members reserve the last title at the same moment: what does the second one see?"*
> Your answer is checked against the code, and you reply **OK**.

---

## 4. A small PR

<img src="docs/assets/step-4.png" width="720" alt="Step 4 of 9: a small PR">

**One ticket, one PR, one idea.** A small PR gets a real review; a big one gets skimmed.

| | |
|---|---|
| **You&nbsp;type** | nothing: `/implement` does it |
| **Claude** | counts the changed lines against the budget (about 400; lockfiles, generated code and snapshots don't count). Over budget, it proposes a split before anything is opened. It writes the PR body, then opens the PR after step 5 |
| **You&nbsp;get** | a PR whose body has three parts. **Summary:** the change as pseudo-code. **Evidence:** which test failed before and passes now. **Merge danger:** whether it's a one-way or two-way door, and how big the blast radius is |
| **Done&nbsp;when** | the PR is open, under budget, with the ticket linked |

> 📚 **In the example:**
>
> ```markdown
> ## Summary
> reserveTitle(member, title)
>   if a copy is on the shelf → refuse "Borrow it instead"
>   if member already reserved this title → refuse
>   append ReservationPlaced, position = queue length + 1
> ## Evidence
> Before: ReservationTest > places a reservation when no copy is free: failed (no such command)
> After:  passes; 14 tests, Postgres in Testcontainers
> ## Merge danger
> Door: two-way (a new table, no data changed) · Blast radius: small
> ```

<details>
<summary><b>Tips and variations</b></summary>

- **Over budget anyway?** CI labels the PR `size/large` and asks for a reason. It never blocks.
- **Reshaping code first?** That's its own PR, merged before the behaviour change.
- **A wide refactor** goes expand → migrate in batches → contract, one PR each.

</details>

---

## 5. Two reviewer agents

<img src="docs/assets/step-5.png" width="720" alt="Step 5 of 9: two reviewer agents">

**Two reviewers who know different things.** One knows the project and checks it against what you wrote down. The other
knows nothing about the project and checks the code against published practice. In blind-graded tests, each caught
defects the other missed.

| | |
|---|---|
| **You&nbsp;type** | nothing: `/implement` runs them in parallel before the PR opens |
| **Claude** | first sizes the review by the change's merge danger (the table below). Each reviewer runs on the model and effort the stack card's "Review models" names, chosen once at setup, so no ticket stops to ask. In a full review, **`code-reviewer`** runs twice. On **standards**, it checks `CODING_STANDARDS.md`, the pack's checklist, the glossary's *avoid* words and a code-smell baseline. On **spec**, it checks the ticket, spec and event model for anything missing, extra or wrong. **`blind-reviewer`** sees only the code. **`security-reviewer`** (**`spring-security-reviewer`** in a Spring project) and **`deploy-reviewer`** join when the change touches their area. Claude then confirms each must-fix in the code, a fresh implementer fixes the confirmed ones, and the reviewers read the fixes once more, and only once. A bug in code the PR didn't touch becomes a proposed follow-up ticket instead. So does a finding that asks for more than the ticket did, unless the harm would be live the day the PR merges |
| **You&nbsp;get** | a PR you see only after its confirmed must-fix findings are fixed, plus a list of **judgement calls** left for you, including any finding Claude contested and why. The same comment ends with a [time-and-usage table](#reference): what this ticket took |
| **Done&nbsp;when** | the confirmed must-fix findings are fixed (and re-reviewed once, in a full review), and anything still open is on your list |

**The review is sized by the risk,** so the reviewers' time and yours go where a mistake would hurt. Two questions
decide it. Can the merge be undone cleanly (a **two-way door**), or not (a **one-way door**: data loss, a sent message,
a published contract, a destructive migration, an exposed secret)? And how much breaks if it's wrong (the **blast
radius**)?

| The change is… | Automated review |
|---|---|
| a two-way door with a small blast radius, built in `deliver` | **light:** `code-reviewer` on standards and on spec, and one round |
| a one-way door, or has a large blast radius | **full:** every reviewer above whose area the change touches, and one re-review of the fixes |
| a change to the checks themselves: `.github/workflows/`, or the hooks and settings in `.claude/` | full |
| built in `learn` or `build-with-me`: code you chose to write, or to follow block by block | full |

Say "full review" or "light review" to choose yourself. [Step 6](#6-your-review) sizes your own review the same way.

> 📚 **In the example:** the ticket was built in build-with-me, so the review is full. `code-reviewer` (standards)
> flags `HoldQueue`, because "hold" is on the glossary's avoid list, so it becomes `ReservationQueue`. `blind-reviewer`
> finds that two simultaneous reservations can both get position 1; the fix adds a unique constraint and a test. One
> judgement call goes to you: show queue positions to members, or not?

---

## 6. Your review

<img src="docs/assets/step-6.png" width="720" alt="Step 6 of 9: your review">

**You understand the change before it ships.** Claude asks you questions about the change and checks your answers
against the code. The depth depends on the risk, and on whether it's code you chose to follow closely.

| | |
|---|---|
| **You&nbsp;type** | `/pipeline:human-review #57` |
| **Claude** | first walks you through the change in plain words: what each changed file does, what the tests prove, and the few critical lines with a short snippet of each. It then asks **questions**. *Explain* this part. *Predict* what happens if… (it then runs the test to check your answer). What's the *impact* on…? How would you *roll it back*? What would an *incident* look like? In a full review it then **breaks** up to three of the critical lines, one at a time, runs the tests so you see whether one goes red, and restores each line |
| **You** | answer, and decide each judgement call: fix now, a follow-up ticket of its own, or accept |
| **You&nbsp;get** | a **review record** posted on the PR, naming the exact commit you reviewed, with the review's own time and usage at the end. The `human-review` check turns green |
| **Done&nbsp;when** | every question is checked and every judgement call decided |

| The PR is… | Review |
|---|---|
| a one-way door (data loss, a sent message, a published contract, a destructive migration) or has a large blast radius | full: the walkthrough, an impact report, 5–8 questions and the break-it check |
| a change to the checks themselves: `.github/workflows/`, or the hooks and settings in `.claude/` | full: green checks can't vouch for a PR that changes them |
| built in `learn` or `build-with-me`: code you wrote, or followed block by block | full |
| a two-way door with a small blast radius, built in `deliver` (or a tiny change you opened yourself) | quick: the walkthrough, a check of the evidence, 2 questions |

> 📚 **In the example:** #57 was built in build-with-me, so the review is full. One of its questions is a *Predict*:
> "two members reserve the last copy at once: what does the second one get?" You say "position 2". Claude runs the
> concurrency test, and it agrees.

**A new commit needs a new record:** the check goes red again until you review the latest commit.

---

## 7. You merge

<img src="docs/assets/step-7.png" width="720" alt="Step 7 of 9: you merge">

**A person decides what reaches `main`.** That's the whole point of the flow, so it's enforced rather than just
requested.

| | |
|---|---|
| **You&nbsp;type** | press **Merge** on GitHub (or `gh pr merge` in your own terminal) |
| **Claude** | can't. The `pipeline` plugin's **merge guard** blocks merges, pushes to `main` or `master`, force pushes, changes to branch protection, commits that skip the git hooks, and commands that throw work or data away. If Claude tries, it's told to ask you instead |
| **You&nbsp;get** | the change on `main`, which starts step 8 |
| **Done&nbsp;when** | merged |

The ruleset from step 0 adds GitHub's own check on top: no merge without a current review record and green CI.

---

## 8. GitHub Actions

<img src="docs/assets/step-8.png" width="720" alt="Step 8 of 9: GitHub Actions">

**Machines do the repeatable part.** You never run a deploy by hand, and secrets never pass through Claude.

| | |
|---|---|
| **You&nbsp;type** | nothing |
| **CI** | **on every PR:** `ci.yml` runs lint and the full verify with container tests; `pr-size` labels big PRs; `human-review` checks for a current record. **On merge:** `deploy.yml` builds **one image per commit**, tags it with the commit SHA, and pushes it to GitHub's registry (GHCR) |
| **You&nbsp;get** | a tested image for exactly the commit you merged |
| **Done&nbsp;when** | the image is pushed, and step 9 starts |

Secrets live in GitHub Environments. The deploy setup in step 9 walks you through adding them in your own terminal.

---

## 9. Kubernetes

<img src="docs/assets/step-9.png" width="720" alt="Step 9 of 9: Kubernetes">

**Staging first, then production after your approval.** Every release follows the same steps, and a failed release
undoes itself.

| | |
|---|---|
| **You&nbsp;type** | nothing per release; approve the `production` environment in GitHub when asked |
| **CI** | applies the **staging** overlay (Kustomize) and waits for the rollout. It undoes the rollout if that fails, then runs the smoke e2e tests against staging. After your approval, it does the same for **production**, where it runs only smoke tests that don't create data (tests not tagged `@writes`) and undoes the rollout if they fail |
| **You&nbsp;get** | the change live, with the old version kept serving until the new one is ready |
| **Done&nbsp;when** | the production rollout is complete and its smoke test is green |

> 📚 **In the example:** the merge of #57 reaches staging in a few minutes and the smoke test reserves a title. You
> approve, and members can reserve titles in production.

**The first time:** run `/pipeline:deploy` once, before the first release.
- **No cluster chosen yet?** It suggests a research ticket, "Pick the Kubernetes host", which weighs cost, ingress and
  TLS, how CI signs in, and where the database lives.
- **Otherwise it writes the files:** the `Dockerfile`, `k8s/base`, `k8s/overlays/{staging,prod}` and
  `.github/workflows/deploy.yml`. It renders the overlays, has `deploy-reviewer` check them, and opens a PR.
- **Then a `wizard` script** walks you through the rest in your own terminal: the namespaces, the cluster credentials,
  image pulls, the production approval, app secrets, and DNS and TLS.

<details>
<summary><b>Rollback, database changes and how the templates are proved</b></summary>

- **Rollback** is automatic when a rollout or the production smoke test fails. By hand, run `kubectl rollout undo`, or
  re-run the deploy of the last good commit (`gh run rerun <run-id>`), which redeploys exactly that commit.
- **Database changes** go expand → migrate → contract, so the previous version still runs against the new schema and a
  rollback is always safe.
- **The templates are proved:** both overlays are validated against the Kubernetes 1.33 schemas, and the workflows are
  linted. A throwaway kind cluster checks three things: a rollout completes, a broken release leaves the old pods
  serving, and `rollout undo` restores the release.

</details>

---

## Keep improving

**Never leave the same review comment twice.** After a milestone, or as soon as you notice a repeat, type
`/pipeline:retro`. It reads the session logs and PR comments, and proposes changes:
- a mechanical rule becomes a CI check;
- a judgement call goes into `CODING_STANDARDS.md`;
- the old code that taught the agent the bad habit gets fixed.

You choose which changes to apply.

> 📚 **In the example:** you've twice flagged a test that inserted rows directly instead of going through the API. `/retro`
> turns it into a coding standard and fixes the tests the agent had been copying.

---

## When something goes wrong

| Symptom | Fix |
|---|---|
| `/pipeline:…` isn't in the menu | The plugin isn't enabled in this repo. Run `claude plugin list`, then the two commands in [step 0](#0-set-up-once), then `/reload-plugins` |
| "Blocked by the merge guard" | Working as intended. If you really want that command, run it yourself |
| "Time and usage: not available (…)" | The brackets say why. "jq is not installed": `brew install jq`. "this session has no id" or "no record of this session was found": the step ran outside a normal Claude Code session, or your Claude Code keeps its records somewhere else. The PR is unaffected, and nothing is estimated in its place |
| A planning step can't create sub-issues or blocking links | `gh` is older than 2.94. Upgrade it (`brew upgrade gh`) |
| The `human-review` check stays red | No record names the latest commit. Run `/human-review` again after every new commit |
| The PR got `size/large` | Split it, or reply in the PR with the reason. The label never blocks |
| You disagree with a reviewer | Code smells are judgement calls: accept, defer or reject them in `/human-review`. If it's a standing preference, `/retro` writes it down |
| Wayfinder keeps adding tickets | That's the fog clearing, which is expected. Move tickets you don't want to "Out of scope" |
| A skill didn't load when expected | Name it ("use the tdd skill"). If it keeps happening, `/retro` sharpens the skill's description |

---

## Reference

<details>
<summary><b>What the merge guard blocks</b></summary>

`gh pr merge` and the merge API; pushes to `main` or `master` (including `HEAD:main` and a plain `git push` while on
`main`); force pushes and `+` refspecs; `--delete`, `--mirror`, `--prune` and `:branch` deletions; `git reset --hard`;
`git clean -f`; `git branch -D`; `git checkout .`; `git restore .` (unless only staged); `gh api` writes to rulesets
or branch protection, and the GraphQL mutations that change them. Pushing a feature branch, opening a PR, reading
protection and `/setup-project protect` (which only adds) still work.

Skipping the git hooks: `--no-verify` on any git command, `git commit -n`, and `git -c core.hooksPath=…`.

Deleting files: `rm -r` on `/`, `~`, `$HOME`, `.`, `..`, `*`, the project folder, `.git` or `.github`; `rm` or
`git rm` of a file in `.github/workflows/`. An ordinary `rm -rf target` or `rm -rf "$tmp"/*` still works.

Deleting data: `docker volume rm` and `prune`; `docker compose down -v`; `docker system prune`; `DROP TABLE`,
`DROP DATABASE`, `DROP SCHEMA` and `TRUNCATE` in a command that runs `psql`, `mysql`, `mariadb`, `sqlite3` or
`sqlcmd`; `dropdb`; `redis-cli FLUSHALL` and `FLUSHDB`. `docker compose down` without `-v` still works.

The guard reads shell commands only. It does not see a file emptied with an editing tool, a delete inside a script
it runs, or a cloud or cluster command (`kubectl delete`, `terraform destroy`): the builder's rules forbid those,
and the reviewers and your review are the check.

</details>

<details>
<summary><b>The time-and-usage table</b></summary>

`/implement` ends its PR comment with it, and `/human-review` ends its record with it, so every ticket carries what
it took. A script adds up every reply of the session and of each agent since you typed the command. Claude never
writes the numbers itself.

```markdown
**Time and usage:** 64 min on the clock since /implement was typed, 5 agents.

| Who | Model | Working min | Input | Input from cache | Output |
|---|---|---|---|---|---|
| this session | opus-5-5 | – | 310k | 6.2M | 41k |
| implementer | opus-5-5 | 21 | 420k | 5.9M | 52k |
| code-reviewer ×2 | sonnet-5-5 | 5 | 96k | 720k | 27k |
| blind-reviewer | opus-5-5 | 3 | 72k | 735k | 15k |
| security-reviewer | opus-5-5 | 3 | 62k | 1.0M | 18k |
| **Total** | | 32 | 960k | 14.6M | 153k |
```

- **Input** is text a model read for the first time. **Input from cache** is text it read again, at a fraction of
  the price. **Output** is what it wrote, the dearest kind. The table counts tokens, not money.
- **On the clock** runs from the command to the table, with your own thinking in it. **Working min** is each
  agent's own time.
- The numbers come from Claude Code's records of the session on your machine. If they can't be read, the table is
  one line that says "not available", and nothing is estimated.
- The count an agent reports when it finishes is not used: that is its size at the end, far less than what it
  read on the way.

</details>

<details>
<summary><b>Files the flow creates in your repo</b></summary>

| File | Written by | Read by |
|---|---|---|
| `docs/agents/stack.md` (the stack card) | `/setup-project` | every step and agent |
| `docs/agents/issue-tracker.md`, `docs/agents/domain.md` | `/setup-project` | the planning steps |
| `CODING_STANDARDS.md` | `/setup-project`, `/retro` | `code-reviewer` (standards) |
| `CLAUDE.md` blocks "Agent skills" and "Pipeline" | `/setup-project` | every session (pointers only) |
| `GLOSSARY.md` (or `GLOSSARY-MAP.md` for several contexts), `docs/adr/` | step 1 | everything that names things |
| `docs/eventstorming/01–04` | step 2 | `/to-spec`, `/to-tickets`, the spec review |
| the map, spec and tickets | GitHub Issues | the planning steps and `/implement` |
| `.github/workflows/pr-size.yml`, `human-review.yml`, `ci.yml`, `deploy.yml` | `/setup-project`, `/deploy` | GitHub Actions |
| `k8s/base`, `k8s/overlays/*` | `/deploy` | CI |
| `docs/learning/LESSONS.md`, `PROGRESS.md` | learning projects | `/implement`, the implementer |
| `docs/explorer/` (the page, `TOUR.md`, `FLOWS.md`, `PROGRESS.md`), debugger configs | `/project-explorer` | you, and anyone new to the code |
| `docs/traces/` (one `.trace.json` and one page per question, and a `README.md` that lists them) | `/trace` | you, a reviewer, and anyone debugging that path |

</details>

<details>
<summary><b>Every command in the plugin</b></summary>

| Command | When |
|---|---|
| `/pipeline:setup-project` | once per repo |
| `/pipeline:grill-with-docs` | the start of any non-trivial work |
| `/pipeline:wayfinder` | work bigger than one session |
| `/pipeline:to-spec`, `/pipeline:to-tickets` | after the plan is agreed |
| `/pipeline:implement <ticket> [mode]` | per ticket |
| `/pipeline:human-review <PR>` | per PR |
| `/pipeline:deploy` | once, before the first release |
| `/pipeline:retro` | after a milestone, or a repeated comment |
| `/pipeline:next` | any time: which step you're on, and the one command to type next |
| `/pipeline:project-explorer` | first in an existing project, then whenever you need to see how the code works |
| `/pipeline:trace <question, ticket or PR>` | when one request is the question: why it goes wrong, how it works, or what path a change sits on |

Skills the steps load by themselves: `event-storming`, `tdd`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`,
`pr`, `research`, `prototype`, `wizard`. The slash menu finds every command as you type its short name.

</details>

Everything that isn't part of the flow, such as the Spring pack, the add-ons, the learning kit and how each agent works,
is in **[GUIDE.md](GUIDE.md)**.
