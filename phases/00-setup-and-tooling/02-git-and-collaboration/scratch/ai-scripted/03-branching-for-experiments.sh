#!/usr/bin/env bash
# Lesson 00-02, Build It, Step 3: Branching for experiments.
# Makes a real commit on experiment/new-optimizer, then merges that branch into
# your local main, as the lesson does. main is not pushed. Returns to the
# branch you started on, even if a command fails. Creates the branch from main
# if step 02 hasn't run.
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

branch=experiment/new-optimizer

start=$(git branch --show-current)
[ -n "$start" ] || { echo "Not on a branch (detached HEAD). Check out your working branch first." >&2; exit 1; }

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "Commit or stash these changes first:" >&2
  git status --short --untracked-files=no >&2
  exit 1
fi

cleanup() {
  if [ "$(git branch --show-current)" != "$start" ]; then
    git checkout -q "$start" && echo "Back on $start."
  fi
}

if git show-ref --verify --quiet "refs/heads/$branch"; then
  git checkout "$branch"
else
  git checkout -b "$branch" main
fi

# ... make changes, commit ...
# A real change this time: add a line to file.py and commit it, so the branch
# has something new for the merge to bring in.
echo "# $(date '+%F %T'): trying a new optimizer." >> file.py
git add file.py
git commit -m "Try a new optimizer"

before=$(git rev-parse --short main)

git checkout main
git merge --no-edit "$branch"

echo
echo "Local main moved from $before to $(git rev-parse --short main). It was not pushed."
echo "To undo the merge later, from another branch: git branch -f main $before"
