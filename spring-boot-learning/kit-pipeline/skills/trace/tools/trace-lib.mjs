// Shared by trace-build.mjs and trace-check.mjs: check a trace against the repository, hash the lines each step
// points at, and write the reading. The format is in ../reference/trace-format.md. Node 22+, no packages.
import { createHash } from "node:crypto";
import { existsSync, readFileSync, statSync } from "node:fs";
import { basename, extname, isAbsolute, relative, resolve, sep } from "node:path";

export const MAX_STEPS = 20, MAX_CARD_LINES = 12, MAX_CHANGE_STEPS = 8;
export const MAX_SKETCH_LINES = 12, MAX_DESIGN_PARTS = 8, MAX_DECIDED = 5;
const KINDS = ["bug", "how", "change"], MARKS = ["cause", "key", "guard"], SEEN = ["read", "run"], RESULTS = ["passed", "failed"];
const STATES = ["new", "changed", "as is"];
const FIELDS = {
  trace: ["id", "question", "kind", "commit", "answer", "path", "lanes", "parts", "steps", "together", "follow", "check", "say", "leftOut", "stopped", "change", "design", "spine", "run"],
  step: ["n", "part", "lane", "what", "title", "where", "outside", "same", "notes", "passes", "next", "mark", "misses", "seen", "stop", "data", "changed", "before", "hash"],
  part: ["id", "title", "time", "note", "watch"],
  lane: ["id", "label"],
  run: ["command", "shows", "result", "at", "on"],
  design: ["point", "sketch", "parts", "decided", "differs"],
  designPart: ["name", "state", "job", "calledBy"],
};
const COMMIT = /^([0-9a-f]{7,40}|uncommitted)$/;
const str = v => typeof v === "string" && v.trim() !== "";
const int = v => Number.isInteger(v) && v > 0;
const obj = v => v !== null && typeof v === "object" && !Array.isArray(v);

// ---- the repository's files, read once each. A path outside the repository reads as missing.
export function reader(repo) {
  const cache = new Map();
  return path => {
    if (!cache.has(path)) {
      const abs = resolve(repo, path);
      let lines = null;
      if (!isAbsolute(path) && !relative(repo, abs).startsWith("..") && existsSync(abs) && statSync(abs).isFile()) {
        lines = readFileSync(abs, "utf8").split("\n").map(l => l.replace(/\r$/, ""));
        if (lines.at(-1) === "") lines.pop();
      }
      cache.set(path, lines);
    }
    return cache.get(path);
  };
}

// The lines a step depends on: its `where`, or the nearest line of ours for a step outside the repository.
export const refOf = step => step.where ?? step.outside?.near;
export const hashLines = lines => createHash("sha256").update(lines.map(l => l.trimEnd()).join("\n")).digest("hex").slice(0, 12);

// ---- validate: every error is something a reader would trip over. Returns the lines of each step too.
// `sibling(id)` gives another trace of the same folder, parsed, or null: a step may link to one of its steps.
export function validate(t, { name, read, sibling = () => null }) {
  const errors = [], warnings = [], spans = new Map();
  const err = (w, m) => errors.push(`${w}: ${m}`), warn = (w, m) => warnings.push(`${w}: ${m}`);
  const unknown = (w, o, kind) => { for (const k of Object.keys(o)) if (!FIELDS[kind].includes(k)) warn(w, `unknown field "${k}"`); };
  if (!obj(t)) return { errors: ["the file must hold one JSON object"], warnings, spans };
  unknown("trace", t, "trace");

  if (!str(t.id) || !/^[a-z0-9]+(-[a-z0-9]+)*$/.test(t.id)) err("id", "lower-case words joined by hyphens, such as retry-second-order");
  else if (name && t.id !== name) err("id", `"${t.id}" must match the file name, ${name}.trace.json`);
  if (!str(t.question)) err("question", "missing");
  if (!KINDS.includes(t.kind)) err("kind", `one of ${KINDS.join(", ")}`);
  if (!str(t.commit) || !COMMIT.test(t.commit)) err("commit", "the commit the code was read at (7 to 40 hex digits), or \"uncommitted\"");
  if (t.spine !== undefined && t.spine !== true) err("spine", "true on the one trace to read first, or absent");
  if (t.run === undefined) warn("run", "no command: name one that runs on its own and walks this path, usually one test");
  else if (!obj(t.run) || !str(t.run.command)) err("run", "needs a command: one that runs on its own and walks this path");
  else {
    unknown("run", t.run, "run");
    if (t.run.shows !== undefined && !str(t.run.shows)) err("run", "shows is one sentence: what a pass shows");
    if (t.run.result !== undefined) {
      if (!RESULTS.includes(t.run.result)) err("run", `result is ${RESULTS.join(" or ")}, written by trace-build --run`);
      if (!str(t.run.at) || !COMMIT.test(t.run.at) || !str(t.run.on) || !/^\d{4}-\d{2}-\d{2}$/.test(t.run.on)) err("run", "a result needs at (the commit it ran at) and on (the date); trace-build --run writes all three");
    } else if (t.run.at !== undefined || t.run.on !== undefined) err("run", "at and on belong with a result; trace-build --run writes all three");
  }
  if (!str(t.answer)) err("answer", "missing");
  else if (t.answer.length > 400) warn("answer", `${t.answer.length} characters; three short sentences fit in 400`);
  if (!Array.isArray(t.path) || t.path.length < 3 || t.path.length > 7 || !t.path.every(str)) err("path", "the whole route in 3 to 7 sentences (five is the aim), one string each");

  const ids = (list, w, kind) => {
    const seen = new Set();
    if (!Array.isArray(list) || !list.length) { err(w, "needs at least one entry"); return seen; }
    for (const x of list) {
      if (!obj(x) || !str(x.id)) { err(w, "each entry needs an id"); continue; }
      if (seen.has(x.id)) err(w, `duplicate id ${x.id}`);
      seen.add(x.id);
      unknown(`${w} ${x.id}`, x, kind);
      if (!str(kind === "lane" ? x.label : x.title)) err(`${w} ${x.id}`, kind === "lane" ? "no label" : "no title");
    }
    return seen;
  };
  const lanes = ids(t.lanes, "lanes", "lane"), parts = ids(t.parts, "parts", "part");

  // A [path, first line, last line] that really exists.
  const spot = (w, ref, what) => {
    if (!Array.isArray(ref) || !str(ref[0]) || !int(ref[1]) || (ref[2] !== undefined && !int(ref[2])) || ref.length > 3) { err(w, `${what} must be [path, first line, last line]`); return null; }
    const [path, first, last = first] = ref;
    if (isAbsolute(path) || /^[a-z]+:\/\//i.test(path) || path.split(/[\\/]/).includes("..")) { err(w, `${path}: a path is relative to the repository root and stays inside it`); return null; }
    const lines = read(path);
    if (!lines) { err(w, `${path} does not exist in the repository`); return null; }
    if (last < first) { err(w, `${path}:${first}-${last}: the last line is before the first`); return null; }
    if (last > lines.length) { err(w, `${path}:${last} is past the end of the file (${lines.length} lines)`); return null; }
    return { path, first, last, lines: lines.slice(first - 1, last) };
  };

  const steps = Array.isArray(t.steps) ? t.steps.filter(obj) : [];
  if (!Array.isArray(t.steps) || steps.length !== t.steps.length || !steps.length) err("steps", "a list of at least one step");
  if (steps.length > MAX_STEPS) err("steps", `${steps.length} steps; a trace holds at most ${MAX_STEPS}. Keep the steps that bear on the question and name the rest in leftOut`);
  const numbers = new Set(steps.map((_, i) => i + 1));
  const partOrder = [];
  steps.forEach((s, i) => {
    const n = i + 1, w = `step ${n}`;
    unknown(w, s, "step");
    if (s.n !== n) err(w, `steps are numbered 1, 2, 3 in order; "n" is ${JSON.stringify(s.n)} here`);
    if (!str(s.what)) err(w, "no `what`: one plain sentence on what happens");
    else if (!str(s.title) && firstSentence(s.what).length > 80) warn(w, `the card's heading would be ${firstSentence(s.what).length} characters; give the step a short \`title\``);
    if (!lanes.has(s.lane)) err(w, s.lane === undefined ? "no lane" : `unknown lane ${JSON.stringify(s.lane)}`);
    if (!parts.has(s.part)) err(w, s.part === undefined ? "no part" : `unknown part ${JSON.stringify(s.part)}`);
    else if (partOrder.at(-1) !== s.part) {
      if (partOrder.includes(s.part)) err(w, `part ${s.part} comes back after another part; keep a part's steps together`);
      partOrder.push(s.part);
    }

    const seen = s.seen ?? "read";
    if (!SEEN.includes(seen)) err(w, `seen is "read" (traced from code) or "run" (confirmed on a running system)`);
    if (s.mark !== undefined && !MARKS.includes(s.mark)) err(w, `mark is one of ${MARKS.join(", ")}, or absent`);
    if (s.misses !== undefined && s.mark !== "guard") err(w, "`misses` belongs on a step marked guard");
    if (s.mark === "guard" && t.kind === "bug" && !str(s.misses)) warn(w, "a guard in a bug trace needs `misses`: why this check does not catch it");

    let span = null;
    if ([s.where, s.outside, s.same].filter(x => x !== undefined).length !== 1) err(w, "needs exactly one of `where` (our code), `outside` (a library, framework or other service) and `same` (a step another trace shows)");
    else if (s.where !== undefined) {
      span = spot(w, s.where, "where");
      if (span && span.lines.length > MAX_CARD_LINES) err(w, `${span.path}:${span.first}-${span.last} is ${span.lines.length} lines; a card holds at most ${MAX_CARD_LINES}. Split the step in two`);
      if (!obj(s.notes) || !Object.keys(s.notes).length) warn(w, "no notes: every line that acts on the request gets one");
    } else if (s.outside !== undefined) {
      if (!obj(s.outside) || !str(s.outside.name)) err(w, "outside needs a name: whose code this is");
      else span = spot(w, s.outside.near, "outside.near");
      for (const k of ["notes", "stop", "changed"]) if (s[k] !== undefined) err(w, `\`${k}\` needs lines of ours; an outside step has none`);
    } else {
      // A link: the lines are shown, with their notes, in the other trace. Ours only says what happens here.
      const [id, k] = Array.isArray(s.same) ? s.same : [];
      const other = str(id) && id !== t.id ? sibling(id) : null;
      const theirs = obj(other) && Array.isArray(other.steps) ? other.steps.find(x => obj(x) && x.n === k) : undefined;
      if (!Array.isArray(s.same) || s.same.length !== 2 || !str(id) || !int(k)) err(w, "same is [the other trace's id, its step number]");
      else if (id === t.id) err(w, "same names this trace; link to a step of another one");
      else if (!other) err(w, `same names ${id}, which is not a trace in this folder`);
      else if (!theirs) err(w, `same names step ${k} of ${id}, which does not exist`);
      else if (theirs.same !== undefined) err(w, `step ${k} of ${id} is itself a link; link to the step that shows the lines`);
      else {
        span = spot(w, theirs.where ?? theirs.outside?.near, `the lines of ${id} step ${k}`);
        if (span) span.same = { id, n: k };
      }
      for (const k of ["notes", "stop", "changed", "data"]) if (s[k] !== undefined) err(w, `\`${k}\` belongs in the trace that shows the lines; a \`same\` step has none`);
    }
    if (span) spans.set(n, span);
    const inside = line => span && int(line) && line >= span.first && line <= span.last;

    if (s.notes !== undefined && s.where !== undefined) {
      if (!obj(s.notes)) err(w, "notes is an object: line number, then what that line does for this request");
      else for (const [k, v] of Object.entries(s.notes)) {
        if (!str(v)) err(w, `the note on line ${k} is empty`);
        if (span && !inside(Number(k))) err(w, `the note on line ${k} is outside ${span.first}-${span.last}`);
        else if (span && !span.lines[Number(k) - span.first].trim()) warn(w, `the note on line ${k} is on a blank line`);
      }
    }
    if (s.stop !== undefined && s.where !== undefined) {
      if (!Array.isArray(s.stop) || !int(s.stop[0]) || !str(s.stop[1]) || (s.stop[2] !== undefined && s.stop[2] !== "hit")) err(w, "stop must be [line, what to inspect], with \"hit\" as a third entry once a breakpoint there was seen to stop");
      else {
        if (span && !inside(s.stop[0])) err(w, `stop line ${s.stop[0]} is outside ${span.first}-${span.last}`);
        else if (span && !span.lines[s.stop[0] - span.first].trim()) err(w, `stop line ${s.stop[0]} is blank; a breakpoint there never stops`);
        if (s.stop[2] === "hit" && seen !== "run") err(w, "stop says the breakpoint was hit, but the step is seen: read. Only a run can show that");
      }
    }
    if (s.data !== undefined && (!str(s.data) || seen !== "run")) err(w, "`data` is what a run captured at this step: text, and only with seen: run");
    if (s.changed !== undefined && s.where !== undefined) {
      if (!Array.isArray(s.changed) || !s.changed.length || !s.changed.every(int)) err(w, "changed is a list of line numbers");
      else for (const line of s.changed) if (span && !inside(line)) err(w, `changed line ${line} is outside ${span.first}-${span.last}`);
      if (t.kind !== "change") warn(w, "`changed` is only shown in a trace of kind change");
    }
    if (s.next !== undefined) {
      if (!Array.isArray(s.next)) err(w, "next is a list of step numbers, each a number or [number, \"when\"]");
      else for (const x of s.next) {
        const to = Array.isArray(x) ? x[0] : x;
        if (Array.isArray(x) && !str(x[1])) err(w, "a next entry written as a pair is [number, \"when\"]");
        if (!numbers.has(to)) err(w, `next names step ${JSON.stringify(to)}, which does not exist`);
        else if (to === n) err(w, "next names the step itself");
      }
    }
    if (s.hash !== undefined && !str(s.hash)) err(w, "hash is written by trace-build; remove it");
  });
  for (const p of Array.isArray(t.parts) ? t.parts.filter(obj) : []) {
    const count = steps.filter(s => s.part === p.id).length;
    if (!count) warn(`part ${p.id}`, "no steps");
    if (count > 7) warn(`part ${p.id}`, `${count} steps; split a part that passes 7`);
  }
  const marked = steps.some(s => s.mark === "cause" || s.mark === "key");
  if (t.kind === "bug" && !marked) warn("steps", "none is marked cause: which steps make it go wrong?");
  if (t.kind !== "bug" && marked && t.together === undefined) warn("together", "some steps are marked: say in `together` why those are the ones to remember");

  const stepList = (w, list) => {
    if (!Array.isArray(list) || !list.length) { err(w, "a list of step numbers"); return; }
    for (const x of list) if (!numbers.has(x)) err(w, `names step ${JSON.stringify(x)}, which does not exist`);
  };
  if (t.together !== undefined) {
    if (!obj(t.together) || !str(t.together.why)) err("together", "needs steps and why: one sentence on how they combine");
    stepList("together", t.together?.steps);
  } else if (t.kind === "bug") err("together", "a bug trace names the steps that cause it together, and why");
  if (t.follow !== undefined) {
    const f = t.follow;
    if (!obj(f) || !str(f.title) || !Array.isArray(f.columns) || !f.columns.length || !Array.isArray(f.rows) || !f.rows.length) err("follow", "needs a title, columns and at least one row");
    else for (const r of f.rows) if (!Array.isArray(r) || r.length !== f.columns.length) err("follow", `every row needs ${f.columns.length} cells, one per column`);
    if (obj(f) && f.note !== undefined && !str(f.note)) err("follow", "note is a sentence");
  }
  if (!Array.isArray(t.check) || !t.check.length) err("check", "the questions this page answers: three to five");
  else {
    if (t.check.length < 3 || t.check.length > 5) warn("check", `${t.check.length} questions; three to five is the aim`);
    for (const c of t.check) {
      if (str(c)) continue;
      if (!Array.isArray(c) || !str(c[0])) err("check", "each entry is a question, or [question, [the steps that answer it]]");
      else stepList("check", c[1]);
    }
  }
  if (t.say !== undefined && (!Array.isArray(t.say) || !t.say.length || !t.say.every(str))) err("say", "two or three sentences, one string each");
  else if (t.say && (t.say.length > 3 || t.say.join(" ").length > 500)) warn("say", "longer than three sentences a person can say aloud (500 characters)");
  if (t.leftOut !== undefined && !str(t.leftOut)) err("leftOut", "one line on what the trace leaves out");
  if (t.stopped !== undefined) {
    if (!obj(t.stopped) || !str(t.stopped.why)) err("stopped", "needs after (a step number) and why the next hop could not be found");
    else if (!numbers.has(t.stopped.after)) err("stopped", `names step ${JSON.stringify(t.stopped.after)}, which does not exist`);
  }
  if (t.kind === "change") {
    if (!obj(t.change) || !str(t.change.what)) err("change", "a change trace needs change.what: the pull request or branch, and its title");
    if (!steps.some(s => s.changed !== undefined)) err("change", "no step has `changed` lines: which cards does the change touch?");
    const own = steps.filter(s => s.same === undefined).length;
    if (own > MAX_CHANGE_STEPS) err("steps", `${own} steps with lines of their own; a change trace holds at most ${MAX_CHANGE_STEPS}. A step another trace already shows is one line: \`same\``);
  } else if (t.change !== undefined) warn("change", "only shown in a trace of kind change");
  // The design card /implement agreed with the human before the code: one screen, so it has limits of its own.
  if (t.design !== undefined) {
    const d = t.design;
    if (t.kind !== "change") warn("design", "only shown in a trace of kind change");
    if (!obj(d)) err("design", "needs point, sketch, parts and differs");
    else {
      unknown("design", d, "design");
      if (!str(d.point)) err("design", "point is one sentence: what the change adds and where it sits");
      else if (d.point.length > 240) warn("design", `point is ${d.point.length} characters; one sentence fits in 240`);
      if (!Array.isArray(d.sketch) || !d.sketch.length || !d.sketch.every(l => typeof l === "string")) err("design", "sketch is the path through the parts, one string a line");
      else {
        if (d.sketch.length > MAX_SKETCH_LINES) err("design", `the sketch has ${d.sketch.length} lines; a design card holds at most ${MAX_SKETCH_LINES}`);
        if (d.sketch.some(l => l.length > 80)) warn("design", "a sketch line is wider than 80 characters and will scroll sideways");
      }
      if (!Array.isArray(d.parts) || !d.parts.length) err("design", "parts needs at least one entry: name, state and job");
      else {
        if (d.parts.length > MAX_DESIGN_PARTS) err("design", `${d.parts.length} parts; a design card holds at most ${MAX_DESIGN_PARTS}`);
        d.parts.forEach((p, i) => {
          const w = `design part ${i + 1}`;
          if (!obj(p)) { err(w, "needs name, state and job"); return; }
          unknown(w, p, "designPart");
          if (!str(p.name)) err(w, "no name");
          if (!STATES.includes(p.state)) err(w, `state is one of ${STATES.join(", ")}`);
          if (!str(p.job)) err(w, "no job: what the part does, in plain words");
          if (p.calledBy !== undefined && !str(p.calledBy)) err(w, "calledBy names who calls the part");
        });
      }
      if (d.decided !== undefined) {
        if (!Array.isArray(d.decided) || !d.decided.every(x => Array.isArray(x) && x.length === 2 && x.every(str))) err("design", "decided is a list of [question, answer]");
        else if (d.decided.length > MAX_DECIDED) err("design", `${d.decided.length} decisions; a design card asks at most ${MAX_DECIDED}`);
      }
      if (!Array.isArray(d.differs) || !d.differs.every(str)) err("design", "differs lists what was built differently from the card, one sentence each, or [] when it was built as agreed");
    }
  }
  return { errors, warnings, spans };
}

// ---- the data file, in one fixed layout: one field per line in a step, short values on one line.
const flat = v => v === null || typeof v !== "object" ? JSON.stringify(v)
  : Array.isArray(v) ? (v.length ? `[${v.map(flat).join(", ")}]` : "[]")
  : Object.keys(v).length ? `{ ${Object.entries(v).map(([k, x]) => `${JSON.stringify(k)}: ${flat(x)}`).join(", ")} }` : "{}";
function fmt(v, ind, used) {
  const one = flat(v);
  if (v === null || typeof v !== "object" || used + one.length <= 110) return one;
  return Array.isArray(v)
    ? `[\n${v.map(x => `${ind}  ${fmt(x, ind + "  ", ind.length + 2)}`).join(",\n")}\n${ind}]`
    : open(v, ind);
}
const open = (o, ind) => `{\n${Object.entries(o).map(([k, x]) => `${ind}  ${JSON.stringify(k)}: ${fmt(x, ind + "  ", ind.length + k.length + 6)}`).join(",\n")}\n${ind}}`;
export function toJson(t) {
  const fields = Object.entries(t).map(([k, v]) => `  ${JSON.stringify(k)}: ` + (k === "steps" && Array.isArray(v)
    ? `[\n${v.map(s => `    ${obj(s) ? open(s, "    ") : flat(s)}`).join(",\n")}\n  ]` : fmt(v, "  ", k.length + 6)));
  return `{\n${fields.join(",\n")}\n}\n`;
}

// ---- the reading: one Markdown page per trace
const LANG = { ts: "ts", tsx: "tsx", js: "js", jsx: "jsx", mjs: "js", cjs: "js", java: "java", kt: "kotlin", kts: "kotlin", go: "go", py: "python",
  rb: "ruby", rs: "rust", cs: "csharp", php: "php", swift: "swift", scala: "scala", c: "c", h: "c", cpp: "cpp", sql: "sql", sh: "bash", yml: "yaml",
  yaml: "yaml", json: "json", xml: "xml", html: "html", css: "css", vue: "vue", svelte: "svelte", properties: "properties", proto: "protobuf",
  gradle: "groovy", toml: "toml", tf: "hcl", md: "markdown" };
const WORDS = ["zero", "one", "two", "three", "four", "five", "six", "seven"];
const cell = s => String(s).replace(/\|/g, "\\|").replace(/\s*\n\s*/g, " ");
const slug = s => s.toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, "").replace(/\s/g, "-");
const andList = xs => xs.length < 2 ? xs.join("") : `${xs.slice(0, -1).join(", ")} and ${xs.at(-1)}`;
const stepLink = n => `[${n}](#step-${n})`;
const stepsText = ns => `${ns.length > 1 ? "Steps" : "Step"} ${andList(ns.map(String))}`;
const firstSentence = s => s.split(/(?<=[.!?])\s+(?=[\p{Lu}`*"(])/u)[0].replace(/\.$/, "");
const bold = s => `**${s.replace(/\*\*/g, "")}**`;

export function render(t, { spans, repo, mdDir, source }) {
  const link = (path, first, last = first) => {
    const rel = relative(mdDir, resolve(repo, path)).split(sep).join("/");
    return `[${basename(path)}:${first}${last > first ? `-${last}` : ""}](${encodeURI(rel)}#L${first}${last > first ? `-L${last}` : ""})`;
  };
  const steps = t.steps, laneLabel = Object.fromEntries(t.lanes.map(l => [l.id, l.label]));
  const emphasised = new Set([...steps.filter(s => s.mark === "cause" || s.mark === "key").map(s => s.n), ...(t.together?.steps ?? [])]);
  const lostAfter = t.stopped?.after;
  const nextOf = s => (s.next ?? (s.n < steps.length && s.n !== lostAfter ? [s.n + 1] : [])).map(x => Array.isArray(x) ? x : [x]);
  const seenText = s => s.same ? "shown in another trace" : s.seen === "run" ? "confirmed on a running system" : s.outside ? "outside code, not read" : "read from code";
  const sameLink = s => `[${s.same[0]}, step ${s.same[1]}](${encodeURI(s.same[0])}.md#step-${s.same[1]})`;
  const sections = [];   // [title, lines]: the "Jump to" line is made from the titles
  const section = (title, lines) => sections.push([title, lines]);

  // The design card comes first: what was agreed before the code, and where the code differs from it.
  if (t.kind === "change" && t.design) {
    const d = t.design, n = d.differs.length;
    section("The design, agreed first", [
      `Agreed before the code was written. ${n ? `Built differently in ${WORDS[n] ?? n} ${n === 1 ? "place" : "places"}, listed under the table.` : "Built as agreed."}`, "",
      d.point, "", ...fence(d.sketch, "text"), "",
      "| Part | State | Its job | Called by |", "|---|---|---|---|",
      ...d.parts.map(p => `| ${cell(p.name)} | ${p.state} | ${cell(p.job)} | ${cell(p.calledBy ?? "")} |`),
      ...(d.decided?.length ? ["", "**Decided:**", "", ...d.decided.map(([q, a]) => `- ${q} ${a}`)] : []),
      ...(n ? ["", "**Built differently:**", "", ...d.differs.map(x => `- ${x}`)] : []),
    ]);
  }

  section(`The path in ${WORDS[t.path.length]} sentences`, t.path.map((p, i) => `${i + 1}. ${p}`));

  // The trace: one table per part.
  const tables = [`${emphasised.size ? `Steps in **bold** ${t.kind === "bug" ? "answer the question" : "are the ones to remember"}. ` : ""}A step's number opens its card.`];
  t.parts.forEach((p, i) => {
    const mine = steps.filter(s => s.part === p.id);
    if (!mine.length) return;
    tables.push("", `### Part ${i + 1}: ${p.title}${p.time ? ` (${p.time})` : ""}`, "", "| # | What happens | Where |", "|---|---|---|");
    for (const s of mine) {
      const what = (emphasised.has(s.n) ? bold(s.what) : s.what) + (s.mark === "guard" ? (t.kind === "bug" ? " *(a check that should catch it)*" : " *(a check)*") : "");
      const span = spans.get(s.n);
      const where = s.where ? link(span.path, span.first, span.last)
        : s.same ? `Shown in ${sameLink(s)}: ${link(span.path, span.first, span.last)}`
        : `${s.outside.name}, outside this repository. Our nearest line: ${link(span.path, span.first)}`;
      tables.push(`| ${stepLink(s.n)} | ${cell(what)} | ${cell(where)} |`);
    }
    if (p.note) tables.push("", p.note);
    if (mine.some(s => s.n === lostAfter)) tables.push("", `**Not followed past step ${stepLink(lostAfter)}:** ${t.stopped.why}`);
  });
  if (t.leftOut) tables.push("", `**Left out:** ${t.leftOut}`);
  section("The trace", tables);

  if (t.together) section(`${stepsText(t.together.steps)} together ${t.kind === "bug" ? "cause" : "answer"} it`, [t.together.why]);
  if (t.follow) section(t.follow.title, [
    ...(t.follow.note ? [t.follow.note, ""] : []),
    `| ${t.follow.columns.map(cell).join(" | ")} |`, `|${t.follow.columns.map(() => "---").join("|")}|`,
    ...t.follow.rows.map(r => `| ${r.map(cell).join(" | ")} |`)]);
  const guards = steps.filter(s => s.mark === "guard" && s.misses);
  if (guards.length) section(t.kind === "bug" ? "Why the existing checks do not catch it" : "The checks on this path",
    guards.map(s => `- **Step ${stepLink(s.n)}: ${firstSentence(s.title ?? s.what)}.** ${s.misses}`));
  if (t.kind === "change") section("What the change touches", [
    `${t.change.what}. Changed lines carry a \`+\` in the cards.`, "",
    ...steps.filter(s => s.changed).map(s => `- **Step ${stepLink(s.n)}**, ${s.changed.length > 1 ? "lines" : "line"} ${andList(s.changed.map(String))}.${s.before ? ` Before: ${s.before}` : ""}`)]);
  if (t.parts.some(p => p.watch)) section("How to watch it live", [
    ...(steps.some(s => s.seen === "run") ? [] : ["Written from the code. None of this was run.", ""]),
    "| Part | Watch | Where to stop |", "|---|---|---|",
    ...t.parts.map((p, i) => [p, i]).filter(([p]) => p.watch || steps.some(s => s.part === p.id && s.stop)).map(([p, i]) => {
      const stops = steps.filter(s => s.part === p.id && s.stop).map(s => `Step ${stepLink(s.n)}, ${link(spans.get(s.n).path, s.stop[0])}: ${s.stop[1]}`);
      return `| ${i + 1}. ${cell(p.title)} | ${cell(p.watch ?? "")} | ${cell(stops.join("<br>"))} |`;
    })]);

  // The cards: the real lines of each step, with a note per line.
  const cards = ["One card per step. The numbers beside the code are the file's own line numbers."];
  t.parts.forEach((p, i) => {
    const mine = steps.filter(s => s.part === p.id);
    if (!mine.length) return;
    cards.push("", `### Cards for part ${i + 1}: ${p.title}`);
    for (const s of mine) {
      const span = spans.get(s.n), seen = seenText(s);
      cards.push("", `<a id="step-${s.n}"></a>`, `#### ${s.n} · ${s.title ?? firstSentence(s.what)} · ${laneLabel[s.lane]}`);
      if (s.same) {
        cards.push(`Shown in ${sameLink(s)}, with a note on each line: ${link(span.path, span.first, span.last)}`);
      } else if (s.outside) {
        cards.push(`*Outside this repository: ${s.outside.name}.* Our nearest line: ${link(span.path, span.first)} · ${seen}`);
        if (s.outside.what) cards.push("", s.outside.what);
      } else {
        cards.push(`${link(span.path, span.first, span.last)} · ${seen}`, "", ...code(span, t.kind === "change" ? new Set(s.changed ?? []) : null));
        const notes = Object.entries(s.notes ?? {}).sort((a, b) => a[0] - b[0]);
        if (notes.length) cards.push("", "| Line | What it does |", "|---|---|", ...notes.map(([k, v]) => `| ${k} | ${cell(v)} |`));
      }
      if (s.data) cards.push("", "Captured on the run:", "", ...fence(s.data.split("\n"), "text"));
      const foot = [];
      const to = nextOf(s).map(([n, when]) => `step ${stepLink(n)}${when ? ` (${when})` : ""}`).join(", or ");
      if (s.passes) foot.push(`**Hands on:** ${s.passes}${to ? ` → ${to}` : ""}`);
      else if (to && s.next) foot.push(`**Next:** ${to}`);
      if (s.n === lostAfter) foot.push(`**The path is lost here:** ${t.stopped.why}`);
      if (s.stop) foot.push(`**Stop here:** line ${s.stop[0]}, ${s.stop[1]}${s.stop[2] === "hit" ? " (seen to stop on a run)" : ""}`);
      if (foot.length) cards.push("", foot.join(" · "));
    }
  });
  section("The cards", cards);

  section("Check yourself", t.check.map((c, i) => Array.isArray(c)
    ? `${i + 1}. ${c[0]} *(${c[1].length > 1 ? "steps" : "step"} ${andList(c[1].map(stepLink))})*` : `${i + 1}. ${c}`));
  if (t.say) section("Say it in an interview", [t.say.join(" ")]);

  const count = `${steps.length} ${steps.length === 1 ? "step" : "steps"}`, tally = text => steps.filter(s => seenText(s) === text).length;
  const ran = tally("confirmed on a running system"), read = tally("read from code"), out = tally("outside code, not read"), shown = tally("shown in another trace");
  const how = (read === steps.length ? `${count}, all read from code` : ran === steps.length ? `${count}, all confirmed on a running system`
    : `${count}: ${andList([read && `${read} read from code`, out && `${out} outside the repository (not read)`, shown && `${shown} shown in another trace`, ran && `${ran} confirmed on a running system`].filter(Boolean))}`)
    + (ran ? "" : `. None was confirmed on a running system`) + (t.stopped ? `. The path is lost after step ${stepLink(lostAfter)}` : "");
  const others = [...new Set(steps.filter(s => s.same).map(s => s.same[0]))];
  const buildsOn = others.map(id => {
    const ns = steps.filter(s => s.same?.[0] === id).map(s => stepLink(s.n));
    return `[${id}](${encodeURI(id)}.md) (${ns.length > 1 ? "steps" : "step"} ${andList(ns)})`;
  });
  return [
    `<!-- Generated by trace-build.mjs from ${source}. Change the data and rebuild; edits here are overwritten. -->`, "",
    `# ${t.question}`, "", runLine(t.run), "", `**Answer.** ${t.answer}`, "",
    `Read at ${t.commit === "uncommitted" ? "an uncommitted working tree" : `commit \`${t.commit}\``}. ${how}.`, "",
    ...(buildsOn.length ? [`**Builds on** ${andList(buildsOn)}: read ${others.length > 1 ? "those" : "that"} first for the lines of those steps.`, ""] : []),
    `**Jump to:** ${sections.map(([title]) => `[${title}](#${slug(title)})`).join(" · ")}`,
    ...sections.flatMap(([title, lines]) => ["", `## ${title}`, "", ...lines]), "",
  ].join("\n");
}

function fence(lines, lang) {
  const ticks = "`".repeat(Math.max(3, ...lines.flatMap(l => l.match(/`{3,}/g) ?? []).map(m => m.length + 1)));
  return [ticks + lang, ...lines, ticks];
}
// The lines as they are in the file, with their numbers, moved left by the indentation they share.
function code(span, changed) {
  const text = span.lines.map(l => l.replace(/\t/g, "    "));
  const indent = Math.min(...text.filter(l => l.trim()).map(l => l.match(/^ */)[0].length), 200);
  const width = String(span.last).length;
  return fence(text.map((l, i) => {
    const n = span.first + i;
    return `${changed ? (changed.has(n) ? "+ " : "  ") : ""}${String(n).padStart(width)}  ${l.slice(indent)}`.trimEnd();
  }), LANG[extname(span.path).slice(1).toLowerCase()] ?? "text");
}

// The page's first line says whether the trace's command was run, and how it went. A trace nobody ran says so.
const at = run => run.at === "uncommitted" ? "on an uncommitted working tree" : `at commit \`${run.at}\``;
const sentence = s => /[.!?]$/.test(s) ? s : `${s}.`;
function runLine(run) {
  if (!obj(run) || !str(run.command)) return "**Not run.** This trace names no command that walks its path.";
  const lower = s => /^\p{Lu}\p{Ll}/u.test(s) ? s[0].toLowerCase() + s.slice(1) : s;
  const shows = str(run.shows) ? ` ${run.result === "passed" ? "A pass shows" : "A pass would show"} that ${lower(sentence(run.shows))}` : "";
  if (run.result === "passed") return `**Run: passed** ${at(run)}, ${run.on}. Command: \`${run.command}\`.${shows}`;
  if (run.result === "failed") return `**Run: failed** ${at(run)}, ${run.on}. Command: \`${run.command}\`.${shows}`;
  return `**Not run yet.** Command: \`${run.command}\`.${shows}`;
}

// ---- the reading order: the spine first, then each trace after every trace it links to, by name otherwise
const linksOf = t => (Array.isArray(t.steps) ? t.steps : []).map(s => obj(s) && Array.isArray(s.same) ? s.same[0] : null).filter(str);
export function tourOrder(traces) {
  const byId = new Map(traces.map(t => [t.id, t])), warnings = [], order = [], placed = new Set();
  const rest = [...traces].sort((a, b) => a.id < b.id ? -1 : a.id > b.id ? 1 : 0);
  const spines = rest.filter(t => t.spine === true);
  if (spines.length > 1) warnings.push(`${andList(spines.map(t => t.id))} are all marked spine; ${spines[0].id} is read first`);
  const place = t => { order.push(t); placed.add(t.id); };
  if (spines.length) {
    place(spines[0]);
    if (linksOf(spines[0]).length) warnings.push(`the spine, ${spines[0].id}, links to other traces; the trace read first shows its own lines`);
  }
  while (order.length < rest.length) {
    const next = rest.find(t => !placed.has(t.id) && linksOf(t).every(id => placed.has(id) || !byId.has(id)));
    if (next) { place(next); continue; }
    const left = rest.filter(t => !placed.has(t.id));
    warnings.push(`${andList(left.map(t => t.id))} link to each other in a circle, so they are listed by name`);
    left.forEach(place);
  }
  return { order, warnings };
}

// ---- the folder's index: every trace in the project, in the order to read them
export const INDEX_MARK = "<!-- Generated by trace-build.mjs: the list of traces in this folder. -->";
export function renderIndex(traces) {
  const { order } = tourOrder(traces);
  const steps = t => { const shown = linksOf(t).length; return shown ? `${t.steps.length - shown} new, ${shown} shown earlier` : `${t.steps.length}`; };
  const ran = t => !obj(t.run) || !str(t.run.command) ? "no command" : t.run.result === "passed" ? `passed ${at(t.run)}`
    : t.run.result === "failed" ? `**failed** ${at(t.run)}` : "not run";
  return [INDEX_MARK, "", "# Traces", "",
    "Read them in this order. Each page follows one request through the code to answer one question: the steps in order,",
    "the exact lines, and what each line does. A step that an earlier page shows is one line with a link to it, so each",
    "page after the first shows only what it adds.", "",
    "`/pipeline:trace run` runs every trace's command and records how it went; `/pipeline:trace tour` rebuilds this order",
    "after new traces arrive. `/pipeline:trace` writes the `.trace.json` beside each page; `trace-build.mjs` writes the page.", "",
    "| # | Trace | Kind | Steps | Run | Answer |", "|---|---|---|---|---|---|",
    ...order.map((t, i) => `| ${i + 1} | [${cell(t.question)}](${encodeURI(t.id)}.md)${t.spine === true && i === 0 ? " · **read first**" : ""} | ${t.kind} | ${steps(t)} | ${ran(t)} | ${cell(sentence(firstSentence(String(t.answer))))} |`), "",
  ].join("\n");
}

// ---- repeats: a step whose lines a trace earlier in the reading order already shows. `/pipeline:trace tour` turns
// these into `same` links. A step with `changed` lines stays: a change trace shows the lines it changes.
export function repeats(traces) {
  const { order } = tourOrder(traces), found = [], shownBefore = [];
  for (const t of order) {
    const mine = (Array.isArray(t.steps) ? t.steps : []).filter(s => obj(s) && Array.isArray(s.where));
    const shows = [];   // this trace's steps that stay: a later repeat links to one of them, never to a repeat
    for (const s of mine) {
      const [path, first, last = first] = s.where;
      const hit = s.changed === undefined && shownBefore.find(o => o.path === path && o.first <= last && first <= o.last);
      if (hit) found.push({ id: t.id, n: s.n, where: `${path}:${first}${last > first ? `-${last}` : ""}`, also: `${hit.id} step ${hit.n} (${hit.first}${hit.last > hit.first ? `-${hit.last}` : ""})`, same: [hit.id, hit.n] });
      else shows.push({ id: t.id, n: s.n, path, first, last });
    }
    shownBefore.push(...shows);
  }
  return found;
}
