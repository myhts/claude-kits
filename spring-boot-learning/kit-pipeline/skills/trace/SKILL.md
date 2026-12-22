---
name: trace
description: "Follow one request through the code to answer one question, a ticket or a pull request: the steps in order, the exact lines, what each line does and what it hands to the next step, and one command that walks the path. Also runs the traces' commands (run) and puts the traces in reading order (tour). Writes docs/traces/ and changes no code."
disable-model-invocation: true
---

Follow one request through the code and write the path down so a person can read it, check it against the code and
debug from it. You write **data**, `docs/traces/<id>.trace.json`. `tools/trace-build.mjs` checks every path and line
in it against the repository and writes the page, `docs/traces/<id>.md`, and the folder's `README.md`.

| In this skill | What |
|---|---|
| `reference/trace-format.md` | the data format and what the tool refuses. **Read it before writing data** |
| `example/docs/traces/` | one complete trace, and the page it becomes |
| `tools/trace-build.mjs` | data → page; `--run` runs each trace's command first. Needs Node 22 or newer; if Node is missing, say so and ask before installing |
| `tools/trace-check.mjs` | which steps of which traces no longer match the code; `--repeats`, which steps an earlier trace already shows |

A trace is trusted because every step in it was **found**: each hop comes from a reference you can point at, each
line number is checked by the tool, and a step says whether it was read in the code or seen on a running system.
Hold to that through every step below.

If this conversation already holds other work, say so in one line and suggest `/clear`, then the same command again.
Carry on if the human says so.

## 1. Take the question

The argument decides the trace's `kind`:

| Argument | Kind | What is traced |
|---|---|---|
| a question about something going wrong ("why does a retry create a second order?") | `bug` | the request that goes wrong |
| any other question ("how does a statement get its status?") | `how` | the request that shows it |
| a ticket (`#12`) | `bug` when it reports wrong behaviour, otherwise `how` | fetch it with the commands in `docs/agents/issue-tracker.md`; trace the request the ticket is about |
| a pull request (`PR 31`) | `change` | read its diff with `gh pr diff`; trace the request that runs through the changed lines, in at most 8 steps of its own |
| `check` | none | run `tools/trace-check.mjs`, report what it lists, and offer to refresh those traces. Stop there |
| `run`, or `run <id>` | none | see [Run](#run). Stop there |
| `tour` | none | see [Tour](#tour). Stop there |
| nothing | ask | list the project's entry points (routes, message consumers, scheduled jobs, commands, pages) beside the traces `docs/traces/README.md` already holds, and ask which to trace. Several chosen: trace them one at a time, each built before the next starts |

Find the entry point the request starts from: an endpoint, a message, a job, a command, a click on a page. Say back
in one line what you will trace and from where: "Tracing `POST /orders` from `OrderController.create` to the order
marked `PAID`, to answer why a retry creates a second order." Ask only when two entry points fit the question
equally.

When `docs/traces/` already has a trace for this question, refresh that one: run `trace-check.mjs`, read again the
steps it lists, and correct the data.

Read `docs/traces/README.md` when it exists: it lists the traces already written, in the order to read them. A step
whose lines one of them already shows becomes a link to that step (step 4).

## 2. Use the project's words

Read what exists of `GLOSSARY.md`, the ADRs for this area, and `docs/agents/stack.md` (the run commands, the build
mode, the protected paths). Name things in the trace as the glossary names them.

When the project has an explorer (`docs/explorer/`), read its data file: reuse its box names for lanes and parts,
and start from any flow that already covers part of this path. On a big repository its `survey.json` says which
service exposes and calls what; use it to choose the files to open.

## 3. Follow the request by reading

Start at the entry point and follow the one request, hop by hop, to the end of what it causes: the response, the
last write, the last message sent.

- **Every hop comes from a reference in the code:** a call, a route, a wiring annotation, a topic or queue name, a
  table name, a URL that one side sends and the other side serves. Record the path and the lines as you find them.
- **Across a process boundary, match the name on both sides:** the URL in the browser's `fetch` and the route that
  serves it; the topic a producer writes and the consumer that subscribes to it.
- **When the hop leaves the repository** (a library, a framework, another service), record whose code it is, what it
  does that matters here, and the nearest line of ours that depends on it. That is an `outside` step.
- **When the next hop has no reference you can point at** (the handler is chosen at run time, the code is generated,
  reflection picks the method), the path is lost there. Record it as `stopped`, with the step it was lost after
  and why. A run in step 6 can find the hop.
- **When nothing in the repository is on the other side** (the endpoint is not written yet, or it lives in another
  repository), search the whole repository for the name both sides would share: the URL, the topic, the table.
  Finding nothing is a result: record `stopped`, with what you searched for in its `why`. When the question needs
  the rest of the path, pick the request up where it comes back into our code and carry on from there.
- **A default nobody wrote down** (a framework's port, a naming convention that wires two things together) is a
  reference too: say in the note that it is the default.
- Read only the files on the path, apart from that search. Leave the stack card's protected paths unopened.
- **Order the steps as the request meets them:** the line that calls before the code it calls.

This step is done when every hop from the entry point to the end has a path and line numbers, or `stopped` says
where the path was lost.

## 4. Keep what answers the question

- **At most 20 steps, and 8 of its own in a `change` trace.** Keep the steps that bear on the question; name what you
  dropped in one line, `leftOut`.
- **Link, don't repeat.** A step whose lines an earlier trace already shows is `same`, a link to that trace's step,
  unless this question needs a note that trace doesn't give. A step with `changed` lines always shows them.
- **Group the steps into parts by who is acting:** "The API accepts the order", "The worker charges the card". Give
  each part the time scale it runs on when the code shows it (milliseconds, seconds, minutes).
- **Mark few steps.** In a `bug` trace, `cause` marks the steps that make it go wrong and `guard` a check on the
  path that should have caught it. In a `how` or `change` trace, mark `key` only when two to four steps carry the
  answer and the rest is plumbing; `together` then says why those. Most steps carry no mark, and a `how` trace may
  carry none.

## 5. Write the data

Write `docs/traces/<id>.trace.json` as `reference/trace-format.md` says. The `id` is a few words from the question,
joined by hyphens. `commit` is `git rev-parse --short HEAD`.

- **`what`:** one plain sentence per step on what happens. A reader who reads only these sentences, top to bottom,
  has the whole path. Add a short `title` when that sentence runs past a line.
- **`where`:** at most 12 lines. A longer block is two steps.
- **`notes`:** one per line that acts on the request, saying what the line does **for this request**: "the
  client's key marks this purchase attempt", where the syntax alone says "reads a header".
- **`passes`:** what this step hands to the next: the values, the message, the row.
- **An `outside` step** says what that code's documentation says it does, and only as much as our code relies on.
- **For the kind:**

  | Kind | Write as well |
  |---|---|
  | `bug` | `together`: the steps that cause it between them, and how · `follow`: one value followed through as a table, with a `note` when the values were worked out by hand · `misses` on each `guard` |
  | `how` | `watch` on each part: a request to send, a log line, a query or a test that shows it, built from commands the project already has (the stack card, its scripts) · `stop` on the steps worth a breakpoint |
  | `change` | `change.what` · `changed` and `before` on each step the pull request touches · `design`, when `/implement` hands over a design card: the card as it was agreed, and in `differs` each place the code departs from it. Check every part and every decision of the card against the diff yourself; the builder's own list is a start, not the answer |

- **`run`:** one command that walks this path, runs on its own and exits: the narrowest test command on the stack
  card, named down to the test that goes through these steps. `shows` says in one sentence what a pass shows. When no
  test walks the path, say so in the reply, leave `run` out, and the page says it names no command. Never write
  `result`, `at` or `on`: the build writes them when it runs the command.
- **`check`:** three to five questions the page answers, each with the steps that answer it.
- **`say`:** two or three sentences, each short enough to say in one breath. Write it when the stack card's build
  mode is `learn` or `build-with-me`, and when the human asked for interview preparation.

Leave `seen` off: every step counts as read until a run shows otherwise.

## 6. Offer a run

When the stack card has run commands, ask once: "Confirm this on a running system?" Without run commands, or on a
no, go to step 7: a trace read from code is complete and says so on the page.

On a yes, follow `${CLAUDE_SKILL_DIR}/../project-explorer/reference/safety.md` for shared resources and captured data. Start the
project the normal way, send the one request locally, and check each part with a log line, a query or a breakpoint.
For each step you **observed**, set `seen: run`; add `data` with what was captured, scrubbed of secrets, tokens,
real names and real identifiers; add `"hit"` to a `stop` whose breakpoint you saw stop. A step you did not observe
stays `read`. Stop everything you started.

## 7. Build and check

From the repository root:

```
node "${CLAUDE_SKILL_DIR}/tools/trace-build.mjs" docs/traces/<id>.trace.json --run
```

`--run` runs the trace's command and records the result. A failed run is a finding, not something to hide: when the
command was wrong (a test name misspelt), correct it and build again; when the code fails it, say so in the reply
with the output the build printed. This skill never changes code to make a run pass.

Fix every error it reports and settle every warning: correct the data, or know why the warning does not apply. When
it says a step's lines changed after the step was written, read those lines again, correct the step, then build
with `--rehash`.

The build rewrites the data file in its own layout and adds a `hash` to each step, so read the file again before
you edit it. When you change a step's `where`, delete that step's `hash`.

Then read `docs/traces/<id>.md` once from the top as its reader would. Correct the data and rebuild when a note
repeats the code instead of explaining it, when a step needs the next one to make sense, or when the answer at the
top is not the answer the steps give.

This step is done when the build prints `0 errors` and that read-through changed nothing.

## 8. Reply

In a few lines:

- the answer;
- the two files to open: `docs/traces/<id>.md`, and `docs/traces/README.md` for every trace in the project;
- how the command's run went, and how many steps were confirmed on a run and how many were read;
- where the trace stopped or what it left out, if anything;
- anything in the code that looks wrong, with its step number. Report it; the human decides what to change;
- where the files stay. When the stack card's `Traces` line says `local`, `docs/traces/` is git-ignored and they
  stay on this machine. Otherwise they are uncommitted, and they go in through a pull request like any small change;
- the next command: `/pipeline:diagnosing-bugs` for a bug nobody has reproduced yet, `/pipeline:to-tickets` for a
  fix, `/pipeline:implement <ticket>` when the ticket exists, `/pipeline:grill-with-docs` when the trace found
  something that is missing and not merely wrong, `/pipeline:trace` with the next question otherwise.

## Run

`/pipeline:trace run` runs every trace's command; `run <id>` runs one. List the commands first, in one short table.
Then, from the repository root:

```
node "${CLAUDE_SKILL_DIR}/tools/trace-build.mjs" docs/traces --run
```

(or `docs/traces/<id>.trace.json --run` for one). A trace whose lines changed under it is not run: the build reports
it, and the reply offers `/pipeline:trace check`. Reply with a table: trace, command, passed or failed, and for a
failure the lines of output the build printed. The pages and `README.md` now show each result on their first line.

## Tour

`/pipeline:trace tour` puts the folder's traces in the order to read them, so that each page after the first shows
only what it adds.

1. **The spine.** Choose the trace to read first: the request most of the others pass through, usually the main
   read of the main screen or endpoint. Set `"spine": true` on it, and remove it from any other. When two fit
   equally, ask in one line.
2. **The repeats.** Build the folder once, then run `node "${CLAUDE_SKILL_DIR}/tools/trace-check.mjs" --repeats`. It
   lists each step whose lines a trace earlier in the order already shows. For each, read both steps. Make the later
   one `same`, a link, unless its notes give this trace's question something the earlier step doesn't. Keep its
   `what`, `passes` and `next`; drop its `where`, `notes`, `stop` and `hash`.
3. **Build** the folder with `trace-build.mjs docs/traces`, fix what it reports, and read the README's order once from
   the top: each trace should make sense after the ones before it.

Reply with the order, how many steps became links, and the pages' total lines before and after (`wc -l
docs/traces/*.md`). Steps whose lines changed under them are not rewritten here: list them and offer
`/pipeline:trace check`.

## What this skill touches

It writes under `docs/traces/` only: the `.trace.json` you write, and the `.md` and `README.md` the tool writes.
The application's code, its tests, the tracker and the project's other docs stay as they are. Ask before adding a
link to `docs/traces/README.md` from the project's own README.
