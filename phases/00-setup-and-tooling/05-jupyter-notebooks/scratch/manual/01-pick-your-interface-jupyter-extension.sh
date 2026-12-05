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

echo
echo "Installing the Jupyter extension..."
code --install-extension ms-toolsai.jupyter

echo
echo "Installing the Python extension..."
code --install-extension ms-python.python

echo
echo "Make sure the extensions are installed:"
echo
code --list-extensions | grep -E 'ms-toolsai.jupyter|ms-python.python'
