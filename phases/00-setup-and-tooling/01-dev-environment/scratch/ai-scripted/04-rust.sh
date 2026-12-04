#!/usr/bin/env bash
# Lesson 00-01, Build It, Step 4: Rust.
set -euo pipefail
# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/ai-scripted/ folder.
. "$(dirname "$0")/../../../../../scratch/_output.sh"

# Install Rust unless it's already on PATH or in the folder rustup uses.
if ! command -v rustc >/dev/null && [ ! -x "$HOME/.cargo/bin/rustc" ]; then
  # The rustup installer asks questions; the defaults are fine.
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
fi

# Reload PATH from the file rustup wrote. ~/.bashrc and ~/.profile run this
# file for your terminals, but a script doesn't read them.
. "$HOME/.cargo/env"
command -v rustc >/dev/null || { echo "rustc is not on PATH after loading ~/.cargo/env" >&2; exit 1; }

rustc --version
cargo --version
