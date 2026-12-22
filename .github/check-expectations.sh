#!/usr/bin/env bash
# Checks one rendered page against .github/rerender-expectations.txt.
#
#   .github/check-expectations.sh gallery/agent-specs.qmd
#
# Prints each expectation the page misses and exits 1 if there is one. Run it
# after the page has rendered, from the repository root: it reads the page's
# executed markdown from _freeze/.
set -uo pipefail

page=$1
expectations="${EXPECTATIONS:-.github/rerender-expectations.txt}"
freeze="_freeze/${page%.qmd}/execute-results/html.json"

# A page without R chunks has no frozen output; only `forbid` checks can pass.
markdown=""
if [ -f "$freeze" ]; then
  markdown=$(jq -r '.result.markdown' "$freeze")
fi

missed=0
while read -r target kind regex; do
  case $target in "" | "#"*) continue ;; esac
  if [ "$target" != "$page" ] && [ "$target" != "*" ]; then
    continue
  fi
  case $kind in
    require)
      if ! grep -qE -- "$regex" <<<"$markdown"; then
        echo "missing: $regex"
        missed=1
      fi
      ;;
    forbid)
      if grep -qE -- "$regex" <<<"$markdown"; then
        echo "unexpected: $(grep -m 1 -oE -- ".{0,40}($regex).{0,40}" <<<"$markdown")"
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
