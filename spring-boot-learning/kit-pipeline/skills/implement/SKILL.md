---
name: implement
description: "Build one ticket, the ready tickets of a spec, or the next slice of a small project's scope page, into a reviewed pull request: a one-screen design card the human agrees before any code, then test-first in the project's build mode (learn, build-with-me or deliver), automated checks, a review sized by the merge danger, fixes, a run trace of the change and a PR body. With the argument whole, it builds nothing: a fresh reviewer who knows nothing about the project reads all of it. Never merges."
disable-model-invocation: true
---

Turn a ticket into a pull request a human can review in minutes. The implementer makes it work; fresh reviewers make it
good; the human decides. Run this in the main session: it starts the subagents, and a subagent can't start others.

Agents named here are the pipeline plugin's (`pipeline:implementer`, `pipeline:code-reviewer`, and so on). Arguments:
a ticket or spec reference, or `scope` for a small project (see "A slice of the scope page"), and optionally a mode
(`learn`, `build-with-me`, `deliver`) that overrides the stack card. Or `whole`: do only "The whole read", below.
The human can also name a reviewer's model for this one review ("code-reviewer on session", "blind-reviewer on sonnet,
high"); step 4 uses it.

**One ticket, one session.** If this conversation already holds other work (planning, another ticket, a review), say
so in one line before step 1 and suggest `/clear`, then the same command again. Nothing is lost: everything this
skill needs is on GitHub and in the repo. An old conversation is re-read on every turn and fills the context sooner.
Carry on if the human says so.

## 1. Load the work

1. Read `docs/agents/stack.md` (commands, mode, PR budget) and fetch the ticket with the commands in
   `docs/agents/issue-tracker.md`. State the ticket's title. An ambiguous reference: ask.
2. **A spec instead of a ticket:** list its tickets and their blocking links, and find the **frontier** (open tickets
   whose blockers are all closed). In deliver mode, run steps 2–8 for every frontier ticket in parallel, each with its
   own implementer, worktree and PR. In the other modes, ask which frontier ticket comes first and work one at a time.
   A blocked ticket waits until its blockers' PRs merge; run `/implement <spec>` again then.
3. **Read it cold:** for each ticket you'll build, start a `general-purpose` subagent, which has none of this
   conversation, and give it only the ticket and spec references and `docs/agents/issue-tracker.md`. It reads those and
   the code, then reports:
   - in its own words, what the ticket asks for, and how the code works today according to the spec (2–5 sentences
     each);
   - each decision the ticket leaves to the implementer: a name, a data shape, an edge case, a library;
   - each claim about today's code that the code contradicts, with `file:line`;
   - each piece of work that a comment on the ticket adds beyond its acceptance criteria, such as a follow-up from an
     earlier review.

   Show the human the paraphrase, to compare with what they meant, and settle each open decision with them. Work
   beyond the acceptance criteria stays out, as a ticket of its own, unless the human takes it in. Post the answers as
   one comment on the ticket, where an implementer will read them. Skip this step when the human calls the ticket
   tiny.
4. **Seams:** take the testing seams from the ticket or its spec. If none are written, propose them (the public
   interface, and what each seam catches and misses) and get them confirmed. The `tdd` skill tests only at agreed seams.

5. **The design card**, in `deliver` and `build-with-me`, before any code is written. The ticket or the scope page
   says what to build. Nothing so far says how the code will be shaped, and whoever writes the first file decides
   that for every file after it. Read the code the work will touch, then draft one screen:
   - **The point**, in one sentence: what this change adds and where it sits.
   - **A sketch** of at most 12 lines: the path a request takes through the parts, top to bottom, with each new part
     marked `new`.
   - **The parts**, a table of at most eight rows: the part, whether it is new, changed or as is, its job in plain
     words, and who calls it. A part is a class, a module, a file or a table, named as the code will name it.
   - **Yours to decide**, at most five: the choices later work will build on. Where a rule lives, which part owns a
     piece of state, the shape of the interface between two parts, a library. One line each, with your pick and what
     it costs. A name, a format or anything easy to change later is not a decision: leave it out.

   Show the card and wait. The human answers each decision and may change the sketch or the parts. Nothing is built
   until they say the card is agreed. With several tickets or slices to build in parallel, agree every card before
   any implementer starts. Keep the agreed card: the implementer builds to it (step 2) and the trace opens with it
   (step 7). Post the answers with the cold read's, on the ticket; in a small project add each one to "Decided" on
   the scope page in this PR. Skip the card when the human calls the work tiny or says "no card" with the command,
   and in `learn`, where the design is the learner's to make.

Done when the title, the mode, the seams and the base branch are stated and agreed, the ticket's open decisions are
settled, and the design card is agreed.

## A slice of the scope page

In a project whose stack card says the size is `small`, the work is a slice of `docs/scope.md`, not a ticket. The
argument is `scope`, with a slice number to pick one. Steps 1 to 8 apply with these differences:

- **Load (step 1).** Read the scope page on the base branch. A slice is done when its box is ticked there. It is
  ready when it isn't done, every slice it comes `after` is done, and no `slice/<n>-` branch or open pull request
  exists for it. Build the first ready slice. In deliver mode, build every ready slice in parallel, each with its own
  implementer, worktree and PR. With none ready, say which pull request the next slice waits on, and stop.
- **No cold read.** The human read and agreed the scope page, and "Decided" holds their answers. If the slice still
  leaves open something that changes behaviour, ask once and add the answer to "Decided" in this PR. The design card
  still comes before the code: the scope page says what a slice does, never how the code is shaped.
- **Seams.** The tests the slice's rows name under "Proved by". Confirm them only if a row names none.
- **Build (step 2).** The branch is `slice/<n>-<slug>`. Give the implementer the scope page and the slice number. It
  builds what the slice's rows say and nothing else, and ticks the slice's box on its branch.
- **Review (step 4).** Give the spec axis the scope page and the slice number in place of a ticket.
- **Beyond the scope (step 5).** A finding whose fix needs behaviour with no row becomes a proposed line under "Not
  built", not a follow-up ticket. The human moves it into a slice if they want it.
- **Over budget (step 6).** Propose a split on the scope page: the second half becomes a new slice with the next free
  number, `after` this one.
- **The PR (step 7).** The body ends with `Slice <n> of docs/scope.md` in place of `Closes #<ticket>`.
- **Stop (step 8).** Name `/pipeline:next` too: it shows the budget, the time used and the slices still open.

## The whole read

With the argument `whole`. Every other review reads one change, and a file that gains 60 lines in each of five changes
looks fine in all five. This one reads the finished project the way a stranger will: a new colleague, or whoever the
work is handed to. Run it when the last slice or ticket has merged and before the work is handed over.

1. **Where.** The base branch, up to date with GitHub and with no uncommitted changes to tracked files. Otherwise say
   what is in the way and stop.
2. **Who.** One fresh `blind-reviewer`, on the model the stack card gives it (step 4). Give it this scope and nothing
   else: "the whole repository at `<short sha>`". Don't say what the project is for, what earlier reviews found or
   what anyone is worried about: a reviewer told where to look stops being a stranger.
3. **Show the report**, then sort it by the rules of step 5. Check each structure finding too: open the file and list
   the jobs it does.
4. **The human decides each one:** fix, or leave and say why. Fixes aren't made here. They become a new slice on the
   scope page with the next free number, or tickets, and are built as usual. A fix to the structure changes no
   behaviour: the existing tests pass without being edited, apart from import paths.
5. **After the fixes merge, run this again:** a new reviewer, told nothing about the first one. When the human wants
   nothing more fixed, a small project records it on the scope page, `- **Whole read:** <short sha>, <date>`, with the
   notes or in a tiny PR of its own. `/pipeline:next` asks for the whole read until that line is there.

## 2. Build, in the chosen mode

- **learn:** call the Skill tool with `learning-loop` for this ticket. The learner writes the code. Claude teaches,
  hints and answers through `mentor`, and writes no production code unless the learner asks for one example.
- **build-with-me:** work in blocks of one idea and at most ~60 changed lines, in the order of the card's sketch.
  First list the blocks and suggest
  which ones the human writes: the ideas new to them and the parts they'd have to explain to someone else, such as a
  prompt, a tool description, an eval case or a core rule. The plumbing goes to the implementer, and the human changes
  the split as they like. A block the human takes goes straight to **MINE** below. For each other block:
  1. The `implementer` writes the block.
  2. Show the diff and ask one or two questions about it (explain, predict, failure case, spot the risk, or how it
     compares with a stack the human knows). Check the answer against the code.
  3. Wait for the human's word:
     - **OK** → next block.
     - **CHANGE** → revise the block.
     - **MINE** → the human writes the block, and `code-reviewer` reviews it in teaching mode.
     - **WHY** → `mentor` explains.

  Record a wrong answer in `docs/learning/LESSONS.md` when the project has one. Never start the next block without OK.
- **deliver:** start a fresh `implementer` in its own worktree, on a branch `ticket/<number>-<slug>` from the base
  branch. Give it pointers, not copies: the ticket, the spec, the stack card, the agreed seams. Give it the agreed
  design card in full, because it is not in the repository yet. It builds test-first
  with `tdd`, runs the narrow checks often and the full verify once at the end, and commits to its branch.

**Building to the card,** in both modes: the implementer builds the parts the card names, with the jobs it gives them.
Where the code shows the card is wrong, it builds what is right and reports each difference with its reason. An
answer the human gave on the card is not the implementer's to change: when one can't be kept, it stops and that
comes back to the human.

Done when the ticket's acceptance criteria pass at the agreed seams and the full verify (container tests included) is
green.

## 3. Automated checks

Run the stack card's lint and full verify on the branch. Fix red before any review: reviewers read finished work.

## 4. Automated review

**Size the review first.** Judge the change's merge danger from the diff, and state it in one line with the reason:

- **Door:** two-way if the merge can be walked back cleanly. One-way if it can't: data loss, a sent message, a
  published contract, a destructive migration, an exposed secret.
- **Blast radius:** how much breaks if the change is wrong, and for whom. It's small when a fault would show at once
  and reach no real users, data, money or access.

| Review | When | Who runs |
|---|---|---|
| **Light** | a two-way door with a small blast radius, built in `deliver`, that doesn't change the checks themselves (`.github/workflows/`, or the hooks and settings in `.claude/`) | `code-reviewer` on both axes, and nobody else |
| **Full** | everything else: a one-way door, a large blast radius, a change to the checks, or code built in `learn` or `build-with-me` | every row below whose "Runs when" applies |

Code built in `learn` or `build-with-me` is the code the human chose to write or to follow block by block, so it gets
the full review whatever its danger. The human can ask for the other review on any ticket ("full review", "light
review"); say which one ran and who chose it.

**Each reviewer's model.** Read "Review models" in the stack card. A reviewer set to `session`, or a card with no
such section, means: start it with no model or effort of your own, so it runs on this session's. For any other
setting, start that reviewer with exactly that model and that effort as parameters of the start (`sonnet, high` →
model `sonnet`, effort `high`), in the first round and the second. Always pass both: a session's effort doesn't
reach a reviewer on another model. A setting the human named for this review wins over the card and changes nothing
in it. Never stop to ask: the card was answered at setup. Before the reviewers start, say in one line what each
runs on and how to change it, for example: "Reviewers: `code-reviewer` on Sonnet at high effort, the others on this
session's model (stack card, "Review models": edit it, or run `/pipeline:setup-project review-models`)". With no
section in the card, the line says every reviewer is on this session's model and that the same command sets it up.
The setting covers this automated review only; a `MINE` block's teaching review stays on the session's model.

Start the reviewers in parallel, each in a fresh context, and give each only what its brief says:

| Reviewer | Give it | Runs when |
|---|---|---|
| `code-reviewer`, axis **standards** | the diff command (`git diff <base>...HEAD`), the mode | always |
| `code-reviewer`, axis **spec** | the diff command, the ticket and spec references, the event model if the project has `docs/eventstorming/` | always |
| `blind-reviewer` | the scope only (the diff range); never a description of the feature | a full review |
| `spring-security-reviewer` when the stack card's pack is `spring`, otherwise `security-reviewer` | the diff command | a full review whose diff touches input handling, authentication, secrets or model calls |
| `deploy-reviewer` | the changed build and deploy files | a full review whose diff touches a Dockerfile, compose, CI or Kubernetes files |

Keep the reports separate; never merge them into one ranking. A reviewer that fails or returns no report hasn't
reviewed: start it once more, and if it fails again, report it as **not run**, never as clean.

## 5. Fix

Sort the findings first. You hold the ticket, the spec and the seams; the fixer won't.

- **Confirm** each must-fix against the code, with a test that fails or the path traced from an input to the wrong
  result. Only confirmed findings get fixed.
- **Contest** a finding the code shows is wrong, and cite the `file:line` that shows it. "It's intended" isn't
  evidence, and neither is having written the code: if the code alone doesn't show why it's fine, it's a judgement
  call.
- **Structure:** a finding that a file or function does too many jobs, or that code or styles sit in the wrong place,
  can't be contested with a plan, spec, ticket or design card that names files or says how many there are. Each was
  written before the code existed. Fix it here when the split stays within this change's files, and add it to the
  differences from the card. Otherwise it goes to the human
  as a judgement call, with the plan's line quoted as the thing to change.
- **A weakened check** (an assertion removed or loosened, a test deleted or switched off, a lint rule silenced, a
  limit lowered, a CI step removed or allowed to fail) needs no further proof: the diff shows it. It can't be
  contested with "the test was wrong". Unless the ticket asks for that change in words, put the check back and fix
  the code; if the check really is wrong, that goes to the human as a judgement call, with the check still in place.
- **Pre-existing:** a finding on lines this diff didn't change becomes a proposed follow-up ticket, not part of this
  PR, unless the change makes it reachable or worse.
- **Beyond the ticket:** a finding whose fix would add behaviour the ticket doesn't ask for (a new rule, a stricter
  check, a guard for a case the ticket never names) becomes a proposed follow-up ticket too. Fix here what shows the
  change fails the ticket or breaks a written rule. When the finding is about behaviour that is itself beyond the
  ticket, don't harden it here: take that behaviour out of this PR, and the follow-up carries it. The one exception is
  a harm that's live the day this merges, such as a hole someone can reach or data that can be lost: fix that here.

Then fix:

- **deliver and build-with-me:** a fresh `implementer` fixes the confirmed must-fix findings, plus the should-fix ones
  it can fix within the ticket, then reruns the full verify. Each fix covers every place the same mistake appears, not
  only the line cited. A fix that turns out to need behaviour the ticket doesn't ask for isn't made: it comes back as
  a proposed follow-up. In build-with-me, each fix is a block like any other.
- **learn:** the findings go to the learner, who fixes them.

Then, in a full review, review once more, and only once: each reviewer whose findings were fixed reads only the
commits made since its first review. Whatever is still open after that goes to the human, with no third round. A
light review has no second round: the full verify checks the fixes.

**Nothing is left for "the next ticket".** The next session doesn't read this PR. A finding worth doing later is a
proposed follow-up ticket, named as blocking the work it must come before. In a small project it is a proposed slice
that the other one comes `after`.

Collect the **judgement calls** into one list for the human: smells, trade-offs, anything a reviewer marked as a matter
of taste, contested findings with their evidence, and the proposed follow-up tickets. Done when the confirmed must-fix
findings are fixed, a full review has had its second round, whatever is still open is on the list, and the verify is
green.

## 6. Keep the PR small

Count the changed lines against the stack card's budget, leaving out lockfiles, generated code, snapshots and
`docs/traces/`. Over
budget: propose a split before opening anything. A prefactor goes in its own PR, and the rest goes into new tickets
through `/to-tickets`.

## 7. Open the pull request

1. **The trace**, in `deliver` and `build-with-me`: it is the record on the base branch of what went in, and it
   opens with the design card and what was built differently. In `learn` the learner wrote the code, and a trace is
   written only when they ask. Write it
   now, after the fixes, so it shows the code that will be reviewed. Start a fresh `general-purpose` subagent and give
   it:
   - the path of the checkout the branch is in (the implementer's worktree in deliver mode), to work in, and the
     base branch;
   - `${CLAUDE_SKILL_DIR}/../trace/SKILL.md`, to follow its steps 2 to 7 for a `change` trace of this branch, with
     three differences: the diff is `git diff <base>...HEAD`, not `gh pr diff`; the id is the branch name with `/`
     as `-` (`ticket-42-renew`), and `change.what` is the ticket's or slice's title; and step 6's question is not
     asked;
   - the tests at the agreed seams, to choose the `run` command from;
   - the agreed design card, and every difference the implementer and the fixes reported, for the trace's `design`
     (`${CLAUDE_SKILL_DIR}/../trace/reference/trace-format.md`, "The design card"). It checks each part and each
     decision against the diff and adds any difference nobody reported. With no card, it writes no `design`;
   - when the stack card's "Traces" line says `local`: the main checkout's `docs/traces/`. It copies the
     `*.trace.json` files from there into the worktree's `docs/traces/` before it starts, so it can link to them.

   It builds its own file with `--run` and reports the trace's path, how the run went, how many steps have lines
   of their own and how many are links, and what was built differently from the card. A failed run stops here: a
   wrong command is corrected; code that fails is a confirmed must-fix, back to step 5. Then, when traces are `committed`, it commits `docs/traces/<id>.trace.json`,
   `<id>.md` and `README.md` to the branch. When they are `local`, you copy those three files from the worktree into
   the main checkout's `docs/traces/`. In build-with-me the branch is already in the main checkout, and nothing is
   copied either way.
2. Call the Skill tool with `pr` to write the body: summary as a picture, evidence before and after, merge danger.
   Add one line for the trace: `Trace: docs/traces/<id>.md · run passed at <sha>`, with "(local, not in the
   repository)" when traces are local. Under it, when there was a card: `Design card: built as agreed`, or
   `Design card: built differently in <n> places` followed by those lines, copied from the trace.
3. For evidence, show the test that failed before the change and passes after it. For a visible change, have
   `e2e-tester` take a screenshot of the running app with the Playwright MCP.
4. Push the branch (`git push -u origin <branch>`) and open the PR with `gh pr create`, its body ending in
   `Closes #<ticket>`.
5. Post the judgement calls and a one-line summary per reviewer as a PR comment. Each difference from the design
   card is a judgement call: the human agreed the card, so the human accepts a departure from it or sends it back.
   The comment's first line says how the change was built and reviewed, because `/human-review` sizes itself from it:
   `Built in: <mode> · Automated review: <light | full> (<reason>)`.
   Its last part is the time and usage. Run `bash "${CLAUDE_SKILL_DIR}/usage.sh" implement` just before you post,
   and paste what it prints, unchanged. It adds up every reply of this session and of each agent since the command
   was typed. Never write these numbers yourself, and never use the token count an agent reports when it finishes:
   that is its size at the end, not what it used. If the script says "not available", paste that one line.

## 8. Stop

Report the PR link, the trace's path and how its run went, what was built differently from the design card, the
reviewer summaries, the judgement calls, the
time-and-usage table as it was posted, and the next step: `/human-review <PR>`, in a fresh session (`/clear` first). The human merges; this skill never does, and the merge guard blocks it anyway.
