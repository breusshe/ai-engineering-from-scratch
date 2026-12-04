#!/usr/bin/env bash
# Lesson 00-02, Build It, Step 4: Working with this course repo.
# Usage: 04-working-with-this-course-repo.sh [folder to clone into]
# Clones your fork (this repository's origin) into a new folder outside this
# repository, switches to your existing my-progress branch (or creates it if
# your fork has none), and pushes it. With no folder given, the clone goes into
# a temporary folder that is deleted at the end.
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

# Your fork's URL, taken from this clone, so there's nothing to fill in.
url=$(git remote get-url origin)
echo "Your fork (origin): $url"

if [ $# -ge 1 ]; then
  dest=$1
  [ ! -e "$dest" ] || { echo "$dest already exists. Choose a new folder." >&2; exit 1; }
else
  tmp=$(mktemp -d)
  dest="$tmp/ai-engineering-from-scratch"
  # Runs on exit (see _output.sh): delete the temporary clone.
  cleanup() { rm -rf "$tmp" && echo "Deleted the temporary clone."; }
fi

# --filter=blob:none downloads file contents only as they're needed, which
# makes the clone much faster.
git clone --filter=blob:none "$url" "$dest"
cd "$dest"

# A fresh clone starts on main. If your fork already has my-progress, switch to
# it: git sets it up to track origin/my-progress. "checkout -b" would instead
# make a new branch from main, and pushing it would be rejected.
if git show-ref --verify --quiet refs/remotes/origin/my-progress; then
  git checkout my-progress
else
  git checkout -b my-progress
fi

# work through lessons, commit your code
git push -u origin my-progress

git status -sb | head -1
