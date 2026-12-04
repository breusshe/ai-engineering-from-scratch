#!/usr/bin/env bash
# Lesson 00-01, Build It, Step 2: Python with uv.
# Uses one .venv at the repository root and keeps it if it already exists.
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

# Install uv unless it's already on PATH or in the folder its installer uses.
if ! command -v uv >/dev/null && [ ! -x "$HOME/.local/bin/uv" ]; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi

# Reload PATH from the file the uv installer wrote. ~/.bashrc and ~/.profile
# run this file for your terminals, but a script doesn't read them.
. "$HOME/.local/bin/env"
command -v uv >/dev/null || { echo "uv is not on PATH after loading ~/.local/bin/env" >&2; exit 1; }
uv --version

uv python install 3.12

if [ -d .venv ]; then
  echo "Keeping existing .venv ($(.venv/bin/python --version))"
else
  uv venv --python 3.12
fi

# uv finds ./.venv on its own, so the script does not need to activate it.
uv pip install numpy matplotlib jupyter

.venv/bin/python - <<'EOF'
import sys
print(f"Python {sys.version}")

import numpy as np
print(f"NumPy {np.__version__}")
a = np.array([1, 2, 3])
print(f"Vector: {a}, dot product with itself: {np.dot(a, a)}")
EOF
