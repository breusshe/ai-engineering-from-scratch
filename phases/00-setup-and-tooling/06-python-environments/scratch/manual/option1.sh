#!/bin/bash

set -euo pipefail

echo "Option 1:  uv venv (recommended)"
echo
echo "Setup uv, python, and generate virtul enviroment"
curl -LsSf https://astral.sh/uv/install.sh | sh

uv python install 3.12

mkdir -p option1-project
cd option1-project
uv venv
source .venv/bin/activate

echo "Install packages"
uv pip install torch numpy

echo "Create pyproject.toml"
deactivate
uv init my-ai-project
cd my-ai-project
uv add torch numpy matplotlib
