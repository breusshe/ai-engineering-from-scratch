#!/usr/bin/env bash
# Lesson 00-01, Build It, Step 1: System Foundation (Ubuntu/Debian).
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"

sudo apt update && sudo apt install -y build-essential git curl wget unzip
