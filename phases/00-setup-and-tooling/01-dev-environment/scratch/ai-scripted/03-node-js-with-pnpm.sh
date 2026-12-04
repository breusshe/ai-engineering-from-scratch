#!/usr/bin/env bash
# Lesson 00-01, Build It, Step 3: Node.js with pnpm.
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"

# Install fnm unless it's already on PATH or in the folder its installer uses.
if ! command -v fnm >/dev/null && [ ! -x "$HOME/.local/share/fnm/fnm" ]; then
  # The installer needs unzip (Step 1) and adds a "# fnm" block to ~/.bashrc.
  curl -fsSL https://fnm.vercel.app/install | bash
fi

# Reload PATH from the "# fnm" block in ~/.bashrc. fnm writes no separate env
# file, and ~/.bashrc stops at its top in a script, so run just that block.
# sed prints from the "# fnm" line through the first "fi", then quits, so the
# block runs once even if it appears in ~/.bashrc more than once.
eval "$(sed -n '/^# fnm$/,/^fi$/{p;/^fi$/q}' "$HOME/.bashrc")"
command -v fnm >/dev/null || { echo "fnm is not on PATH; check the # fnm block in ~/.bashrc" >&2; exit 1; }

fnm install 22
fnm use 22

npm install -g pnpm

node -e "console.log('Node', process.version)"
pnpm --version
