#!/usr/bin/env bash
# Lesson 00-01, Build It, Step 6: GPU Setup (If You Have One).
# Installs CUDA builds of PyTorch into the root .venv only when nvidia-smi works.
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

if ! command -v nvidia-smi >/dev/null || ! nvidia-smi; then
  echo "No NVIDIA GPU found. Skipping: most lessons run on CPU."
  echo "For training-heavy lessons, use Google Colab or a cloud GPU."
  exit 0
fi

uv pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124

.venv/bin/python - <<'EOF'
import torch
print(f"CUDA available: {torch.cuda.is_available()}")
print(f"MPS available:  {torch.backends.mps.is_available()}")
if torch.cuda.is_available():
    print(f"GPU: {torch.cuda.get_device_name(0)}")
EOF
