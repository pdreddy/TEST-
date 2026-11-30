#!/usr/bin/env bash
# Desk guard: blocks the live Alpaca host and shell writes into risk/.
# Runs as a PreToolUse hook on Bash and WebFetch. Exit 2 = block.
input=$(cat)
tool=$(jq -r '.tool_name // ""' <<<"$input")

# Live host only. paper-api.alpaca.markets is allowed (the "-" before "api" excludes it).
live='(^|[^-[:alnum:].])api\.alpaca\.markets'

case "$tool" in
  WebFetch)
    url=$(jq -r '.tool_input.url // ""' <<<"$input")
    if grep -Eqi "$live" <<<"$url"; then
      echo "Blocked by desk rules: paper trading only, never api.alpaca.markets." >&2
      exit 2
    fi
    ;;
  Bash)
    cmd=$(jq -r '.tool_input.command // ""' <<<"$input")
    if grep -Eqi "$live" <<<"$cmd"; then
      echo "Blocked by desk rules: paper trading only, never api.alpaca.markets." >&2
      exit 2
    fi
    if grep -Eqi 'ALPACA_PAPER_TRADE[[:space:]]*[=:][[:space:]]*["'\'']?(false|0|no|off)' <<<"$cmd"; then
      echo "Blocked by desk rules: paper trading only, ALPACA_PAPER_TRADE must stay true." >&2
      exit 2
    fi
    if grep -Eq '(^|[^[:alnum:]_])risk/' <<<"$cmd" &&
       grep -Eq '>|(^|[^[:alnum:]_-])(tee|rm|mv|cp|ln|touch|truncate|chmod|mkdir|rmdir|dd|install)([^[:alnum:]_-]|$)|sed[^|;&]*-i' <<<"$cmd"; then
      echo "Blocked by desk rules: nobody edits risk/." >&2
      exit 2
    fi
    ;;
esac
exit 0
