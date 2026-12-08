#!/bin/bash

echo "Option 1:  uv venv (recommended)"
echo
echo "Setup uv, python, and generate virtul enviroment"
curl -LsSf https://astral.sh/uv/install.sh | sh

uv python install 3.12

cd your-project
uv venv
source .venv/bin/activate

echo "Install packages"
uv pip install torch numpy

echo "Create pyproject.toml"
uv init my-ai-project
cd my-ai-project
uv add torch numpy matplotlib
