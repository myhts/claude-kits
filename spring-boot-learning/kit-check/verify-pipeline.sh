#!/usr/bin/env bash
# Proves the pipeline plugin:
#   1. upstream: kit-pipeline/upstream/ equals mattpocock/skills at the pinned commit, after our two substitutions
#   2. merge guard: the hook blocks merges, pushes to main, destructive git, skipped git hooks and deleted data, and
#      lets feature-branch pushes and ordinary clean-up through
#   3. plugins: `claude plugin validate` passes for the marketplace at the repo root
#   4. every plugin installs and loads its parts
#   5. /next: its script names the right next step for each state of a repo, a small project's slices and budget
#      included (gh is stubbed, so it runs offline)
#   6. protecting main: protect-main.sh sends the right ruleset, and only adds to one that exists (gh is stubbed too)
#   7. time and usage: usage.sh adds up a made-up session's replies, counts each once, and starts at the command
#   8. protected paths: protected-paths.sh turns each entry into the right rule, only adds, refuses entries that
#      aren't paths in the repository, and suggests from names without opening a file
#   9. trace tools: trace-build refuses a trace with a wrong line, a card or a trace that is too long, a step number
#      that doesn't exist and a run that was only read, and rebuilds the example to exactly the committed files;
#      trace-check names the step whose lines changed and rewrites nothing. A link to another trace's step lands on
#      one, a change trace stays at 8 steps of its own, its design card stays one screen, comes first on the page and
#      says whether the code differs from it, --run records passed or failed on the page's first line, the
#      reading order puts a trace after those it links to, and --repeats lists the steps an earlier trace shows
#  10. sizes: sizes.sh names the largest code files a change touches and how much each grew
# Nothing is installed or changed; step 1 only downloads public files into a temp folder.
#   ./verify-pipeline.sh                    run all checks
#   ./verify-pipeline.sh --update-upstream  rewrite kit-pipeline/upstream/ from the commit pinned in upstream.lock
#                                           (moving the pin is a deliberate change: edit upstream.lock, run this, review the diff)
set -euo pipefail
cd "$(dirname "$0")"
K=../kit-pipeline
fail() { echo "FAIL: $*" >&2; exit 1; }

# The only edits we make to upstream text. Everything else is byte-for-byte.
substitute() {
  sed -e 's/setup-matt-pocock-skills/setup-project/g' \
      -e 's/see the `code-review` skill/see the `code-reviewer` agent/g'
}

fetch_upstream() {   # $1 = destination folder
  local repo sha
  read -r repo sha < <(grep -v '^#' "$K/upstream.lock" | head -1)
  grep -v '^#' "$K/upstream.lock" | tail -n +2 | while read -r path; do
    local rel="${path#skills/*/}"            # skills/engineering/tdd/SKILL.md -> tdd/SKILL.md
    mkdir -p "$1/$(dirname "$rel")"
    curl -fsSL "https://raw.githubusercontent.com/$repo/$sha/$path" | substitute > "$1/$rel" \
      || fail "could not fetch $path at $sha"
    case "$rel" in *.sh) chmod +x "$1/$rel" ;; esac
  done
}

if [ "${1:-}" = "--update-upstream" ]; then
  rm -rf "$K/upstream" && mkdir -p "$K/upstream"
  fetch_upstream "$K/upstream"
  echo "kit-pipeline/upstream/ rewritten from upstream.lock; review the diff before committing"
  exit 0
fi

echo "== 1. upstream skills match the pinned commit"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fetch_upstream "$tmp"
diff -r "$tmp" "$K/upstream" > "$tmp.diff" 2>&1 || { cat "$tmp.diff"; rm -f "$tmp.diff"; fail "kit-pipeline/upstream/ differs from upstream"; }
rm -f "$tmp.diff"
echo "   $(find "$K/upstream" -name SKILL.md | wc -l | tr -d ' ') skills identical to $(grep -v '^#' "$K/upstream.lock" | head -1)"

echo "== 2. merge guard"
G="$K/hooks/merge-guard.sh"
blocked=(
  "gh pr merge 12 --squash"
  "git push origin main"
  "git push origin HEAD:main"
  "git push -u origin master"
  "git push --force origin feature/x"
  "git push -f"
  "git push origin +feature/x"
  "git checkout feature/x && git push origin main"
  "gh api -X PUT repos/o/r/pulls/7/merge"
  "git reset --hard HEAD~1"
  "git clean -fd"
  "git branch -D old"
  "git checkout ."
  "git restore ."
  "gh api -X DELETE repos/o/r/rulesets/5"
  "gh api -X PUT repos/o/r/rulesets/5 --input ruleset.json"
  "gh api --method=PATCH repos/o/r/branches/main/protection/required_status_checks -F strict=false"
  "gh api repos/o/r/rulesets -f name=x"
  "gh api -XDELETE repos/o/r/branches/main/protection"
  "gh api graphql -f query='mutation { deleteRepositoryRuleset(input: {repositoryRulesetId: \"x\"}) { clientMutationId } }'"
  "git commit --no-verify -m wip"
  "git commit -nm wip"
  "git commit -a -n"
  "git push --no-verify origin feature/x"
  "git merge --no-verify feature/y"
  "git -c core.hooksPath=/dev/null commit -m wip"
  "git rm .github/workflows/ci.yml"
  "rm .github/workflows/human-review.yml"
  "rm -rf ."
  "cd build && rm -rf *"
  "rm -rf .git"
  "sudo rm -rf /"
  'rm -fr "$HOME"'
  "if [ -d out ]; then rm -r ..; fi"
  "docker volume rm cargo_pgdata"
  "docker volume prune -f"
  "docker compose -p cargo down -v"
  "docker-compose down --volumes"
  "docker system prune -af"
  'psql -U app -c "DROP TABLE policies"'
  'docker exec pg psql -U app -c "truncate table quotes"'
  'echo "drop schema public cascade" | mysql shop'
  "dropdb cargo"
  "redis-cli FLUSHALL"
)
allowed=(
  "git push -u origin feature/42-borrow-a-copy"
  "git push origin feature/x"
  "gh pr create --draft --title t --body b"
  "gh pr view 12"
  "git status"
  "git commit -m 'Merge main into feature' "
  "git log --oneline main..HEAD"
  "echo main"
  "gh api repos/o/r/rulesets"
  "gh api repos/o/r/rules/branches/main"
  "gh api -X GET repos/o/r/rulesets -f per_page=100"
  "gh api repos/o/r/branches/main/protection --jq .required_status_checks"
  "gh api repos/o/r/issues/7/comments -f body=done"
  "gh api -X POST repos/o/r/issues/7/comments -f body='the rulesets and branch protection docs'"
  "git commit -m 'Say why --no-verify is blocked'"
  "git commit -am 'rm -rf . is now blocked'"
  "git commit -uno -m wip"
  "git push -n origin feature/x"
  "git rm docs/old-notes.md"
  "rm -rf target"
  "rm -rf node_modules/.cache build"
  'rm -rf "$tmp"/*'
  'rm -rf "$work"/'
  "rm notes.txt"
  "docker compose -p cargo down"
  "docker compose -p cargo up -d --volumes-from x"
  "docker volume ls"
  "docker run --rm -v data:/data alpine ls"
  "grep -rn 'DROP TABLE' backend/src/main/resources/db/migration"
  'psql -U app -c "select count(*) from policies"'
  "ls db/mysql/ && grep -c 'drop table' db/mysql/V1.sql"
  "truncate -s 0 app.log"
)
guard() {   # $1 = command; prints the hook's exit code. Runs against a throwaway repo on branch $branch.
  local rc=0
  jq -n --arg c "$1" '{tool_name:"Bash",tool_input:{command:$c}}' \
    | CLAUDE_PROJECT_DIR="$repo" "$G" >/dev/null 2>&1 || rc=$?
  echo "$rc"
}
repo=$(mktemp -d); trap 'rm -rf "$tmp" "$repo"' EXIT
git -C "$repo" init -q -b feature/x && git -C "$repo" commit -q --allow-empty -m init
for c in "${blocked[@]}"; do [ "$(guard "$c")" = 2 ] || fail "not blocked: $c"; done
for c in "${allowed[@]}"; do [ "$(guard "$c")" = 0 ] || fail "wrongly blocked: $c"; done
[ "$(guard "git push")" = 0 ] || fail "plain git push from a feature branch was blocked"
git -C "$repo" checkout -q -b main
[ "$(guard "git push")" = 2 ] || fail "plain git push from main was not blocked"
[ "$(guard "git push origin HEAD")" = 2 ] || fail "git push origin HEAD from main was not blocked"
[ "$(guard "rm -rf $repo")" = 2 ] || fail "deleting the whole project folder was not blocked"
echo "   $(( ${#blocked[@]} + 3 )) commands blocked, $(( ${#allowed[@]} + 1 )) allowed, as expected"

echo "== 3. plugin marketplace validates"
command -v claude >/dev/null || fail "claude CLI not found"
claude plugin validate ../.. 2>&1 | tail -5
claude plugin validate ../.. >/dev/null 2>&1 || fail "claude plugin validate reported errors"

echo "== 4. every plugin installs and loads its parts (throwaway HOME and project; your own config is untouched)"
sandbox=$(mktemp -d); trap 'rm -rf "$tmp" "$repo" "$sandbox"' EXIT
root="$(cd ../.. && pwd)"
mkdir -p "$sandbox/home" "$sandbox/proj" && git -C "$sandbox/proj" init -q
expect() {   # expect <plugin> <pattern...>: each pattern must appear in `claude plugin details`
  local p="$1" out; shift
  out=$(cd "$sandbox/proj" && HOME="$sandbox/home" claude plugin details "$p@kits" 2>&1)
  for pat in "$@"; do grep -qE "$pat" <<< "$out" || fail "$p: expected '$pat' in: $(grep -E 'Skills|Agents|Hooks|MCP' <<< "$out" | tr '\n' ' ')"; done
  echo "   $p: $(grep -E '^  (Skills|Agents)' <<< "$out" | sed -E 's/^  ([A-Za-z]+ \([0-9]+\)).*/\1/' | tr '\n' ' ')"
}
(cd "$sandbox/proj" && HOME="$sandbox/home" claude plugin marketplace add "$root" --scope project >/dev/null \
  && for p in pipeline spring e2e spring-ai spring-web; do HOME="$sandbox/home" claude plugin install "$p@kits" --scope project >/dev/null || exit 1; done) \
  || fail "a plugin did not install"
expect pipeline 'Skills \(29|[3-9][0-9]\)' 'Agents \(7\)' 'Hooks \(1\)' 'implement' 'next' 'event-storming' 'tdd' 'project-explorer' 'trace'
expect spring 'Skills \(8\)' 'spring-boot' 'build-templates'
expect e2e 'Agents \(1\)' 'e2e-tester' 'playwright'
expect spring-ai 'llm-engineering'
expect spring-web 'react-frontend'

echo "== 5. /next names the right step"
W="$(cd "$K" && pwd)/skills/next/where.sh"
nt=$(mktemp -d); trap 'rm -rf "$tmp" "$repo" "$sandbox" "$nt"' EXIT
bin=$nt/bin fix=$nt/fix proj=$nt/proj; mkdir -p "$bin" "$fix" "$proj"
cat > "$bin/gh" <<'GH'
#!/usr/bin/env bash
# Stands in for gh: answers each query where.sh makes from a fixture file.
case "$1 $2" in
  "repo view")  cat "$FIX/repo" ;;
  "pr list")    case "$*" in *"--state all"*) cat "$FIX/allprs" ;; *) cat "$FIX/prs" ;; esac ;;
  "issue list") case "$*" in *wayfinder:map*) cat "$FIX/maps" ;; *) cat "$FIX/issues" ;; esac ;;
  "run list")   cat "$FIX/runs" ;;
  "api repos/o/r/branches/main")       jq -c "$4" "$FIX/branch" ;;   # $3 is --jq, $4 its filter
  "api repos/o/r/rules/branches/main") jq -c "$4" "$FIX/rules" ;;
  *) exit 1 ;;
esac
GH
chmod +x "$bin/gh"
public='{"nameWithOwner":"o/r","defaultBranchRef":{"name":"main"},"visibility":"PUBLIC"}'
protected() {   # protected <check...>: the checks classic branch protection requires on main
  jq -n '{protection: {required_status_checks: {contexts: $ARGS.positional}}}' --args "$@" > "$fix/branch"; }
clear_fix() { local f; for f in prs allprs issues maps runs rules; do echo '[]' > "$fix/$f"; done
  echo "$public" > "$fix/repo"; protected human-review verify; }
cases=0 out=
next_is() {   # next_is <case> <step><TAB><start of the NEXT line's what-to-do>; leaves the whole output in $out
  local got; out=$(cd "$proj" && PATH="$bin:$PATH" FIX="$fix" "$W")
  got=$(awk -F'\t' '$1 == "NEXT" {print $2 "\t" $3}' <<< "$out")
  case "$got" in "$2"*) ;; *) fail "/next, $1: expected '$2', got: $out" ;; esac
  cases=$((cases + 1))
}
git -C "$proj" init -q -b main && git -C "$proj" commit -q --allow-empty -m init
clear_fix
sha=1111111111111111111111111111111111111111
spec='{"number":40,"title":"Reservations","body":"## Problem Statement\nx","parent":null,"subIssuesSummary":{"total":2,"completed":0},"blockedBy":{"nodes":[]}}'
t42='{"number":42,"title":"Reserve a title","body":"## What to build\nx","parent":{"number":40},"subIssuesSummary":{"total":0,"completed":0},"blockedBy":{"nodes":[]}}'
t43='{"number":43,"title":"Notify the member","body":"## What to build\nx","parent":{"number":40},"subIssuesSummary":{"total":0,"completed":0},"blockedBy":{"nodes":[{"number":42,"state":"OPEN"}]}}'
t44='{"number":44,"title":"Renew a loan","body":"## What to build\nx","parent":{"number":40},"subIssuesSummary":{"total":0,"completed":0},"blockedBy":{"nodes":[]}}'
pr='{"number":57,"title":"Reserve a title","url":"https://github.com/o/r/pull/57","headRefName":"ticket/42-reserve","headRefOid":"'$sha'","isDraft":false,"mergeable":"MERGEABLE","statusCheckRollup":[{"__typename":"CheckRun","name":"verify","status":"COMPLETED","conclusion":"SUCCESS"},{"__typename":"StatusContext","context":"human-review","state":"FAILURE"}],"comments":[],"closingIssuesReferences":[{"number":42}]}'
record() { echo "[{\"authorAssociation\":\"$1\",\"body\":\"<!-- human-review-record sha=$2 -->\"}]"; }

next_is "not set up" $'0\t/pipeline:setup-project'
mkdir -p "$proj/docs/agents" && printf -- '- **Default:** deliver\n- **Base branch:** main\n' > "$proj/docs/agents/stack.md"
git -C "$proj" add -A && git -C "$proj" commit -q -m card
next_is "nothing open" $'1\t/pipeline:grill-with-docs'
protected
next_is "not protected, before the setup reaches main" $'1\t/pipeline:grill-with-docs'
mkdir -p "$proj/.github/workflows" && touch "$proj/.github/workflows/human-review.yml"
git -C "$proj" add -A && git -C "$proj" commit -q -m checks
next_is "main not protected" $'0\t/pipeline:setup-project protect'
jq -c '.visibility = "PRIVATE"' <<< "$public" > "$fix/repo"
next_is "a private repo, not protected" $'1\t/pipeline:grill-with-docs'
echo "$public" > "$fix/repo"
echo '[{"type":"required_status_checks","parameters":{"required_status_checks":[{"context":"human-review","integration_id":15368}]}}]' > "$fix/rules"
next_is "main protected by a ruleset" $'1\t/pipeline:grill-with-docs'
clear_fix
jq -n "[$spec | .subIssuesSummary.total = 0]" > "$fix/issues"
next_is "a spec with no tickets" $'2\t/pipeline:to-tickets #40'
jq -n "[$spec | .subIssuesSummary.completed = 2]" > "$fix/issues"
next_is "a delivered spec" $'2\tClose spec #40, then /pipeline:retro'
jq -n "[$t43]" > "$fix/issues"
next_is "every ticket blocked" $'3\tLook at #42'
jq -n "[$spec, $t42, $t43]" > "$fix/issues"
next_is "a ready ticket" $'3\t/pipeline:implement #42'
jq -n "[$spec, $t42, $t43, $t44]" > "$fix/issues"
next_is "two ready tickets of a spec, deliver mode" $'3\t/pipeline:implement #42'
grep -q 'implement #40 builds its 2 ready tickets' <<< "$out" || fail "/next: no deliver-mode hint"
jq -n "[$spec, $t42, $t43]" > "$fix/issues"
jq -n "[$pr]" > "$fix/prs"
next_is "a PR to review" $'6\t/pipeline:human-review #57'
if grep -q 'implement #42' <<< "$out"; then fail "/next suggested a ticket that already has a PR"; fi
protected human-review
next_is "a PR check main doesn't require" $'6\t/pipeline:human-review #57'
grep -q $'^ALSO\t0\t/pipeline:setup-project protect\tPRs run verify,' <<< "$out" || fail "/next: an unrequired PR check isn't listed: $out"
printf -- '- **Checks not required:** e2e, verify\n' >> "$proj/docs/agents/stack.md"
next_is "a PR check left out on purpose" $'6\t/pipeline:human-review #57'
if grep -q 'PRs run verify' <<< "$out"; then fail "/next suggested a check the stack card leaves out"; fi
git -C "$proj" checkout -q docs/agents/stack.md
protected human-review verify
jq -n "[$pr | .comments = $(record OWNER 2222222)]" > "$fix/prs"
next_is "new commits since the review" $'6\t/pipeline:human-review #57'
grep -q 'new commits' <<< "$out" || fail "/next: a stale record didn't say 'new commits'"
jq -n "[$pr | .comments = $(record NONE $sha)]" > "$fix/prs"
next_is "a record by someone without write access" $'6\t/pipeline:human-review #57'
jq -n "[$pr | .comments = $(record OWNER $sha)]" > "$fix/prs"
next_is "reviewed and green" $'7\tPress Merge on PR #57'
jq -n "[$pr | .statusCheckRollup[0].conclusion = \"FAILURE\"]" > "$fix/prs"
next_is "a failing check" $'4\tFix PR #57'
jq -n "[$pr | .isDraft = true]" > "$fix/prs"
next_is "a draft PR" $'4\tFinish draft PR #57'
echo '[{"databaseId":9,"workflowName":"ci","status":"completed","conclusion":"failure","event":"push","url":"u9"},{"databaseId":8,"workflowName":"ci","status":"completed","conclusion":"success","event":"push","url":"u8"}]' > "$fix/runs"
next_is "main is red" $'8\tgh run view 9'
echo '[{"databaseId":10,"workflowName":"deploy","status":"waiting","conclusion":"","event":"push","url":"u10"}]' > "$fix/runs"
next_is "production waits for approval" $'9\tApprove production: u10'
clear_fix
echo '[{"number":57,"headRefName":"ticket/42-reserve","state":"MERGED"}]' > "$fix/allprs"
next_is "merged, and nothing deploys it" $'1\t/pipeline:grill-with-docs'
grep -q $'^ALSO\t9\t/pipeline:deploy' <<< "$out" || fail "/next: undeployed merged code isn't listed"
mkdir -p "$proj/.github/workflows" && touch "$proj/.github/workflows/deploy.yml"
git -C "$proj" add -A && git -C "$proj" commit -q -m deploy
echo '[{"number":30,"title":"Payments","subIssuesSummary":{"total":3,"completed":1}}]' > "$fix/maps"
next_is "an open wayfinder map" $'1\t/pipeline:wayfinder #30'
clear_fix
git -C "$proj" switch -q -c ticket/44-renew && git -C "$proj" commit -q --allow-empty -m wip
next_is "a ticket branch with no PR" $'3\tFinish ticket #44'
git -C "$proj" switch -q main && echo x > "$proj/stray.txt"
next_is "uncommitted files on main" $'3\tMove the changes on main'
echo "garbage" > "$fix/prs"
next_is "gh returns something other than JSON" $'3\tMove the changes on main'
grep -q '^WARN' <<< "$out" || fail "/next: bad JSON from gh didn't produce a WARN line"
# A small project: the plan is docs/scope.md. /next reads its slices, and its budget from Started.
clear_fix; rm "$proj/stray.txt"; git -C "$proj" branch -q -D ticket/44-renew
printf -- '- **Default:** deliver\n- **Base branch:** main\n- **Size:** small\n' > "$proj/docs/agents/stack.md"
git -C "$proj" add -A && git -C "$proj" commit -q -m small
next_is "small, no scope page" $'1\t/pipeline:setup-project scope <source>'
scope_page() {   # scope_page <box of slice 1> <of 2> <of 3>: commits the page with those boxes on main
  { printf -- '- **Budget:** 3 hours\n- **Started:** 2026-12-09T10:00Z\n\n## Slices\n\n'
    printf -- '- [%s] 1. Seed to stored page (rows 1, 3) · 60 min\n      Done when: a page is stored\n' "$1"
    printf -- '- [%s] 2. Follow links (row 2) · 45 min · after 1\n      Done when: each page is fetched once\n' "$2"
    printf -- '- [%s] 3. Retry and dead-letter (row 5) · 45 min · after 1 · cut first\n      Done when: a failure is kept\n' "$3"
  } > "$proj/docs/scope.md"
  git -C "$proj" add -A && git -C "$proj" commit -q -m scope; }
clock_is() { grep -qF "CLOCK"$'\t'"$1" <<< "$out" || fail "/next, the clock: expected '$1', got: $out"; }
started=1796810400                                          # 2026-12-09T10:00Z
export WHERE_NOW=$((started + 3600))
scope_page ' ' ' ' ' '
next_is "small, the first slice" $'3\t/pipeline:implement scope'
grep -q 'Slice 1, "Seed to stored page", is ready' <<< "$out" || fail "/next: the first slice isn't named: $out"
if grep -q 'also ready' <<< "$out"; then fail "/next offered a slice that comes after an open one: $out"; fi
clock_is "Budget 3 hours · 1 h 00 used · 2 h 00 left · 3 slices open, about 2 h 30 of work. That doesn't fit: cut slice 3,"
scope_page x ' ' ' '
next_is "small, two slices ready" $'3\t/pipeline:implement scope'
grep -q 'Slice 2, "Follow links", is ready.* 1 more slice also ready. In deliver mode' <<< "$out" || fail "/next: slices 2 and 3 aren't both ready: $out"
clock_is "Budget 3 hours · 1 h 00 used · 2 h 00 left · 2 slices open, about 1 h 30 of work."
if grep -q "doesn't fit" <<< "$out"; then fail "/next said work that fits doesn't: $out"; fi
jq -n "[$pr | .headRefName = \"slice/2-follow-links\"]" > "$fix/prs"
next_is "small, a slice in review" $'6\t/pipeline:human-review #57'
grep -q $'^ALSO\t3\t/pipeline:implement scope\tSlice 3,' <<< "$out" || fail "/next: slice 3 isn't offered beside the review of slice 2: $out"
clear_fix
git -C "$proj" switch -q -c slice/2-follow-links && git -C "$proj" commit -q --allow-empty -m wip && git -C "$proj" switch -q main
next_is "small, a slice branch with no PR" $'3\tFinish slice 2 on slice/2-follow-links'
git -C "$proj" branch -q -D slice/2-follow-links && git -C "$proj" branch -q slice/1-again
scope_page ' ' ' ' ' '
next_is "small, nothing can start" $'3\tLook at docs/scope.md'
git -C "$proj" branch -q -D slice/1-again
export WHERE_NOW=$((started + 12000))
scope_page x x x
next_is "small, every slice merged, not read as a whole" $'2\t/pipeline:implement whole'
perl -pi -e 's/^## Slices/- **Whole read:** not yet\n\n## Slices/' "$proj/docs/scope.md"; git -C "$proj" commit -qam "whole: not yet"
next_is "small, the whole read still to do" $'2\t/pipeline:implement whole'
perl -pi -e 's/not yet/1a2b3c4, 2026-12-16/' "$proj/docs/scope.md"; git -C "$proj" commit -qam "whole: read"
next_is "small, the whole was read" $'2\tRun the whole thing once'
clock_is "Budget 3 hours · 3 h 20 used, 20 min over · every slice is merged."
unset WHERE_NOW
echo "   $cases repo states, each with the expected next step"

echo "== 6. protect-main.sh"
P="$(cd "$K" && pwd)/skills/setup-project/protect-main.sh"
pt=$(mktemp -d); trap 'rm -rf "$tmp" "$repo" "$sandbox" "$nt" "$pt"' EXIT
mkdir -p "$pt/bin" "$pt/fix"
cat > "$pt/bin/gh" <<'GH'
#!/usr/bin/env bash
# Stands in for gh: answers protect-main.sh from fixture files, and keeps what it sends in $FIX/sent.
case "$*" in
  "repo view"*)               cat "$FIX/repo" ;;
  "api apps/github-actions"*) echo 15368 ;;
  "api -X "*)                 echo "$3 $4" > "$FIX/sent.to"; cat > "$FIX/sent"
                              jq '. + {id: 7, _links: {html: {href: "https://github.com/o/r/rules/7"}}}' "$FIX/sent" ;;
  *"/rulesets?"*)             cat "$FIX/rulesets" ;;
  *"/rulesets/7")             cat "$FIX/ruleset" ;;
  *"/protection")             [ -f "$FIX/classic" ] && echo '{}' ;;
  *) exit 1 ;;
esac
GH
chmod +x "$pt/bin/gh"
protect() { rm -f "$pt/fix/sent" "$pt/fix/sent.to"; (cd "$pt" && PATH="$pt/bin:$PATH" FIX="$pt/fix" "$P" "$@"); }
sent() { jq -c "$1" "$pt/fix/sent"; }
expect_sent() {   # expect_sent <case> <jq filter> <expected compact JSON>
  [ "$(sent "$2")" = "$3" ] || fail "protect-main, $1: $2 gave $(sent "$2"), expected $3"; }
admin='{"nameWithOwner":"o/r","viewerPermission":"ADMIN","defaultBranchRef":{"name":"main"}}'
echo "$admin" > "$pt/fix/repo"; echo '[]' > "$pt/fix/rulesets"
pin='"integration_id":15368'

out=$(protect --dry-run human-review) || fail "protect-main --dry-run failed: $out"
grep -q '^Would send: POST repos/o/r/rulesets$' <<< "$out" || fail "protect-main --dry-run printed: $out"
[ ! -f "$pt/fix/sent" ] || fail "protect-main --dry-run sent something"

out=$(protect verify human-review) || fail "protect-main failed: $out"
[ "$(cat "$pt/fix/sent.to")" = "POST repos/o/r/rulesets" ] || fail "protect-main sent to $(cat "$pt/fix/sent.to")"
expect_sent "new" '[.name, .target, .enforcement, .conditions.ref_name.include, .bypass_actors]' \
  '["claude-kits: main","branch","active",["~DEFAULT_BRANCH"],[]]'
expect_sent "new" '[.rules[].type]' '["deletion","non_fast_forward","pull_request","required_status_checks"]'
expect_sent "new" '.rules[] | select(.type == "pull_request") | .parameters.required_approving_review_count' 0
expect_sent "new" '.rules[] | select(.type == "required_status_checks") | .parameters' \
  '{"required_status_checks":[{"context":"human-review",'"$pin"'},{"context":"verify",'"$pin"'}],"strict_required_status_checks_policy":false}'
grep -q '^Required checks: human-review, verify$' <<< "$out" || fail "protect-main printed: $out"
if grep -q 'classic' <<< "$out"; then fail "protect-main mentioned a classic rule that isn't there"; fi

protect --strict human-review >/dev/null || fail "protect-main --strict failed"
expect_sent "strict" '.rules[] | select(.type == "required_status_checks") | .parameters.strict_required_status_checks_policy' true

# A ruleset that exists, which a human tightened: one approval, linear history, branches up to date.
echo '[{"id":8,"name":"something else"},{"id":7,"name":"claude-kits: main"}]' > "$pt/fix/rulesets"
cat > "$pt/fix/ruleset" <<'JSON'
{"id":7,"name":"claude-kits: main","target":"branch","enforcement":"active","source_type":"Repository",
 "conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},"bypass_actors":[],
 "rules":[{"type":"pull_request","parameters":{"required_approving_review_count":1,"dismiss_stale_reviews_on_push":true,
   "require_code_owner_review":false,"require_last_push_approval":false,"required_review_thread_resolution":false}},
  {"type":"required_status_checks","parameters":{"required_status_checks":[{"context":"human-review","integration_id":15368}],
   "strict_required_status_checks_policy":true}},
  {"type":"required_linear_history"}]}
JSON
touch "$pt/fix/classic"
out=$(protect human-review verify) || fail "protect-main on an existing ruleset failed: $out"
[ "$(cat "$pt/fix/sent.to")" = "PUT repos/o/r/rulesets/7" ] || fail "protect-main sent to $(cat "$pt/fix/sent.to")"
expect_sent "existing" '[.rules[].type]' \
  '["pull_request","required_status_checks","required_linear_history","deletion","non_fast_forward"]'
expect_sent "existing" '.rules[] | select(.type == "pull_request") | .parameters.required_approving_review_count' 1
expect_sent "existing" '.rules[] | select(.type == "required_status_checks") | .parameters' \
  '{"required_status_checks":[{"context":"human-review",'"$pin"'},{"context":"verify",'"$pin"'}],"strict_required_status_checks_policy":true}'
expect_sent "existing" 'has("id") or has("source_type")' false
grep -q 'classic branch protection rule' <<< "$out" || fail "protect-main didn't mention the classic rule: $out"

jq -c '.viewerPermission = "WRITE"' <<< "$admin" > "$pt/fix/repo"
if out=$(protect human-review 2>&1); then fail "protect-main ran without admin rights"; fi
grep -q 'needs admin rights' <<< "$out" || fail "protect-main without admin rights said: $out"
[ ! -f "$pt/fix/sent" ] || fail "protect-main sent something without admin rights"
if protect >/dev/null 2>&1; then fail "protect-main ran with no checks"; fi
echo "   6 cases: dry run, new, strict, an existing ruleset, no admin rights, no checks"

echo "== 7. usage.sh"
# A made-up session: one reply before the command (not counted), the command, a reply stored on two lines (counted
# once), a tool result that only quotes the command (not a new start), and three agents, one of them finished
# before the command.
ut=$(mktemp -d); trap 'rm -rf "$tmp" "$repo" "$sandbox" "$nt" "$pt" "$ut"' EXIT
U="$K/skills/implement/usage.sh"
us="$ut/projects/-some-project"; mkdir -p "$us/s1/subagents"
reply() {   # time, reply id, model, input, written to cache, read from cache, output
  jq -cn --arg t "2026-01-01T$1Z" --arg id "$2" --arg m "$3" --argjson i "$4" --argjson w "$5" --argjson r "$6" --argjson o "$7" \
    '{type:"assistant",timestamp:$t,message:{id:$id,model:$m,content:[{type:"text",text:"x"}],
      usage:{input_tokens:$i,cache_creation_input_tokens:$w,cache_read_input_tokens:$r,output_tokens:$o}}}'
}
prompt() { jq -cn --arg t "2026-01-01T$1Z" --arg c "$2" '{type:"user",timestamp:$t,message:{content:$c}}'; }
result() { jq -cn --arg t "2026-01-01T$1Z" --arg c "$2" '{type:"user",timestamp:$t,message:{content:[{type:"tool_result",content:$c}]}}'; }
typed='<command-message>pipeline:implement</command-message> <command-name>/pipeline:implement</command-name>'
{ prompt 09:00:00.000 "an earlier question"
  reply  09:00:05.000 m0 claude-opus-5-5 5000 5000 0 9000
  prompt 10:00:00.000 "$typed"
  reply  10:00:10.000 m1 claude-opus-5-5 100 900 0 50
  reply  10:00:10.500 m1 claude-opus-5-5 100 900 0 60
  result 10:00:20.000 "a file that mentions <command-name>/pipeline:implement</command-name>"
  reply  10:00:30.000 m2 claude-opus-5-5 10 0 1000 40
  echo '{"type":"api-request-blob","note":"other kinds of line are skipped"}'
} > "$us/s1.jsonl"
{ prompt 10:00:12.000 "review this"
  reply  10:01:12.000 a1 claude-sonnet-5-5 5 1995 0 300
  result 10:02:12.000 "ok"
  reply  10:03:12.000 a2 claude-sonnet-5-5 0 0 2600 700
} > "$us/s1/subagents/agent-aaa.jsonl"
{ prompt 10:00:12.000 "review this too"
  reply  10:01:12.000 b1 claude-sonnet-5-5 1000 0 0 600
} > "$us/s1/subagents/agent-bbb.jsonl"
{ prompt 09:00:10.000 "an older agent"
  reply  09:00:40.000 c1 claude-opus-5-5 7000 0 0 7000
} > "$us/s1/subagents/agent-ccc.jsonl"
echo '{"agentType":"pipeline:code-reviewer"}' > "$us/s1/subagents/agent-aaa.meta.json"
echo '{"agentType":"pipeline:code-reviewer"}' > "$us/s1/subagents/agent-bbb.meta.json"
echo '{"agentType":"general-purpose"}' > "$us/s1/subagents/agent-ccc.meta.json"
usage() {   # $1 = session id, $2 = command
  CLAUDE_CONFIG_DIR="$ut" CLAUDE_CODE_SESSION_ID="$1" USAGE_NOW="$(jq -n '"2026-01-01T10:30:00Z" | fromdateiso8601')" bash "$U" "$2"
}
out=$(usage s1 implement)
for line in \
  '**Time and usage:** 30 min on the clock since /implement was typed, 2 agents.' \
  '| this session | opus-5-5 | – | 1k | 1k | 100 |' \
  '| code-reviewer ×2 | sonnet-5-5 | 4 | 3k | 3k | 2k |' \
  '| **Total** | | 4 | 4k | 4k | 2k |'
do grep -qxF -- "$line" <<< "$out" || fail "usage.sh: missing line: $line
$out"; done
out=$(usage s1 human-review)
grep -qF '90 min on the clock in this session (no /human-review line was found), 3 agents.' <<< "$out" || fail "usage.sh, whole session: $out"
grep -qxF '| this session | opus-5-5 | – | 11k | 1k | 9k |' <<< "$out" || fail "usage.sh, whole session: $out"
out=$(usage no-such-session implement) || fail "usage.sh must exit 0 when it has nothing to read"
[[ "$out" == "Time and usage: not available"* ]] || fail "usage.sh without a session said: $out"
echo "   3 cases: counted from the command, the whole session, no session record"

echo "== 8. protected-paths.sh"
# The rules it writes are tried against a live Claude in verify-protected-paths.sh; here, offline, the script itself:
# each entry becomes the right rule, adding keeps what is there, bad entries are refused, and --suggest reads names only.
PP="$(cd "$K" && pwd)/skills/setup-project/protected-paths.sh"
pp=$(mktemp -d); trap 'chmod -R u+rwx "$pp" 2>/dev/null; rm -rf "$tmp" "$repo" "$sandbox" "$nt" "$pt" "$ut" "$pp"' EXIT
mkdir -p "$pp/p/client-data" "$pp/p/services/api" "$pp/p/keys/prod" && git -C "$pp/p" init -q
protected() { (cd "$pp/p" && bash "$PP" "$@" 2>&1); }
denied() { jq -c '.permissions.deny' "$pp/p/.claude/settings.json"; }

rules=0
while IFS='|' read -r entry rule; do
  out=$(protected --dry-run "$entry") || fail "protected-paths --dry-run $entry failed: $out"
  grep -qxF "  $rule" <<< "$out" || fail "protected-paths: $entry should give $rule, got: $out"
  rules=$((rules + 1))
done <<'ENTRIES'
.env|Read(**/.env)
.env.*|Read(**/.env.*)
*.pem|Read(**/*.pem)
!.env.example|Read(!**/.env.example)
client-data/|Read(./client-data/**)
client-data|Read(./client-data/**)
./client-data/|Read(./client-data/**)
keys/prod|Read(./keys/prod/**)
exports/|Read(./exports/**)
config/keys.json|Read(./config/keys.json)
services/api/.env|Read(./services/api/.env)
ENTRIES
[ ! -e "$pp/p/.claude" ] || fail "protected-paths --dry-run wrote something"

# Into a settings file that already has plugins, an allow list, another deny rule and an exception written first.
mkdir "$pp/p/.claude"
echo '{"enabledPlugins":{"pipeline@kits":true},"permissions":{"allow":["Bash(ls:*)"],"deny":["Read(!**/.env.example)","Read(./.env)","Bash(rm:*)"]}}' > "$pp/p/.claude/settings.json"
out=$(protected .env '.env.*' client-data/ '*.pem') || fail "protected-paths failed: $out"
[ "$(denied)" = '["Read(./.env)","Bash(rm:*)","Read(**/.env)","Read(**/.env.*)","Read(./client-data/**)","Read(**/*.pem)","Read(!**/.env.example)"]' ] \
  || fail "protected-paths wrote: $(denied)"
[ "$(jq -c '[.enabledPlugins, .permissions.allow]' "$pp/p/.claude/settings.json")" = '[{"pipeline@kits":true},["Bash(ls:*)"]]' ] \
  || fail "protected-paths changed other settings"
before=$(cat "$pp/p/.claude/settings.json")
out=$(protected .env client-data/) || fail "protected-paths, second run, failed: $out"
grep -q '^Nothing to add' <<< "$out" || fail "protected-paths, second run, said: $out"
[ "$(cat "$pp/p/.claude/settings.json")" = "$before" ] || fail "protected-paths, second run, changed the file"

refused=0
for bad in / . .. '*' '**' '**/*' ../x '~/x' /etc/passwd 'a b' 'x)' '!client-data/x.csv'; do
  if out=$(protected "$bad" .env); then fail "protected-paths accepted '$bad'"; fi
  refused=$((refused + 1))
done
[ "$(cat "$pp/p/.claude/settings.json")" = "$before" ] || fail "protected-paths changed the file on a refused entry"
if protected >/dev/null; then fail "protected-paths ran with no entry"; fi
echo 'not json' > "$pp/p/.claude/settings.json"
if out=$(protected .env); then fail "protected-paths wrote into a broken settings file"; fi
[ "$(cat "$pp/p/.claude/settings.json")" = 'not json' ] || fail "protected-paths changed a broken settings file"

# --suggest goes by names: the files can't be opened at all, and it still lists them.
rm -rf "$pp/p/.claude"
mkdir -p "$pp/p/exports/2026" "$pp/p/data" "$pp/p/src/test/resources" "$pp/p/node_modules/x"
touch "$pp/p/.env" "$pp/p/services/api/.env" "$pp/p/.env.local" "$pp/p/.env.example" "$pp/p/keys/prod/server.pem" \
      "$pp/p/client-data/a.csv" "$pp/p/data/b.csv" "$pp/p/report.xlsx" "$pp/p/src/test/resources/t.csv" "$pp/p/node_modules/x/.env"
chmod 000 "$pp/p/.env" "$pp/p/services/api/.env" "$pp/p/.env.local" "$pp/p/keys/prod/server.pem" "$pp/p/client-data/a.csv" "$pp/p/data/b.csv" "$pp/p/report.xlsx"
out=$(protected --suggest) || fail "protected-paths --suggest failed: $out"
tab=$(printf '\t')
for line in "default${tab}.env${tab}2 found (.env, services/api/.env)" "default${tab}.env.*${tab}1 found (.env.local)" \
            "default${tab}!.env.example${tab}" "keys${tab}*.pem${tab}1 found (keys/prod/server.pem)" \
            "folder${tab}client-data/${tab}" "maybe${tab}data/${tab}1 data file" "maybe${tab}report.xlsx${tab}"; do
  grep -qF -- "$line" <<< "$out" || fail "protected-paths --suggest: missing '$line' in: $out"
done
if grep -q -E 'node_modules|src/test' <<< "$out"; then fail "protected-paths --suggest listed dependencies or test data: $out"; fi
[ ! -e "$pp/p/.claude" ] || fail "protected-paths --suggest wrote something"
echo "   $rules entries to rules, $refused refused, adding twice changes nothing, --suggest lists unreadable files by name"

echo "== 9. trace tools"
# A trace with one wrong link is worse than none, so trace-build refuses what a reader would trip over, and the
# committed example is exactly what it writes. When the code moves under a trace, trace-check names the step.
command -v node >/dev/null || fail "node not found (the trace tools need Node 22 or newer)"
TR="$(cd "$K" && pwd)/skills/trace"
TB="$TR/tools/trace-build.mjs" TC="$TR/tools/trace-check.mjs" EX="$TR/example"
out=$(node "$TB" "$EX/docs/traces" --repo "$EX" --check 2>&1) || fail "the committed example is not what trace-build writes: $out"
out=$(node "$TC" --repo "$EX" 2>&1) || fail "trace-check on the untouched example: $out"
grep -q 'every step still matches the code' <<< "$out" || fail "trace-check on the untouched example said: $out"

tw=$(mktemp -d); trap 'chmod -R u+rwx "$pp" 2>/dev/null; rm -rf "$tmp" "$repo" "$sandbox" "$nt" "$pt" "$ut" "$pp" "$tw"' EXIT
cp -R "$EX" "$tw/p"
T="$tw/p/docs/traces/retry-second-order.trace.json" M="$tw/p/docs/traces/retry-second-order.md"
cp "$T" "$tw/base.json"
build() { node "$TB" "$T" --repo "$tw/p" "$@" 2>&1; }

refused=0
refuse() {   # refuse <jq edit of the example> <what the error must say>
  jq "$1" "$tw/base.json" > "$T"
  if out=$(build); then fail "trace-build accepted: $1"; fi
  grep -qF -- "$2" <<< "$out" || fail "trace-build refused '$1' without saying '$2': $out"
  refused=$((refused + 1))
}
refuse '.steps[0].where[0] = "src/orders/Gone.ts"'                                'does not exist in the repository'
refuse '.steps[0].where[0] = "../elsewhere.ts"'                                   'stays inside it'
refuse '.steps[0].where = ["src/orders/OrderController.ts", 20, 40]'              'past the end of the file (24 lines)'
refuse '.steps[2].where = ["src/orders/orderStore.ts", 3, 21] | del(.steps[2].notes)' 'a card holds at most 12'
refuse '.steps as $s | .steps = [range(1; 22) | . as $i | $s[0] | .n = $i]'       '21 steps; a trace holds at most 20'
refuse 'del(.steps[1].where)'                                                     'needs exactly one of'
refuse '.steps[1].outside = {name: "a library", near: ["src/orders/rateLimit.ts", 7]}' 'needs exactly one of'
refuse '.steps[1].next = [12]'                                                    'next names step 12, which does not exist'
refuse '.together.steps = [2, 9]'                                                 'together: names step 9, which does not exist'
refuse '.check[0] = ["A question", [30]]'                                         'check: names step 30, which does not exist'
refuse '.steps[1].stop += ["hit"]'                                                'Only a run can show that'
refuse '.steps[1].data = "orderId=o-aaa"'                                         'only with seen: run'
refuse '.steps[1].notes["30"] = "a note on a line of another step"'               'the note on line 30 is outside 16-17'
refuse '.steps[3].stop = [22, "nothing"]'                                         'stop line 22 is blank'
refuse 'del(.together)'                                                           'a bug trace names the steps that cause it together'
refuse '.kind = "change"'                                                         'a change trace needs change.what'
refuse '.id = "another-name"'                                                     'must match the file name'
cmp -s "$M" "$EX/docs/traces/retry-second-order.md" || fail "trace-build wrote the reading of a trace it refused"

accept() {   # accept <jq edit of the example> <a line the reading must then hold>
  jq "$1" "$tw/base.json" > "$T"
  out=$(build) || fail "trace-build refused: $1: $out"
  grep -qF -- "$2" "$M" || fail "after '$1' the reading has no '$2'"
}
accept '.kind = "how" | del(.together) | .steps |= map(del(.misses))' '## How to watch it live'
if grep -q 'together' "$M"; then fail "a trace without together still wrote that section"; fi
accept '.kind = "change" | .change = {what: "PR 31: one order for one key"} | .steps[1].changed = [17] | .steps[1].before = "The id was random."' \
  '+ 17  const orderId = newOrderId();'
grep -qF -- '- **Step [2](#step-2)**, line 17. Before: The id was random.' "$M" || fail "the change section is missing its step: $(grep -A3 'What the change touches' "$M")"
accept '.steps[1].seen = "run" | .steps[1].stop += ["hit"] | .steps[1].data = "key=k-1 orderId=o-aaa"' \
  '8 steps: 6 read from code, 1 outside the repository (not read) and 1 confirmed on a running system.'
grep -qF 'seen to stop on a run' "$M" || fail "a breakpoint that was hit is not shown as hit"
accept '.steps[3].next = [[5, "the job is queued"], [8, "the queue is down"]]' \
  '→ step [5](#step-5) (the job is queued), or step [8](#step-8) (the queue is down)'
accept '.stopped = {after: 4, why: "no worker in this repository takes the job"}' \
  '**The path is lost here:** no worker in this repository takes the job'
grep -qF 'The path is lost after step [4](#step-4).' "$M" || fail "a trace that lost the path does not say so at the top"
if grep -qF '→ step [5](#step-5)' "$M"; then fail "the step the path was lost after still points at the next step"; fi

# The code moves under the trace: one line of step 2 changes.
cp "$tw/base.json" "$T" && build >/dev/null || fail "the copy of the example did not build"
C="$tw/p/src/orders/OrderController.ts"
sed 's/newOrderId();/newOrderId(key);/' "$C" > "$C.new" && mv "$C.new" "$C"
if out=$(node "$TC" --repo "$tw/p" 2>&1); then fail "trace-check missed an edited line: $out"; fi
grep -qE '^retry-second-order +step 2 +src/orders/OrderController.ts:16-17 +changed since 3f2a9c1$' <<< "$out" || fail "trace-check said: $out"
[ "$(grep -c '^retry-second-order' <<< "$out")" = 1 ] || fail "trace-check named more than the one step: $out"
cmp -s "$T" "$tw/base.json" || fail "trace-check rewrote the trace"
if out=$(build); then fail "trace-build built a trace whose lines had changed"; fi
grep -qF 'step 2: the lines at src/orders/OrderController.ts:16-17 changed after this step was written' <<< "$out" || fail "trace-build on changed lines said: $out"
out=$(build --rehash) || fail "trace-build --rehash failed: $out"
grep -qF '17  const orderId = newOrderId(key);' "$M" || fail "after --rehash the reading still shows the old line"
node "$TC" --repo "$tw/p" >/dev/null || fail "trace-check still reports a step after --rehash"

# The change trace: three steps of its own, three that link to the bug trace. A link must land on a step that shows
# lines, and a change trace stays short.
L="$tw/p/docs/traces/limit-orders-per-customer.trace.json" LM="$tw/p/docs/traces/limit-orders-per-customer.md"
cp "$L" "$tw/change.json"
buildc() { node "$TB" "$L" --repo "$tw/p" "$@" 2>&1; }
refusec() {   # refusec <jq edit of the change trace> <what the error must say>
  jq "$1" "$tw/change.json" > "$L"
  if out=$(buildc); then fail "trace-build accepted: $1"; fi
  grep -qF -- "$2" <<< "$out" || fail "trace-build refused '$1' without saying '$2': $out"
  refused=$((refused + 1))
}
refusec '.steps[3].same = ["gone-trace", 2]'                                 'gone-trace, which is not a trace in this folder'
refusec '.steps[3].same = ["retry-second-order", 30]'                        'same names step 30 of retry-second-order, which does not exist'
refusec '.steps[3].where = ["src/orders/OrderController.ts", 16, 17]'       'needs exactly one of'
refusec '.steps[3].notes = {"16": "a note"}'                                 'a `same` step has none'
refusec '.steps as $s | .steps = [range(1; 10) | . as $i | $s[0] | .n = $i]' '9 steps with lines of their own; a change trace holds at most 8'
refusec '.run.result = "passed"'                                             'a result needs at'
refusec '.spine = "yes"'                                                     'true on the one trace to read first'
# The design card is one screen, and it always says whether the code differs from it.
refusec 'del(.design.differs)'                                               'differs lists what was built differently from the card'
refusec 'del(.design.point)'                                                 'point is one sentence'
refusec '.design.sketch = [range(0; 13) | "line"]'                           'the sketch has 13 lines; a design card holds at most 12'
refusec '.design.parts[0].state = "maybe"'                                   'state is one of new, changed, as is'
refusec '.design.parts as $p | .design.parts = [range(0; 9) | $p[0]]'        '9 parts; a design card holds at most 8'
refusec '.design.decided = [range(0; 6) | ["A question?", "An answer."]]'    '6 decisions; a design card asks at most 5'
cp "$tw/change.json" "$L"
buildc >/dev/null || fail "the change trace with its design card did not build"
grep -qF '## The design, agreed first' "$LM" && grep -qF 'Built differently in one place' "$LM" || fail "the design card is not on the change trace's page"
[ "$(grep -n '^## ' "$LM" | head -1 | cut -d: -f2-)" = '## The design, agreed first' ] || fail "the design card is not the page's first section"
jq '.design.differs = []' "$tw/change.json" > "$L" && buildc >/dev/null || fail "a design card built as agreed did not build"
grep -qF 'Built as agreed.' "$LM" || fail "a card built as agreed does not say so"
if grep -qF '**Built differently:**' "$LM"; then fail "a card built as agreed still lists differences"; fi
jq 'del(.design)' "$tw/change.json" > "$L" && buildc >/dev/null || fail "a change trace without a design card did not build"
if grep -qF 'The design, agreed first' "$LM"; then fail "a trace without a design card still wrote that section"; fi
cp "$tw/change.json" "$L"

# --run runs the command from the repository root and records the result on the page's first line.
jq '.run = {command: "test -f src/orders/rateLimit.ts", shows: "the file is there"}' "$tw/change.json" > "$L"
out=$(buildc --run) || fail "trace-build --run with a passing command failed: $out"
grep -qF '**Run: passed** on an uncommitted working tree' "$LM" || fail "a passed run is not on the page: $(sed -n 3,5p "$LM")"
[ "$(jq -r .run.result "$L")" = passed ] || fail "trace-build --run did not record the result in the data"
jq '.run = {command: "echo the reason it failed; exit 3"}' "$tw/change.json" > "$L"
if out=$(buildc --run); then fail "trace-build --run passed a command that exits 3"; fi
grep -qF 'FAILED (exit code 3)' <<< "$out" && grep -qF '| the reason it failed' <<< "$out" || fail "a failed run did not show its exit code and output: $out"
grep -qF '**Run: failed**' "$LM" || fail "a failed run is not on the page"
cp "$tw/change.json" "$L" && buildc >/dev/null || fail "the change trace did not build again"
grep -qF '**Not run yet.** Command:' "$LM" || fail "a trace that was never run does not say so first"

# The reading order: a trace comes after every trace it links to, whatever its name; the spine comes first.
R="$tw/p/docs/traces/README.md"
jq 'del(.spine)' "$tw/base.json" > "$T" && node "$TB" "$tw/p/docs/traces" --repo "$tw/p" --rehash >/dev/null 2>&1 || fail "the folder did not build"
grep -qE '^\| 1 \| \[Why does a retry' "$R" || fail "a trace was listed before the trace it links to: $(grep '^| [0-9]' "$R")"
grep -qF '3 new, 3 shown earlier' "$R" || fail "the index does not say how many steps are shown earlier"
out=$(node "$TC" --repo "$tw/p" --repeats 2>&1) && grep -qF 'No step repeats' <<< "$out" || fail "--repeats on the example: $out"
jq '.steps[3] = (.steps[3] | del(.same) | .where = ["src/orders/OrderController.ts", 16, 17] | .notes = {"17": "the id"})' "$tw/change.json" > "$L"
out=$(node "$TC" --repo "$tw/p" --repeats 2>&1)
grep -qE '^limit-orders-per-customer +step 4 +src/orders/OrderController.ts:16-17 +also in retry-second-order step 2' <<< "$out" || fail "--repeats missed a repeated step: $out"
cp "$tw/change.json" "$L" && rm "$T"
if out=$(node "$TC" --repo "$tw/p" 2>&1); then fail "trace-check missed links to a trace that is gone"; fi
[ "$(grep -c 'links to a trace that is gone' <<< "$out")" = 3 ] || fail "trace-check on links to a deleted trace said: $out"
cp "$tw/base.json" "$T" && build --rehash >/dev/null || fail "the bug trace did not build again"

# A README.md in the folder that a person wrote is left alone.
echo "# Our own notes" > "$tw/p/docs/traces/README.md"
out=$(build) || fail "trace-build failed beside a hand-written README: $out"
[ "$(cat "$tw/p/docs/traces/README.md")" = "# Our own notes" ] || fail "trace-build overwrote a hand-written README.md"
echo "   the example rebuilds to the committed files, $refused broken traces refused, 5 variants built, a changed line is reported and nothing is rewritten"
echo "   links land on a step that shows lines, a run is recorded passed or failed, the reading order follows the links"

echo "== 10. sizes.sh"
# One line with the largest code files a change touches and their growth. A document, a lockfile and a trace are longer
# than the code here, and none of them may appear.
zt=$(mktemp -d); trap 'chmod -R u+rwx "$pp" 2>/dev/null; rm -rf "$tmp" "$repo" "$sandbox" "$nt" "$pt" "$ut" "$pp" "$tw" "$zt"' EXIT
Z="$(cd "$K" && pwd)/skills/human-review/sizes.sh"
zgit() { git -C "$zt" -c user.name=t -c user.email=t@example.com "$@"; }
zgit init -q -b main && mkdir -p "$zt/web/src" "$zt/docs/traces"
seq 180 > "$zt/web/src/App.tsx"; seq 50 > "$zt/web/src/api.ts"; seq 90 > "$zt/web/src/Old.tsx"; zgit add -A; zgit commit -qm base
zgit switch -qc change
seq 243 > "$zt/web/src/App.tsx"; seq 40 > "$zt/web/src/api.ts"; seq 452 > "$zt/web/src/App.css"; rm "$zt/web/src/Old.tsx"
seq 900 > "$zt/README.md"; seq 900 > "$zt/web/package-lock.json"; seq 900 > "$zt/docs/traces/a.ts"; zgit add -A; zgit commit -qm change
out=$(cd "$zt" && bash "$Z" main change)
[ "$out" = 'Largest files: `web/src/App.css` 452 lines (new) · `web/src/App.tsx` 243 lines (+63) · `web/src/api.ts` 40 lines (-10)' ] \
  || fail "sizes.sh said: $out"
out=$(cd "$zt" && bash "$Z" change change); grep -q 'touches no code files' <<< "$out" || fail "sizes.sh with no change said: $out"
out=$(cd "$zt" && bash "$Z" main gone); grep -q 'not available (gone' <<< "$out" || fail "sizes.sh with an unknown commit said: $out"
echo "   3 cases: growth, new and smaller files in order; no code files; a commit that isn't here"

echo "OK: pipeline plugin verified"
