#!/usr/bin/env bash
# Lesson 00-01, Build It, Step 5: Julia (Optional).
set -euo pipefail
. "$(dirname "$0")/_output.sh"

# Install Julia unless it's already on PATH or in the folder juliaup uses.
if ! command -v julia >/dev/null && [ ! -x "$HOME/.juliaup/bin/julia" ]; then
  # The juliaup installer asks questions; the defaults are fine. Say yes when
  # it offers to add Julia to PATH, or the reload below finds nothing.
  curl -fsSL https://install.julialang.org | sh
fi

# Reload PATH from the "juliaup initialize" block in ~/.bashrc. juliaup writes
# no separate env file, and ~/.bashrc stops at its top in a script, so run
# just the lines between the block's start and end markers.
eval "$(sed -n '/^# >>> juliaup initialize >>>$/,/^# <<< juliaup initialize <<<$/p' "$HOME/.bashrc")"
command -v julia >/dev/null || { echo "julia is not on PATH; check the juliaup block in ~/.bashrc" >&2; exit 1; }

julia -e 'println("Julia ", VERSION)'
