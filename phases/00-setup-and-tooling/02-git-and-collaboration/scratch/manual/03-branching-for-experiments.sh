#!/bin/bash

# Step 02 already created this branch, so switch to it rather than create it.
git checkout experiment/new-optimizer

# ... make changes, commit ...
echo "# Some 'code' added to this file to show changes do happen.'" >> file.py

git checkout main
git merge experiment/new-optimizer
git checkout my-progress
