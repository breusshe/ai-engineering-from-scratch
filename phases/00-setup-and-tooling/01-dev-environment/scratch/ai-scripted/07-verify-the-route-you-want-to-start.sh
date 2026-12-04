#!/usr/bin/env bash
# Lesson 00-01, Build It, Step 7: Verify the route you want to start.
# Usage: 07-verify-the-route-you-want-to-start.sh [route] [--show-later]
# Routes: beginner (default), ml-foundations, llm-engineering, agents, mcp,
#         agent-skills, certification
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

route="${1:-beginner}"
shift || true

# verify.py checks imports with the Python that runs it, so use the .venv one.
python=python3
[ -x .venv/bin/python ] && python=.venv/bin/python

# Reload PATH from what the installers in steps 02-05 wrote, so verify.py sees
# the same tools your terminal does. ~/.bashrc stops at its top in a script,
# so load each env file or ~/.bashrc block directly, the same way those steps
# do. Unlike steps 02-05, a missing file or block is skipped, not an error:
# verify.py reports any tool it can't find.
# uv (step 02) and rustup (step 04) each wrote an env file.
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
# fnm (step 03) and juliaup (step 05) wrote blocks into ~/.bashrc. If a block
# isn't there, sed prints nothing and eval does nothing. "2>/dev/null" hides
# sed's error when there is no ~/.bashrc at all.
eval "$(sed -n '/^# fnm$/,/^fi$/{p;/^fi$/q}' "$HOME/.bashrc" 2>/dev/null)"
eval "$(sed -n '/^# >>> juliaup initialize >>>$/,/^# <<< juliaup initialize <<<$/p' "$HOME/.bashrc" 2>/dev/null)"

"$python" phases/00-setup-and-tooling/01-dev-environment/code/verify.py --route "$route" "$@"
