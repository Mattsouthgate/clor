#!/usr/bin/env bash
# clor launcher — interactive OpenRouter model selector for Claude Code.
#
# This file defines ONLY the `clor` function (and its minimal private helpers).
# It is intentionally free of every other Claude Code launcher alias
# (claude, claude-work, cll, claude-neric, claude-xenon, tp/tw/tc, etc.).
#
# Install: source this file from ~/.bashrc or ~/.zshrc:
#   [ -f /home/user/claude/clor/claude-launchers.sh ] && \
#     . /home/user/claude/clor/claude-launchers.sh

# Directory this script lives in (makes the repo portable)
_CLOR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# _claude_headless: return 0 when stdin/stdout is not a TTY, or when -p/--print
# appears in "$@". Callers bypass tmux/colour and exec the command directly.
_claude_headless() {
  [ ! -t 0 ] || [ ! -t 1 ] && return 0
  local a
  for a in "$@"; do
    case "$a" in -p|--print) return 0 ;; esac
  done
  return 1
}

# _claude_acct_attrs: set session style/colour/runner for a clor session.
_claude_acct_attrs() {
  _A_style="bg=colour4,fg=black"
  _A_color="blue"
  _A_runner="$_CLOR_DIR/clor-runner.sh"
}

# _claude_attach: create session if missing, apply status style, attach.
_claude_attach() {
  local sess=$1 style=$2 color=$3 runner=$4
  shift 4
  local _mouse_prefix=""
  [ -n "${SSH_TTY:-}" ] && _mouse_prefix="CLAUDE_CODE_DISABLE_MOUSE_CLICKS=1 "
  if ! tmux has-session -t "$sess" 2>/dev/null; then
    if [ $# -eq 0 ]; then
      tmux new-session -d -s "$sess" -c "$PWD" "${_mouse_prefix}$runner"
    else
      tmux new-session -d -s "$sess" -c "$PWD" "${_mouse_prefix}$runner $(printf '%q ' "$@")"
    fi
  fi
  tmux set-option -t "$sess" status-style "$style"
  tmux attach-session -t "$sess"
}

unalias clor 2>/dev/null || true
clor() {
  # --pick (or no args): open the interactive model selector
  if [ $# -eq 1 ] && [ "$1" = "--pick" ]; then
    local model
    model=$( "$_CLOR_DIR/clor-model-select.sh" ) || return 1
    "$_CLOR_DIR/clor-runner.sh" --model "$model"
    return
  fi

  # Headless / -p passthrough — no tmux
  if _claude_headless "$@"; then
    "$_CLOR_DIR/clor-runner.sh" "$@"
    return
  fi

  # Inside tmux: re-launch raw
  if [ -n "$TMUX" ]; then
    if [ -n "${SSH_TTY:-}" ]; then
      export CLAUDE_CODE_DISABLE_MOUSE_CLICKS=1
    else
      unset CLAUDE_CODE_DISABLE_MOUSE_CLICKS
    fi
    if [ $# -eq 1 ] && [ "$1" = "--pick" ]; then
      local model
      model=$( "$_CLOR_DIR/clor-model-select.sh" ) || return 1
      "$_CLOR_DIR/clor-runner.sh" --model "$model" "$@"
    else
      "$_CLOR_DIR/clor-runner.sh" "$@"
    fi
    return
  fi

  # Outside tmux: --pick or positional session name
  if [ $# -eq 1 ] && [ "$1" = "--pick" ]; then
    local model
    model=$( "$_CLOR_DIR/clor-model-select.sh" ) || return 1
    local sess="clor-${model//\//-}"
    _claude_acct_attrs "$sess"
    _claude_attach "$sess" "$_A_style" "$_A_color" "$_A_runner" --model "$model" "$@"
  else
    local sess="clor"
    if [ $# -gt 0 ] && { [ "${1#-}" != "$1" ] || [ "${1#/}" != "$1" ]; }; then
      sess="clor-$1"; shift
    fi
    _claude_acct_attrs "$sess"
    _claude_attach "$sess" "$_A_style" "$_A_color" "$_A_runner" "$@"
  fi
}
