#!/usr/bin/env bash
# Lesson 00-02, Build It, Step 1: Configure git.
# Usage: 01-configure-git.sh ["Your Name" you@example.com]
# With no arguments, keeps a name and email that are already set and asks only
# for one that is missing. With both arguments, sets them.
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"

# "|| true" because git config exits 1 when the setting doesn't exist yet.
name=$(git config --global user.name || true)
email=$(git config --global user.email || true)

if [ $# -eq 2 ]; then
  name=$1
  email=$2
elif [ $# -ne 0 ]; then
  echo "Usage: $0 [\"Your Name\" you@example.com]" >&2
  exit 2
fi

[ -n "$name" ] || read -rp "Your name for git commits: " name || true
[ -n "$email" ] || read -rp "Your email for git commits: " email || true

[ -n "$name" ] || { echo "A name is required." >&2; exit 1; }
[[ $email == *@*.* ]] || { echo "\"$email\" doesn't look like an email address." >&2; exit 1; }

git config --global user.name "$name"
git config --global user.email "$email"

echo "git signs your commits as:"
echo "  user.name  = $(git config --global user.name)"
echo "  user.email = $(git config --global user.email)"
