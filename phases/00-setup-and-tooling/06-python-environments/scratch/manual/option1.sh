#!/bin/bash

YELLOW='\033[1;33m'
CYAN='\033[1;4;36m'
NC='\033[0m' # no color
heading() { echo -e "${CYAN}*** $1 ***${NC}"; }
info_heading() { echo -e "${YELLOW} $1 ${NC}";  }

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/manual/ folder. It copies
# everything this script prints to output.out in this folder. It must be
# loaded before the script changes folders.
. "$(dirname "$0")/../../../../../scratch/_output.sh"

# Work in this script's own folder, manual/, whichever folder it's run
# from, so option1-project/ is always created next to this script.
cd "$(dirname "$0")"

heading "Option 1:  uv venv (recommended)"
echo
heading "Setup uv, python, and generate virtual environment"

# Install uv only when the uv command isn't found. Running Astral's
# installer again would replace the uv that's already installed.
if command -v uv >/dev/null 2>&1; then
  info_heading "uv is already installed: $(uv --version)"
else
  curl -LsSf https://astral.sh/uv/install.sh | sh
  # The installer puts uv in ~/.local/bin, which may not be on this
  # script's PATH yet.
  export PATH="$HOME/.local/bin:$PATH"
fi

# Install Python 3.12 only when uv can't find it. --system skips virtual
# environments, which aren't Python installations, and still finds both
# uv-managed and system versions.
if python_path="$(uv python find --system 3.12 2>/dev/null)"; then
  info_heading "Python 3.12 is already installed: $python_path"
else
  uv python install 3.12
fi

mkdir -p option1-project
cd option1-project

# Create .venv only when it doesn't exist. uv venv on an existing .venv
# would replace it and remove the packages already installed in it.
# Checking for the activate script also catches a .venv folder that was
# only partly created.
if [ -f .venv/bin/activate ]; then
  info_heading ".venv already exists: $(pwd)/.venv"
else
  uv venv
fi
source .venv/bin/activate

heading "Install packages"
uv pip install torch numpy

heading "Create pyproject.toml"
deactivate

# Create the project only when it doesn't exist. uv init stops with an
# error on a project that's already initialized, and set -e would then
# stop the script.
if [ -f my-ai-project/pyproject.toml ]; then
  info_heading "my-ai-project already exists: $(pwd)/my-ai-project"
else
  uv init my-ai-project
fi
cd my-ai-project
uv add torch numpy matplotlib
