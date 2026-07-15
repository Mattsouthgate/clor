#!/usr/bin/env bash
# clor-model-select.sh — Interactive OpenRouter model picker (TUI)
#
# Pulls live pricing / context-window / tool-calling data straight from
# OpenRouter's public /v1/models catalog (no API key needed for this call),
# lets you fuzzy-search and sort with fzf, and prints ONLY the chosen
# model id to stdout — so it composes cleanly with other scripts:
#
#   MODEL=$(clor-model-select.sh) && echo "picked: $MODEL"
#
# Everything else (headers, prompts, table) goes to the fzf UI / stderr,
# never stdout, so command substitution stays clean.
#
# Requires: curl, jq, fzf
#   Debian/Ubuntu: sudo apt install jq fzf
#
# See NOTES at the bottom for wiring this into clor()/clor-runner.sh.

set -euo pipefail

CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/clor"
CACHE_FILE="$CACHE_DIR/models.json"
CACHE_TTL=600  # seconds. Catalog/pricing doesn't move minute-to-minute.

mkdir -p "$CACHE_DIR"

need() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "clor-model-select: '$1' is required but not installed" >&2
    exit 1
  }
}
need curl
need jq
need fzf

# ── Refresh cache if stale ──────────────────────────────────────────────
cache_age() {
  local mtime
  mtime=$(stat -c %Y "$CACHE_FILE" 2>/dev/null || stat -f %m "$CACHE_FILE" 2>/dev/null || echo 0)
  echo $(( $(date +%s) - mtime ))
}

if [ ! -f "$CACHE_FILE" ] || [ "$(cache_age)" -gt "$CACHE_TTL" ]; then
  if curl -fsSL "https://openrouter.ai/api/v1/models" -o "$CACHE_FILE.tmp"; then
    mv "$CACHE_FILE.tmp" "$CACHE_FILE"
  else
    echo "clor-model-select: failed to fetch model list from OpenRouter" >&2
    rm -f "$CACHE_FILE.tmp"
    if [ ! -f "$CACHE_FILE" ]; then
      exit 1
    fi
    echo "clor-model-select: falling back to stale cache" >&2
  fi
fi

# ── Build the table: id | $in/1M | $out/1M | ctx | tools? | name ────────
# Prices are per-token in the API; multiply by 1e6 for per-million-token.
# Free models (price 0) sort first automatically.
TABLE=$(jq -r '
  .data[]
  | select(.pricing.prompt != null)
  | {
      id: .id,
      name: .name,
      ctx: .context_length,
      pin: ((.pricing.prompt   | tonumber) * 1000000),
      pout: ((.pricing.completion | tonumber) * 1000000),
      tools: ((.supported_parameters // []) | index("tools") != null)
    }
  | [
      .id,
      (if .pin  == 0 then "free" else (.pin  * 100 | round | (./100) | tostring) end),
      (if .pout == 0 then "free" else (.pout * 100 | round | (./100) | tostring) end),
      (.ctx | tostring),
      (if .tools then "yes" else "no" end),
      .name
    ]
  | @tsv
' "$CACHE_FILE" | sort -t $'\t' -k2,2g)

[ -n "$TABLE" ] || { echo "clor-model-select: no models found in catalog" >&2; exit 1; }

HEADER=$(printf "%-42s %10s %10s %12s %6s  %s" "MODEL ID" "\$IN/1M" "\$OUT/1M" "CONTEXT" "TOOLS" "NAME")

# ── fzf picker ────────────────────────────────────────────────────────────
SELECTED_LINE=$(
  printf "%s\n" "$TABLE" | awk -F'\t' '{
    printf "%-42s %10s %10s %12s %6s  %s\n", $1, "$"$2, "$"$3, $4, $5, $6
  }' | fzf \
    --header="$HEADER"$'\n'"────────────────────────────────────────────────────────────────────────────" \
    --prompt="clor model> " \
    --layout=reverse \
    --info=inline \
    --height=90% \
    --no-sort \
    --tiebreak=index
) || { echo "clor-model-select: cancelled" >&2; exit 130; }

[ -n "$SELECTED_LINE" ] || { echo "clor-model-select: no model selected" >&2; exit 1; }

# First whitespace-delimited field is the model id.
echo "$SELECTED_LINE" | awk '{print $1}'

# ─────────────────────────────────────────────────────────────────────────
# NOTES — wiring this into clor()
# ─────────────────────────────────────────────────────────────────────────
# This script is self-contained and just prints a model id to stdout, so
# you can use it standalone:
#
#   MODEL=$(agents/clor-model-select.sh) && clor --model "$MODEL"
#
# (assuming your `claude` build accepts --model on the CLI — check
# `claude --help` if unsure).
#
# To make it a first-class part of the clor() launcher (e.g. `clor --pick`
# opens the picker before attaching tmux), paste me the contents of
# clor-runner.sh and I'll wire it in precisely — I don't have that file's
# contents yet, only clor() itself and _claude_attach().
