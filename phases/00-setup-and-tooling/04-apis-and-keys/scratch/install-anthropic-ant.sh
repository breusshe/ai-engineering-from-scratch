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

VERSION=2.16.0
OS=$(uname -s | tr '[:upper:]' '[:lower:]')

echo
echo "Determining local architecture..."
case $(uname -m) in
  x86_64) ARCH=amd64 ;;
  aarch64) ARCH=arm64 ;;
esac
echo
echo "Local architecture:  $ARCH"

echo
echo "Installing anthropic $VERSION"
curl -fsSL "https://github.com/anthropics/anthropic-cli/releases/download/v${VERSION}/ant_${VERSION}_${OS}_${ARCH}.tar.gz" \
  | sudo tar -xz -C /usr/local/bin ant

echo
echo "Checking if anthropic ant is installed:"
echo
echo "Show command path:"
command -v ant
echo
echo "Show ant version:"
ant --version
echo
echo "Show file in directory:"
ls -l /usr/local/bin/ant
