#!/bin/bash

# Do the practice commit on a throwaway branch, not main or my-progress.
# The branch is kept and pushed, so it shows up on GitHub.
git checkout -b throwaway

touch file.py

git status
git add file.py
git commit -m "Add perceptron implementation"
git push origin throwaway

# Go back to the branch you were on before.
git checkout -
