#!/bin/bash

git checkout -b experiment/new-optimizer

# ... make changes, commit ...
echo "# Some 'code' added to this file to show changes do happen.'"

git checkout main
git merge experiment/new-optimizer
