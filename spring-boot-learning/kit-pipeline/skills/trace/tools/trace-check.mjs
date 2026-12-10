#!/usr/bin/env node
// Says which steps of which traces are out of date: the lines a step points at are not the lines it was written
// from, or the step it links to in another trace is gone. It compares each step's hash with the file as it is now.
// It lists; it never rewrites a trace.
//   node trace-check.mjs [folder or .trace.json files, default: docs/traces] [--repo <repo root, default: cwd>] [--repeats]
//   --repeats  list instead the steps whose lines a trace earlier in the reading order already shows: the steps
//              `/pipeline:trace tour` turns into links. Exit code 0.
// Exit code 1 when any step is out of date, 0 when every trace still matches the code.
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { basename, dirname, join, resolve } from "node:path";
import { hashLines, reader, refOf, repeats } from "./trace-lib.mjs";

const args = process.argv.slice(2);
const listRepeats = args.includes("--repeats");
if (listRepeats) args.splice(args.indexOf("--repeats"), 1);
const at = args.indexOf("--repo");
const repo = resolve(at < 0 ? "." : args.splice(at, 2)[1] ?? ".");
const targets = (args.length ? args : [join(repo, "docs/traces")]).map(a => resolve(a));
const files = targets.flatMap(t => !existsSync(t) ? [] : statSync(t).isDirectory()
  ? readdirSync(t).filter(f => f.endsWith(".trace.json")).sort().map(f => join(t, f)) : [t]);
if (!files.length) { console.log(`No traces found in ${targets.join(", ")}.`); process.exit(0); }
const parse = file => { try { return JSON.parse(readFileSync(file, "utf8")); } catch { return null; } };
const columns = rows => {
  const width = i => Math.max(...rows.map(r => r[i].length));
  for (const r of rows) console.log(r.map((c, i) => i < r.length - 1 ? c.padEnd(width(i)) : c).join("  "));
};

if (listRepeats) {
  const traces = files.map(parse).filter(t => t && typeof t.id === "string" && Array.isArray(t.steps));
  const found = repeats(traces);
  columns(found.map(f => [f.id, `step ${f.n}`, f.where, `also in ${f.also}`]));
  console.log(found.length ? `\n${found.length} ${found.length === 1 ? "step repeats" : "steps repeat"} lines an earlier trace shows. ` +
    "Make each `same` unless its notes say something its own question needs; nothing was rewritten."
    : "No step repeats lines that an earlier trace shows.");
  process.exit(0);
}

const read = reader(repo), found = [];
let steps = 0;
for (const file of files) {
  const name = basename(file, ".trace.json"), t = parse(file);
  if (!t) { found.push([name, "", file, "not valid JSON"]); continue; }
  for (const s of Array.isArray(t.steps) ? t.steps : []) {
    steps++;
    if (Array.isArray(s.same)) {
      const [id, n] = s.same, other = parse(join(dirname(file), `${id}.trace.json`));
      if (!other) found.push([name, `step ${s.n}`, `${id} step ${n}`, "links to a trace that is gone"]);
      else if (!(other.steps ?? []).some(x => x.n === n)) found.push([name, `step ${s.n}`, `${id} step ${n}`, "links to a step that is gone"]);
      continue;   // the trace that shows the lines checks them
    }
    const ref = refOf(s);
    if (!Array.isArray(ref)) { found.push([name, `step ${s.n}`, "", "points at no line"]); continue; }
    const [path, first, last = first] = ref, where = `${path}:${first}${last > first ? `-${last}` : ""}`;
    const lines = read(path);
    if (!lines) found.push([name, `step ${s.n}`, where, "the file is gone"]);
    else if (last > lines.length) found.push([name, `step ${s.n}`, where, `the file now ends at line ${lines.length}`]);
    else if (!s.hash) found.push([name, `step ${s.n}`, where, "never built: run trace-build"]);
    else if (s.hash !== hashLines(lines.slice(first - 1, last))) found.push([name, `step ${s.n}`, where, `changed since ${t.commit ?? "it was read"}`]);
  }
}

columns(found);
const traces = `${files.length} ${files.length === 1 ? "trace" : "traces"}, ${steps} steps`;
console.log(found.length ? `\n${traces}: ${found.length} out of date. Read those lines again and correct the steps; nothing was rewritten.`
  : `${traces}: every step still matches the code.`);
process.exit(found.length ? 1 : 0);
