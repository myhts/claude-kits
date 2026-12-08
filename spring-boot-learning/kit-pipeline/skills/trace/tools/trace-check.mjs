#!/usr/bin/env node
// Says which steps of which traces are out of date: the lines a step points at are not the lines it was written
// from. It compares each step's hash with the file as it is now. It lists; it never rewrites a trace.
//   node trace-check.mjs [folder or .trace.json files, default: docs/traces] [--repo <repo root, default: cwd>]
// Exit code 1 when any step is out of date, 0 when every trace still matches the code.
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { basename, join, resolve } from "node:path";
import { hashLines, reader, refOf } from "./trace-lib.mjs";

const args = process.argv.slice(2);
const at = args.indexOf("--repo");
const repo = resolve(at < 0 ? "." : args.splice(at, 2)[1] ?? ".");
const targets = (args.length ? args : [join(repo, "docs/traces")]).map(a => resolve(a));
const files = targets.flatMap(t => !existsSync(t) ? [] : statSync(t).isDirectory()
  ? readdirSync(t).filter(f => f.endsWith(".trace.json")).sort().map(f => join(t, f)) : [t]);
if (!files.length) { console.log(`No traces found in ${targets.join(", ")}.`); process.exit(0); }

const read = reader(repo), found = [];
let steps = 0;
for (const file of files) {
  const name = basename(file, ".trace.json");
  let t;
  try { t = JSON.parse(readFileSync(file, "utf8")); } catch { found.push([name, "", file, "not valid JSON"]); continue; }
  for (const s of Array.isArray(t.steps) ? t.steps : []) {
    steps++;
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

const width = i => Math.max(...found.map(f => f[i].length));
for (const f of found) console.log(`${f[0].padEnd(width(0))}  ${f[1].padEnd(width(1))}  ${f[2].padEnd(width(2))}  ${f[3]}`);
const traces = `${files.length} ${files.length === 1 ? "trace" : "traces"}, ${steps} steps`;
console.log(found.length ? `\n${traces}: ${found.length} out of date. Read those lines again and correct the steps; nothing was rewritten.`
  : `${traces}: every step still matches the code.`);
process.exit(found.length ? 1 : 0);
