#!/usr/bin/env bash
# One line for a review: the largest code files a change touches, how long each is now, and how much it grew. A diff
# shows what was added; it never shows that a file has been growing for five pull requests.
#   bash sizes.sh <base> <head>      two commits, branches or ids that exist locally
# Documents, data, lockfiles, traces, snapshots and binary files are left out. Changes nothing.
set -euo pipefail
[ $# -eq 2 ] || { echo "usage: sizes.sh <base> <head>" >&2; exit 2; }
for c in "$1" "$2"; do
  git rev-parse -q --verify "$c^{commit}" >/dev/null || { echo "Largest files: not available ($c isn't in this clone; fetch it first)."; exit 0; }
done
from=$(git merge-base "$1" "$2" 2>/dev/null || echo "$1")
lines() { git show "$1:$2" 2>/dev/null | wc -l | tr -d ' '; }
rows=$(git diff --numstat --no-renames --diff-filter=d "$from" "$2" | while IFS=$'\t' read -r add _ path; do
  [ "$add" != - ] || continue
  case $path in
    *.md|*.mdx|*.adoc|*.txt|*.json|*.jsonc|*.lock|*.lockb|*.sum|*-lock.yaml|*.snap|*.svg|*.csv|*.map|*.min.*|*/generated/*|docs/traces/*) continue ;;
  esac
  printf '%s\t%s\t%s\n' "$(lines "$2" "$path")" "$(lines "$from" "$path")" "$path"
done | sort -t$'\t' -k1,1nr | head -5)
[ -n "$rows" ] || { echo "Largest files: this change touches no code files."; exit 0; }
out=""
while IFS=$'\t' read -r now before path; do
  if ! git cat-file -e "$from:$path" 2>/dev/null; then how="new"
  elif [ "$now" -ge "$before" ]; then how="+$((now - before))"
  else how="$((now - before))"; fi
  out="$out${out:+ · }\`$path\` $now lines ($how)"
done <<< "$rows"
echo "Largest files: $out"
