#!/usr/bin/env node
// Turns a trace's data into its reading, after checking it against the repository:
//   every path exists · every line is inside its file · no card is longer than 12 lines · no trace longer than 20 steps
//   (a change trace: 8 with lines of their own) · every step number that is named exists · every link to another
//   trace's step lands on one · nothing claims a run that was only read.
// Then it fills each step's hash (the lines it points at, so trace-check can tell when they change), puts the data
// file in its fixed layout, and writes <id>.md beside it and README.md, the folder's traces in the order to read them.
//   node trace-build.mjs <file.trace.json | folder of them> [--repo <repo root, default: cwd>] [--rehash] [--check] [--run]
//   --rehash  the lines of some steps changed and you have read them again: take today's lines as the trace's
//   --check   write nothing; exit 1 if any file this would write differs from what is there
//   --run     run each trace's command from the repository root first, and record the result, the commit and the date
// Exit code 1 on errors or a failed run, and nothing is written for a trace with an error. Warnings don't fail.
import { spawnSync } from "node:child_process";
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from "node:fs";
import { basename, dirname, join, resolve } from "node:path";
import { INDEX_MARK, hashLines, reader, render, renderIndex, toJson, tourOrder, validate } from "./trace-lib.mjs";

const args = process.argv.slice(2);
const has = name => { const i = args.indexOf(name); if (i < 0) return false; args.splice(i, 1); return true; };
const flag = (name, def) => { const i = args.indexOf(name); if (i < 0) return def; const v = args[i + 1]; args.splice(i, 2); return v; };
const rehash = has("--rehash"), check = has("--check"), runIt = has("--run"), repo = resolve(flag("--repo", "."));
const usage = "usage: node trace-build.mjs <file.trace.json | folder> [--repo dir] [--rehash] [--check] [--run]";
if (args.length !== 1 || !existsSync(args[0])) { console.error(usage); process.exit(2); }
if (check && runIt) { console.error("--check writes nothing, so it cannot record a run. " + usage); process.exit(2); }

const target = resolve(args[0]), isDir = statSync(target).isDirectory(), dir = isDir ? target : dirname(target);
const inFolder = () => readdirSync(dir).filter(f => f.endsWith(".trace.json")).sort().map(f => join(dir, f));
const files = isDir ? inFolder() : [target];
if (!files.length) { console.error(`no .trace.json files in ${target}`); process.exit(2); }
const read = reader(repo);
let failed = 0, differs = 0, runs = 0, runsFailed = 0;

// Write a file, or with --check say whether it would change.
function put(path, text) {
  const same = existsSync(path) && readFileSync(path, "utf8") === text;
  if (check && !same) { differs++; console.log(`would change  ${basename(path)}`); }
  if (!check && !same) writeFileSync(path, text);
  return !same;
}
const parse = file => { try { return JSON.parse(readFileSync(file, "utf8")); } catch (e) { return new Error(e.message); } };
// Another trace of this folder, for a step that links to one of its steps.
const sibling = id => { const f = join(dir, `${id}.trace.json`); if (!/^[a-z0-9-]+$/.test(id) || !existsSync(f)) return null; const t = parse(f); return t instanceof Error ? null : t; };

// The commit the run sees: HEAD, or "uncommitted" when tracked files differ from it or there is no git.
function commitNow() {
  const head = spawnSync("git", ["-C", repo, "rev-parse", "--short", "HEAD"], { encoding: "utf8" });
  if (head.status !== 0) return "uncommitted";
  const clean = spawnSync("git", ["-C", repo, "diff", "--quiet", "HEAD", "--"], { encoding: "utf8" });
  return clean.status === 0 ? head.stdout.trim() : "uncommitted";
}
function run(name, r) {
  runs++;
  const started = Date.now();
  const p = spawnSync("sh", ["-c", r.command], { cwd: repo, encoding: "utf8", timeout: 15 * 60 * 1000, maxBuffer: 64 * 1024 * 1024 });
  const secs = Math.round((Date.now() - started) / 1000);
  r.result = p.status === 0 ? "passed" : "failed";
  r.at = commitNow();
  r.on = new Date().toISOString().slice(0, 10);
  if (r.result === "passed") { console.log(`run      ${name}: passed in ${secs} s: ${r.command}`); return; }
  runsFailed++;
  const why = p.error ? (p.error.code === "ETIMEDOUT" ? "stopped after 15 minutes" : p.error.message) : `exit code ${p.status}`;
  console.log(`run      ${name}: FAILED (${why}) in ${secs} s: ${r.command}`);
  const tail = `${p.stdout ?? ""}${p.stderr ?? ""}`.trimEnd().split("\n").slice(-20);
  for (const line of tail) console.log(`         | ${line}`);
}

for (const file of files) {
  const name = basename(file, ".trace.json"), t = parse(file);
  if (t instanceof Error) { failed++; console.log(`ERROR    ${name}: not valid JSON: ${t.message}`); continue; }
  const { errors, warnings, spans } = validate(t, { name, read, sibling });
  if (!errors.length) for (const s of t.steps) {
    if (s.same !== undefined) continue;   // the trace that shows those lines keeps their hash
    const now = hashLines(spans.get(s.n).lines), { path, first, last } = spans.get(s.n);
    if (s.hash === undefined || rehash) s.hash = now;
    else if (s.hash !== now) errors.push(`step ${s.n}: the lines at ${path}:${first}${last > first ? `-${last}` : ""} changed after this step was written. ` +
      "Read them again and correct the step, then build with --rehash");
  }
  for (const w of warnings) console.log(`warning  ${name}: ${w}`);
  for (const e of errors) console.log(`ERROR    ${name}: ${e}`);
  const many = (n, word) => `${n} ${word}${n === 1 ? "" : "s"}`;
  const size = `${many(t.steps?.length ?? 0, "step")} in ${many(t.parts?.length ?? 0, "part")}`;
  if (errors.length) { failed++; console.log(`${name}: ${size}, ${many(errors.length, "error")}, ${many(warnings.length, "warning")}. Nothing written.`); continue; }
  if (runIt) { if (t.run?.command) run(name, t.run); else console.log(`run      ${name}: no command to run`); }
  put(file, toJson(t));
  put(join(dir, `${name}.md`), render(t, { spans, repo, mdDir: dir, source: basename(file) }));
  console.log(`${name}: ${size}, 0 errors, ${many(warnings.length, "warning")}.${check ? "" : ` Wrote ${name}.md.`}`);
}

// The index lists every trace in the folder that can be read, whichever of them was built just now.
const all = inFolder().map(parse).filter(t => !(t instanceof Error) && typeof t.id === "string" && typeof t.question === "string" && Array.isArray(t.steps));
const index = join(dir, "README.md");
if (existsSync(index) && !readFileSync(index, "utf8").startsWith(INDEX_MARK)) console.log(`warning  ${index} was not written by trace-build, so it is left alone and the folder has no list of traces`);
else if (all.length) {
  for (const w of tourOrder(all).warnings) console.log(`warning  reading order: ${w}`);
  put(index, renderIndex(all));
}

if (check && !failed) console.log(differs ? `${differs} files differ from what trace-build would write.` : "Everything is as trace-build would write it.");
if (runIt) console.log(!runs ? "No trace has a command to run." : runsFailed ? `${runsFailed} of ${runs} runs failed.` : `${runs === 1 ? "The run" : `All ${runs} runs`} passed.`);
process.exit(failed || differs || runsFailed ? 1 : 0);
