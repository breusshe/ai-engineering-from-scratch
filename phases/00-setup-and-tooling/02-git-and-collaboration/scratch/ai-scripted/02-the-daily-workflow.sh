#!/usr/bin/env bash
# Lesson 00-02, Build It, Step 2: The daily workflow.
# Runs the lesson's status, add, commit and push on the practice branch
# experiment/new-optimizer instead of main, and pushes that branch so it shows
# up on GitHub. The branch is kept. Returns to the branch you started on, even
# if a command fails. Safe to run again.
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

branch=experiment/new-optimizer

start=$(git branch --show-current)
[ -n "$start" ] || { echo "Not on a branch (detached HEAD). Check out your working branch first." >&2; exit 1; }

# Switching branches carries uncommitted changes along, and git commit would
# include anything already staged, so start from a clean tree.
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "Commit or stash these changes first:" >&2
  git status --short --untracked-files=no >&2
  exit 1
fi

# Runs on exit (see _output.sh): go back to the starting branch.
cleanup() {
  if [ "$(git branch --show-current)" != "$start" ]; then
    git checkout -q "$start" && echo "Back on $start."
  fi
}

# The practice branch starts from main, so it holds only practice commits and
# merging it into main in step 03 brings in nothing else.
if git show-ref --verify --quiet "refs/heads/$branch"; then
  git checkout "$branch"
else
  git checkout -b "$branch" main
fi

# The lesson's file.py, at the repository root. It only exists on this branch.
if [ ! -f file.py ]; then
  cat > file.py <<'EOF'
"""Practice file for lesson 00-02: a perceptron's prediction step."""


def predict(weights, bias, inputs):
    total = sum(w * x for w, x in zip(weights, inputs)) + bias
    return 1 if total > 0 else 0
EOF
fi

git status
git add file.py
if git diff --cached --quiet; then
  echo "Nothing new to commit: file.py is already committed on $branch."
else
  git commit -m "Add perceptron implementation"
fi

# -u links the local branch to the one on GitHub, so later pushes need no name.
git push -u origin "$branch"
