#!/bin/bash

# I don't have a GPU so this script does wonky stuff.  It's issues are fixed in the ai-scripted folder.

nvidia-smi

# Install PyTorch with CUDA
uv pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124
