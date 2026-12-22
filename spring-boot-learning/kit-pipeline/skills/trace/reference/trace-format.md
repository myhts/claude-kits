# Trace format

One trace is one file, `docs/traces/<id>.trace.json`: one request followed through the code to answer one question.
You write this file. `tools/trace-build.mjs` checks it against the repository and writes the reading, `<id>.md`, and
the folder's `README.md` from it. Two complete examples are in `example/docs/traces/`: a `bug` trace,
`retry-second-order.trace.json`, and a `change` trace, `limit-orders-per-customer.trace.json`, that links to it. The
page each becomes is beside it.

Text fields take a little Markdown: `` `code` `` and `**bold**`. Write each one as plain sentences.

## The file

```json
{
  "id": "retry-second-order",
  "question": "Why does a retry create a second order?",
  "kind": "bug",
  "commit": "3f2a9c1",
  "spine": true,
  "run": { "command": "npx vitest run src/orders/retry.test.ts", "shows": "Two `POST /orders` with one key leave two orders" },
  "answer": "A retry carries the same key, but the API makes a new order id for every request. …",
  "path": ["A client sends `POST /orders` …", "…", "…", "…", "…"],
  "lanes": [{ "id": "api", "label": "API" }, { "id": "worker", "label": "Queue and worker" }],
  "parts": [{ "id": "p1", "title": "The API accepts the order", "time": "milliseconds" }],
  "steps": [],
  "together": { "steps": [2, 3, 6], "why": "Step 2 gives the retry a new id, step 3 only compares ids, …" },
  "follow": { "title": "One key, followed", "columns": ["Request", "Key", "Order id"], "rows": [["The first", "`k-1`", "`o-aaa`"]] },
  "check": [["Which line decides that a retry is a new order?", [2]]],
  "leftOut": "Checking the request body and looking up the price. Neither reads the key."
}
```

| Field | Meaning |
|---|---|
| `id` | the file's name without `.trace.json`: lower-case words joined by hyphens |
| `question` | the one question this trace answers. It is the page's title |
| `kind` | `bug`, `how` or `change`. It picks the extra sections ([below](#what-each-kind-adds)) |
| `commit` | the commit the code was read at: `git rev-parse --short HEAD`, or `uncommitted` outside git |
| `run` | [the command that walks this path](#the-run) and, once it has run, how it went |
| `spine` | `true` on the one trace to read first: the request most other traces pass through. The folder's `README.md` lists it first |
| `answer` | the answer, in at most three short sentences. The tool warns past 400 characters |
| `path` | the whole route in five sentences, with no file names. Three to seven are accepted |
| `lanes` | who can act: browser, API, queue, worker, database, outside. Each step names one |
| `parts` | the stretches of the route, in order, named by who is acting. `time` is the scale it runs on (milliseconds, seconds), left out when the code does not show it; `note` is a sentence shown under the part's table; `watch` tells the reader how to see the part on a running system: a request to send, a log line, a query, a test to run, taken from the project's own commands. The page says so when none of it was run |
| `steps` | [the steps](#a-step), at most 20 |
| `together` | the steps that answer the question between them, and one or two sentences on how they combine. A `bug` trace must have it |
| `follow` | one value followed through, as a table: one row per request or per moment, one column per place the value shows up. `note` says where the values came from when nothing was run |
| `check` | three to five questions the page answers. A question can name the steps that answer it: `[question, [steps]]` |
| `say` | two or three sentences, one string each, short enough to say aloud. Written in `learn` and `build-with-me` projects, and when the human asks for it. The tool warns past three, or 500 characters |
| `leftOut` | one line on what the trace leaves out because it does not bear on the question |
| `stopped` | `{ "after": 9, "why": "…" }`: the next hop after step 9 could not be found. `why` says what is missing and what you searched for: "the handler is chosen at run time", or "nothing in this repository serves `/api/orders`: no route or controller matches it". Steps may follow it when the request can be picked up again further on, such as the reply arriving back in the browser. The page says at the top, under that part's table and on the step's card that the path is lost there |
| `change` | `{ "what": "PR 31: return the first order for a key seen before" }`. A `change` trace must have it |
| `design` | in a `change` trace: [the design card](#the-design-card) agreed before the code was written, and where the code differs from it. The page shows it first |

## The run

```json
"run": { "command": "./mvnw -q test -Dtest=OrderRetryTest", "shows": "A retry with the same key gets the first order back",
         "result": "passed", "at": "3f2a9c1", "on": "2026-12-10" }
```

| Field | Meaning |
|---|---|
| `command` | one command that runs on its own, from the repository root, and exits: usually the narrowest test command on the stack card, named down to the test that walks this path. Never one that needs a server started by hand, or that touches anything shared |
| `shows` | one sentence: what a pass shows about the path |
| `result`, `at`, `on` | `passed` or `failed`, the commit it ran at (or `uncommitted`), and the date. **Only `trace-build --run` writes them**: it runs the command and records what happened |

The page's first line says how the last run went, or that the trace was never run, or that it names no command.

## The design card

`/implement` agrees a design card with the human before any code is written, and hands it to whoever writes the
trace. It goes into the data as it was agreed. Only `differs` is written afterwards.

```json
"design": {
  "point": "A limit on orders per customer goes in front of `create`: one new file counts, and the controller only asks it.",
  "sketch": ["POST /orders", "   |", "OrderController.create --asks--> rateLimit.allow (new) --counts in--> Redis"],
  "parts": [{ "name": "`rateLimit.allow`", "state": "new", "job": "Says whether this customer may order now", "calledBy": "`OrderController.create`" }],
  "decided": [["Where is the count kept?", "In Redis, so every API instance sees the same count."]],
  "differs": ["The card had the limit in the stack's settings. It is a constant in `rateLimit.ts`: nothing else reads it yet."]
}
```

| Field | Meaning |
|---|---|
| `point` | one sentence: what the change adds and where it sits |
| `sketch` | the path a request takes through the parts, top to bottom, one string a line. At most 12 lines; keep them under 80 characters |
| `parts` | at most eight. `name` is the part as the code names it: a class, a module, a file, a table. `state` is `new`, `changed` or `as is`. `job` is what it does, in plain words. `calledBy` names who calls it |
| `decided` | at most five `[question, answer]` pairs: the choices the human made on the card |
| `differs` | what was built differently from the card, one sentence each, with the reason. `[]` when it was built as agreed. Check every part and every decision against the diff before writing `[]` |

## A step

```json
{ "n": 2, "part": "p1", "lane": "api",
  "what": "A new order id is made for every request. A retry gets a different one",
  "where": ["src/orders/OrderController.ts", 16, 17],
  "notes": { "16": "The client's key marks this purchase attempt. A retry sends the same key again",
             "17": "Makes a fresh id. Nothing ties it to the key, so the retry's id is new too" },
  "passes": "`key`, `orderId`",
  "mark": "cause",
  "stop": [17, "compare `key` and `orderId` on the first request and on the retry"] }
```

| Field | Meaning |
|---|---|
| `n` | 1, 2, 3 in order. The rest of the page refers to a step by this number |
| `part`, `lane` | ids from `parts` and `lanes`. A part's steps stay together |
| `what` | what happens, in one plain sentence; a second may add what matters about it. It is the step's row in the table |
| `title` | a shorter heading for the card. Without it the card uses the first sentence of `what`; the tool warns when that is over 80 characters |
| `where` | `[path, first line, last line]`, the path relative to the repository root. At most 12 lines. **The code is never stored**: the tool reads those lines from the file |
| `same` | in place of `where`, for a step another trace in the folder already shows: `["retry-second-order", 2]`, that trace's id and step number. The table and the card show one line with a link to it, and no code. The step keeps its own `what`, `passes` and `next`. Link only to a step that shows lines itself, never to another link. Each trace after the first shows only what it adds this way |
| `outside` | in place of `where`, for a step in a library, a framework or another service: `{ "name": "the payment partner's API", "what": "what it does that matters here", "near": [path, line] }`. `near` is the nearest line of ours that depends on it. Say what its documentation says it does, and only as much as our code relies on. The page shows the step as "outside code, not read" until a run confirms it |
| `notes` | line number → what that line does **for this request**. Every line that acts on the request gets one; a bracket or a blank line gets none |
| `passes` | what this step hands to the next: the values, the message, the row. The card shows an arrow to the next step only when there is a `passes` or a `next`. The path is one line: when two things follow from a step, put them in order and name both here |
| `next` | where the request goes from here, when it is not simply the following step: `[5]`, or `[[5, "the card is accepted"], [9, "it is refused"]]` for a branch. `[]` ends the path |
| `mark` | `cause`: in a `bug` trace, a step that makes it go wrong. `key`: in a `how` or `change` trace, one of the few steps to remember, with `together` saying why those. `guard`: a check on the path that should catch the problem. Absent on the other steps. Marked steps are bold in the table |
| `misses` | on a `guard`: why this check does not catch it |
| `seen` | `read`: followed in the code. `run`: observed on a running system. Absent means `read` |
| `stop` | `[line, what to inspect]`: where a breakpoint shows this step. Add `"hit"` as a third entry only after a breakpoint there was seen to stop, on a step whose `seen` is `run` |
| `data` | only with `seen: run`: what was captured at this step, scrubbed |
| `changed`, `before` | in a `change` trace: the lines of this step the change touches, and one sentence on what they did before |
| `hash` | written by `trace-build.mjs`. Delete it from a step whose `where` you change yourself; otherwise leave it alone |

A note says what the line is for, in this request. "Declares a constant" is what the syntax says. "The client's key
marks this purchase attempt" is what the reader needs.

## What each kind adds

| Kind | The question | The page also shows |
|---|---|---|
| `bug` | why does this go wrong? | `together` as "Steps 2, 3 and 6 together cause it" · `follow` · every `guard` with its `misses`, as "Why the existing checks do not catch it" |
| `how` | how does this work? | `together` when a few steps, marked `key`, carry the answer · "How to watch it live", from each part's `watch` and each step's `stop` |
| `change` | what path does this change sit on? | "The design, agreed first", when the trace has a `design`: the card, and what was built differently · "What the change touches": every step with `changed` lines, and its `before`. At most 8 steps with lines of their own; steps an earlier trace shows are `same` |

Every kind may use `follow`, `watch` and `stop`. The table says what a reader of that kind expects to find.

## The tools

```
node tools/trace-build.mjs docs/traces/<id>.trace.json     # check, hash, write <id>.md and README.md
node tools/trace-build.mjs docs/traces                     # every trace in the folder
node tools/trace-build.mjs docs/traces --check             # write nothing; fail if a file would change
node tools/trace-build.mjs docs/traces --run               # run every trace's command first, and record the result
node tools/trace-check.mjs                                 # which steps no longer match the code
node tools/trace-check.mjs --repeats                       # which steps show lines an earlier trace already shows
```

Run them from the repository root, or pass `--repo <root>`.

`trace-build.mjs` refuses a trace, and writes nothing for it, when:

- a path does not exist, or a line is past the end of its file;
- a card is longer than 12 lines, or the trace has more than 20 steps;
- a step has none or more than one of `where`, `outside` and `same`;
- a `same` names a trace that is not in the folder, a step it doesn't have, or a step that is itself a link;
- a `change` trace has more than 8 steps with lines of their own;
- a `run` has no command, or a result without the commit and date `trace-build --run` writes with it;
- `next`, `together`, `check` or `stopped` names a step that does not exist;
- a `stop` marked `"hit"` or a `data` sits on a step whose `seen` is `read`;
- a note or a `stop` names a line outside the step's `where`, or a `stop` names a blank line;
- a `bug` trace has no `together`, or a `change` trace has no `changed` lines;
- a `design` has no `point`, `sketch`, `parts` or `differs`, a sketch of more than 12 lines, more than eight parts or
  more than five decisions.

It warns, and still builds, about a trace with no `run`, a step with no notes, a guard with no `misses`, a `bug` trace with no `cause`,
`key` steps with no `together`, a part of more than seven steps, an `answer`, a `say` or a card heading that is too
long, and a field name it does not know.

**The hash.** On the first build each step gets a hash of the lines it points at. From then on a build fails when
those lines differ from the hash: the code moved under the trace. Read the lines again, correct the step's `where`
and notes, then build with `--rehash`, which takes today's lines for every step of the trace. `trace-check.mjs`
makes the same comparison for every trace in the folder and only lists what it finds.

**The reading order.** `README.md` lists the folder's traces in the order to read them: the `spine` first, then
each trace after every trace it links to with `same`, and by file name otherwise. Each row says how many steps are
new and how many are shown earlier, and how the last run went.

**The data file's layout** is fixed by the tool: it rewrites the file on every build, one field per line. Write the
JSON in any layout.
