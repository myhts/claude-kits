#!/usr/bin/env bash
# protected-paths.sh: keep Claude away from secrets and client data in this repository, by writing deny rules for
# reading into .claude/settings.json. /setup-project runs it after the human's OK; running it again only adds.
#   protected-paths.sh --suggest             list what looks like secrets or client data, by name only
#   protected-paths.sh [--dry-run] <entry>...
#   <entry>    what Claude must not read, written from the repository root:
#                client-data/        a folder: everything below it
#                config/keys.json    one file
#                .env  '*.pem'       a name or pattern with no slash: that name in any folder
#                '!.env.example'     an exception: a name that stays readable though a pattern covers it
#   --dry-run  print the rules it would add, and change nothing
# A rule stops Claude's file tools (Read, Edit, Write, Grep, Glob) and shell commands that name the file, such as
# cat. It doesn't stop a shell command that reads files without naming them (grep -r, a script): Claude Code's
# sandbox does that, from these same rules, when "sandbox": {"enabled": true} is set. Rules are written in the form
# both understand: **/name for a name in any folder, ./folder/** for a folder.
# --suggest never opens a file: it prints kind, entry and reason, separated by tabs, from file and folder names.
# It leaves out build output, dependencies, and data files in test folders.
# Adding never removes or rewrites a rule that is already there; exceptions are kept last, where they take effect.
# Needs jq. Written for macOS bash 3.2.
set -uo pipefail

usage() { echo "usage: protected-paths.sh --suggest | [--dry-run] <entry>..." >&2; exit 64; }
die() { echo "protected-paths: $*" >&2; exit 1; }

root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$PWD
cd "$root" || die "can't enter $root"

# ---- --suggest: names only ------------------------------------------------------------------------------------
found() {   # found <find tests...>: matching paths without the leading ./, build output and dependencies left out
  find . \( -name .git -o -name node_modules -o -name target -o -name build -o -name dist -o -name .gradle \
            -o -name .venv -o -name venv -o -name .next -o -name worktrees \) -prune -o \( "$@" \) -print 2>/dev/null \
    | sed 's|^\./||' | sort
}
some() {    # some <paths on stdin>: "2 found (a, b)", with at most three names
  awk '{ n++; if (n <= 3) s = s (n > 1 ? ", " : "") $0 } END { if (n) printf "%d found (%s%s)", n, s, (n > 3 ? ", ..." : "") }'
}

suggest() {
  local why pattern dir examples='-name .env.example -o -name .env.sample -o -name .env.template -o -name .env.dist'
  why=$(found -type f -name .env | some)
  printf 'default\t.env\t%s\n' "${why:-none yet; this is where secrets usually end up}"
  # shellcheck disable=SC2086
  why=$(found -type f -name '.env.*' ! \( $examples \) | some)
  printf 'default\t.env.*\t%s\n' "${why:-none yet}"
  # shellcheck disable=SC2086
  found -type f \( $examples \) | sed 's|.*/||' | sort -u | while read -r pattern; do
    printf 'default\t!%s\tstays readable: it holds names and placeholders, not values\n' "$pattern"
  done
  for pattern in '*.pem' '*.key' '*.p12' '*.pfx' '*.jks' '*.keystore' 'id_rsa' 'id_ed25519' '.netrc' \
                 'credentials.json' 'service-account*.json' 'kubeconfig'; do
    why=$(found -type f -name "$pattern" | some)
    [ -n "$why" ] && printf 'keys\t%s\t%s\n' "$pattern" "$why"
  done
  found -type d \( -iname client-data -o -iname customer-data -o -iname clients -o -iname customers -o -iname dumps \
                   -o -iname exports -o -iname backups -o -iname secrets -o -iname pii \) | while read -r dir; do
    printf 'folder\t%s/\ta folder with this name usually holds real data or secrets\n' "$dir"
  done
  found -type f \( -name '*.csv' -o -name '*.xlsx' -o -name '*.xls' -o -name '*.dump' -o -name '*.bak' \
                   -o -name '*.sql.gz' -o -name '*.sqlite' -o -name '*.parquet' \) \
    | grep -v -i -E '(^|/)(client-data|customer-data|clients|customers|dumps|exports|backups|secrets|pii|test|tests|__tests__|fixtures|testdata)/' \
    | awk '{ if (index($0, "/")) { sub(/\/[^\/]*$/, "/"); n[$0]++ } else print "maybe\t" $0 "\ta data file: real data, or invented?" }
           END { for (d in n) print "maybe\t" d "\t" n[d] " data file(s) here: real data, or invented?" }' | sort
  return 0
}

# ---- an entry becomes one rule ---------------------------------------------------------------------------------
rule_for() {   # rule_for <entry>: prints the rule, or stops with the reason
  local e=$1 neg=""
  case "$e" in '!'*) neg='!'; e=${e#!} ;; esac
  e=${e#./}
  case "$e" in
    ""|.|..|/*|"~"*|../*|*/../*|*/..) die "'$1' isn't a path inside this repository" ;;
    "*"|"**"|"**/*"|"**/"|"*/") die "'$1' would hide the whole repository" ;;
    *"("*|*")"*|*'"'*|*"\\"*|*" "*) die "'$1' has a character a rule can't hold: ( ) \" \\ or a space" ;;
  esac
  if [ -n "$neg" ]; then
    case "$e" in */*) die "'$1': an exception is a file name with no slash, such as '!.env.example'. A file inside a protected folder can't be reopened; protect the folder's other files one by one" ;; esac
    printf 'Read(!**/%s)\n' "$e"; return
  fi
  case "$e" in
    */) printf 'Read(./%s**)\n' "$e" ;;
    */*) if [ -d "$e" ]; then printf 'Read(./%s/**)\n' "$e"; else printf 'Read(./%s)\n' "$e"; fi ;;
    *) if [ -d "$e" ]; then printf 'Read(./%s/**)\n' "$e"; else printf 'Read(**/%s)\n' "$e"; fi ;;
  esac
}

# ---- arguments ---------------------------------------------------------------------------------------------------
dry=no mode=add entries=()
for a in "$@"; do
  case "$a" in
    --suggest) mode=suggest ;;
    --dry-run) dry=yes ;;
    --*) usage ;;
    *) entries+=("$a") ;;
  esac
done
if [ "$mode" = suggest ]; then [ ${#entries[@]} -eq 0 ] || usage; suggest; exit 0; fi
[ ${#entries[@]} -gt 0 ] || usage
command -v jq >/dev/null || die "needs jq (brew install jq)"

rules=()
for e in "${entries[@]}"; do
  r=$(rule_for "$e") || exit 1
  rules+=("$r")
done
add=$(printf '%s\n' "${rules[@]}" | jq -R . | jq -s -c .)

file=.claude/settings.json
if [ -f "$file" ]; then
  now=$(cat "$file")
  jq -e 'type == "object"' >/dev/null 2>&1 <<< "$now" || die "$file isn't a JSON object; fix it by hand first. Nothing was changed."
else
  now='{}'
fi

# Add what's missing, in the order given; then move the exceptions to the end, where they take effect.
next=$(jq --argjson add "$add" '
  (.permissions.deny // []) as $old
  | .permissions.deny = (reduce $add[] as $r ($old; if index($r) then . else . + [$r] end))
  | .permissions.deny |= (map(select(startswith("Read(!") | not)) + map(select(startswith("Read(!"))))
' <<< "$now") || die "couldn't work out the new $file. Nothing was changed."
added=$(jq -r --argjson old "$(jq -c '.permissions.deny // []' <<< "$now")" '.permissions.deny - $old | .[]' <<< "$next")

if [ -z "$added" ]; then
  echo "Nothing to add: every rule is already in $file."
elif [ "$dry" = yes ]; then
  echo "Would add to $file:"; sed 's/^/  /' <<< "$added"
else
  mkdir -p .claude || die "can't create .claude/"
  tmp=$(mktemp .claude/settings.json.XXXXXX) || die "can't write in .claude/"
  printf '%s\n' "$next" > "$tmp" && mv "$tmp" "$file" || { rm -f "$tmp"; die "couldn't write $file. Nothing was changed."; }
  echo "Added to $file:"; sed 's/^/  /' <<< "$added"
fi
echo "Rules against reading, now:"
jq -r '.permissions.deny // [] | .[] | select(startswith("Read("))' <<< "$( [ "$dry" = yes ] && echo "$now" || echo "$next" )" | sed 's/^/  /'
for e in "${entries[@]}"; do
  case "$e" in '!'*|*'*'*|*'?'*) ;; */*) [ -e "${e%/}" ] || echo "Note: nothing is at ${e%/} yet; the rule is there for when it is." ;; esac
done
exit 0
