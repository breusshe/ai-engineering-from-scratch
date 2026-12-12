#!/bin/bash

# Build the step 4 image from the Dockerfile in this folder that fits the host.
# Running it again is safe: Docker reuses cached layers and moves the tag to the
# new image.

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Logging setup for analysis.
. "$(dirname "$0")/../../../../../../../scratch/_output.sh"
cd "$(dirname "$0")"

# Docker comes from Build It step 1. Checked before anything else runs.
if command -v docker >/dev/null; then
  info_heading "Docker found: $(docker --version)"
else
  info_heading "Docker isn't installed. Run ../01/install-and-configure-docker.sh first; nothing was built."
  exit 1
fi

# Run a docker command. Until the user logs out and back in after step 1, the
# docker group isn't active in their session, so the command then goes
# through sg, which runs it with that group.
as_docker() {
  if docker info >/dev/null 2>&1; then
    "$@"
  else
    sg docker -c "$(printf '%q ' "$@")"
  fi
}

# Choose the Dockerfile. With a working NVIDIA driver, Dockerfile.cuda (the
# lesson's) gives an image whose CUDA the container can use. Without one, that
# CUDA would be dead weight, so Dockerfile.cpu builds a smaller CPU-only image.
# Both images get the tag ai-dev, so the lesson's later commands work as
# written.
image=ai-dev
if command -v nvidia-smi >/dev/null && nvidia-smi >/dev/null 2>&1; then
  dockerfile=Dockerfile.cuda
  info_heading "NVIDIA driver found, so building from $dockerfile"
else
  dockerfile=Dockerfile.cpu
  info_heading "No working NVIDIA driver (nvidia-smi failed), so building from $dockerfile"
fi

# The build context is this folder. Neither Dockerfile copies files into the
# image, so nothing else is sent to Docker.
as_docker docker build -t "$image" -f "$dockerfile" .
info_heading "Built $image from $dockerfile"
