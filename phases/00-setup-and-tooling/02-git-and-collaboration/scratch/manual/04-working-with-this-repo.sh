#!/bin/bash

git clone https://github.com/breusshe/ai-engineering-from-scratch.git
cd ai-engineering-from-scratch

# my-progress already exists on my fork, so switch to it rather than create it.
# git sets it up to track origin/my-progress, so the push below succeeds.
git checkout my-progress
# work through lessons, commit your code
git push origin my-progress
