#!/bin/bash

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/manual/ folder. It copies
# everything this script prints to output.out in this folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"

# uv installs into the repository's .venv, which it finds by looking in the
# folder you run this from and the folders above it. Plain pip isn't on the
# PATH in a uv-made environment.
echo
echo "Installing Jupyter Notebook into .venv..."
uv pip install notebook

echo
echo "Make sure Jupyter Notebook is installed:"
echo
uv pip show notebook
echo
echo "Show Jupyter Notebook version:"
uv run jupyter notebook --version

# uv run starts the program from that same .venv, without activating it.
# The server keeps running until you press Ctrl+C.
echo
echo "Starting Jupyter Notebook. Press Ctrl+C to stop the server."
echo
uv run jupyter notebook
