#!/usr/bin/env bash
# Checks one rendered page against .github/rerender-expectations.txt.
#
#   .github/check-expectations.sh gallery/agent-specs.qmd
#
# Prints each expectation the page misses and exits 1 if there is one, or 2 if
# no page is given or the expectations file cannot be read. Run it after the page has rendered,
# from the repository root: it reads the page's executed markdown from _freeze/.
set -uo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: $0 <page.qmd>" >&2
  exit 2
fi
page=$1
expectations="${EXPECTATIONS:-.github/rerender-expectations.txt}"
freeze="_freeze/${page%.qmd}/execute-results/html.json"

if [ ! -r "$expectations" ]; then
  echo "cannot read $expectations"
  exit 2
fi

# A page without R chunks has no frozen output; only `forbid` checks can pass.
markdown=""
if [ -f "$freeze" ]; then
  markdown=$(jq -r '.result.markdown' "$freeze")
fi
# Every pair of consecutive lines, joined by a unit separator, for expressions
# that span two lines with `\n`.
sep=$'\x1f'
pairs=$(awk -v sep="$sep" 'NR > 1 { print prev sep $0 } { prev = $0 }' <<<"$markdown")

missed=0
while IFS= read -r line || [ -n "$line" ]; do
  line=${line%$'\r'}
  read -r target kind regex <<<"$line"
  case $target in "" | "#"*) continue ;; esac
  if [ "$target" != "$page" ] && [ "$target" != "*" ]; then
    continue
  fi
  shown=$regex
  text=$markdown
  if [[ $regex == *'\n'* ]]; then
    text=$pairs
    regex=${regex//'\n'/$sep}
  fi
  grep -qE -- "$regex" <<<"$text"
  status=$?
  if [ "$status" -gt 1 ]; then
    echo "$expectations: invalid expression for $target: $shown"
    missed=1
    continue
  fi
  case $kind in
    require)
      if [ "$status" -ne 0 ]; then
        echo "missing: $shown"
        missed=1
      fi
      ;;
    forbid)
      if [ "$status" -eq 0 ]; then
        echo "unexpected: $(grep -m 1 -oE -- ".{0,40}($regex).{0,40}" <<<"$text")"
        missed=1
      fi
      ;;
    *)
      echo "$expectations: unknown check '$kind' for $target"
      missed=1
      ;;
  esac
done <"$expectations"

exit "$missed"
