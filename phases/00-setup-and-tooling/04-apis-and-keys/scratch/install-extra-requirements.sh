#!/bin/bash

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Load the shared output helper from scratch/ at the repository root,
# four folders up from this lesson's scratch/ folder. It copies everything
# this script prints to output.out in this folder.
. "$(dirname "$0")/../../../../scratch/_output.sh"

# Extra modules needed for this lesson.  This file must be run prior to running steps 02 thru 04.
# Use the requirements.txt next to this script, wherever you run it from.
uv pip install -r "$(dirname "$0")/requirements.txt"

# Shows the modules just loaded.
echo
echo "Make sure modules are installed:"
echo
uv pip show anthropic
echo
uv pip show python-dotenv
