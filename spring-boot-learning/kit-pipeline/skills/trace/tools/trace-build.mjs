#!/usr/bin/env node
// Turns a trace's data into its reading, after checking it against the repository:
//   every path exists · every line is inside its file · no card is longer than 12 lines · no trace longer than 20 steps
//   · every step number that is named exists · nothing claims a run that was only read.
// Then it fills each step's hash (the lines it points at, so trace-check can tell when they change), puts the data
// file in its fixed layout, and writes <id>.md beside it and README.md, the list of the folder's traces.
//   node trace-build.mjs <file.trace.json | folder of them> [--repo <repo root, default: cwd>] [--rehash] [--check]
//   --rehash  the lines of some steps changed and you have read them again: take today's lines as the trace's
//   --check   write nothing; exit 1 if any file this would write differs from what is there
// Exit code 1 on errors, and nothing is written for a trace that has one. Warnings are printed but don't fail.
import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from "node:fs";
import { basename, dirname, join, resolve } from "node:path";
import { INDEX_MARK, hashLines, reader, render, renderIndex, toJson, validate } from "./trace-lib.mjs";

const args = process.argv.slice(2);
const has = name => { const i = args.indexOf(name); if (i < 0) return false; args.splice(i, 1); return true; };
const flag = (name, def) => { const i = args.indexOf(name); if (i < 0) return def; const v = args[i + 1]; args.splice(i, 2); return v; };
const rehash = has("--rehash"), check = has("--check"), repo = resolve(flag("--repo", "."));
if (args.length !== 1 || !existsSync(args[0])) { console.error("usage: node trace-build.mjs <file.trace.json | folder> [--repo dir] [--rehash] [--check]"); process.exit(2); }

const target = resolve(args[0]), isDir = statSync(target).isDirectory(), dir = isDir ? target : dirname(target);
const inFolder = () => readdirSync(dir).filter(f => f.endsWith(".trace.json")).sort().map(f => join(dir, f));
const files = isDir ? inFolder() : [target];
if (!files.length) { console.error(`no .trace.json files in ${target}`); process.exit(2); }
const read = reader(repo);
let failed = 0, differs = 0;

// Write a file, or with --check say whether it would change.
function put(path, text) {
  const same = existsSync(path) && readFileSync(path, "utf8") === text;
  if (check && !same) { differs++; console.log(`would change  ${basename(path)}`); }
  if (!check && !same) writeFileSync(path, text);
  return !same;
}
const parse = file => { try { return JSON.parse(readFileSync(file, "utf8")); } catch (e) { return new Error(e.message); } };

for (const file of files) {
  const name = basename(file, ".trace.json"), t = parse(file);
  if (t instanceof Error) { failed++; console.log(`ERROR    ${name}: not valid JSON: ${t.message}`); continue; }
  const { errors, warnings, spans } = validate(t, { name, read });
  if (!errors.length) for (const s of t.steps) {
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
  put(file, toJson(t));
  put(join(dir, `${name}.md`), render(t, { spans, repo, mdDir: dir, source: basename(file) }));
  console.log(`${name}: ${size}, 0 errors, ${many(warnings.length, "warning")}.${check ? "" : ` Wrote ${name}.md.`}`);
}

// The index lists every trace in the folder that can be read, whichever of them was built just now.
const all = inFolder().map(parse).filter(t => !(t instanceof Error) && typeof t.id === "string" && typeof t.question === "string" && Array.isArray(t.steps));
const index = join(dir, "README.md");
if (existsSync(index) && !readFileSync(index, "utf8").startsWith(INDEX_MARK)) console.log(`warning  ${index} was not written by trace-build, so it is left alone and the folder has no list of traces`);
else if (all.length) put(index, renderIndex(all));

if (check && !failed) console.log(differs ? `${differs} files differ from what trace-build would write.` : "Everything is as trace-build would write it.");
process.exit(failed || differs ? 1 : 0);
