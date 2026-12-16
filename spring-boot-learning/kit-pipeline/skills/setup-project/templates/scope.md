# Scope: <the work, in a few words>

The plan for this piece of work, on one page. `/setup-project` drafted it from the source and the human cut it.
`/implement scope` builds from it, one slice at a time. Edit it by hand when the work changes.

- **Source:** <the document this work answers, as a path or a link>
- **Budget:** <3 hours | 2 days | none>
- **Started:** <YYYY-MM-DDTHH:MMZ, in UTC: when the human agreed this page. `/next` counts the budget from here>
- **Whole read:** not yet

## What is built

Only what the source asks for. A row needs a line of the source. Rows say what the work does, never which files hold it
or how many: simple means less behaviour, not fewer files.

| # | The source says | Built | Proved by |
|---|---|---|---|
| 1 | "<its words, or close to them>" | <the simplest thing that does it> | <the test, and where it runs> |

## Decided

What the source leaves open and the build can't start without. One line each.

- <the question>: <the answer>

## Slices

Each slice is a thin path that works end to end and fits one pull request. Its pull request ticks its box.

- [ ] 1. <name> (rows 1, 3) · 60 min
      Done when: <what can be shown working>
- [ ] 2. <name> (row 2) · 45 min · after 1
      Done when: <what can be shown working>
- [ ] 3. <name> (row 4) · 45 min · after 1 · cut first
      Done when: <what can be shown working>

## Not built

What the source rules out, and what it never asks for. Each is a point for the notes, not code.

- <the thing>: <the source's line that rules it out, or "not asked">
