#!/usr/bin/env bash
# Lesson 00-01, Build It, Step 1: System Foundation (Ubuntu/Debian).
set -euo pipefail
. "$(dirname "$0")/_output.sh"

sudo apt update && sudo apt install -y build-essential git curl wget unzip
