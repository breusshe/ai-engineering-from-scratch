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

# The TypeScript SDK that step 03 needs. This file must be run prior to
# running step 03. It installs into manual/, next to step 03, because Node
# looks for packages in node_modules/ in the script's folder and the folders
# above it. The repository root's package.json is for the website's build
# tools, so it is left alone. npm is run from inside manual/: with --prefix,
# some npm commands still change the root package.json.
cd "$(dirname "$0")/manual"

echo
echo "Node version:"
node --version

# A small package.json gives the install its own place to record the SDK.
# "type": "module" lets step 03 use import and top-level await without a
# warning. "private": true stops it from ever being published to npm.
if [ ! -f package.json ]; then
  echo
  echo "Creating manual/package.json..."
  printf '{\n  "private": true,\n  "type": "module"\n}\n' > package.json
fi

echo
echo "Installing @anthropic-ai/sdk into manual/node_modules..."
npm install @anthropic-ai/sdk

echo
echo "Make sure the SDK is installed:"
npm ls @anthropic-ai/sdk
