#!/bin/bash

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail
# Logging setup for analysis.
. "$(dirname "$0")/../../../../../../../scratch/_output.sh"
cd "$(dirname "$0")"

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

# Docker comes from Build It step 1, and the ai-dev image from build.sh.
# Both are checked before anything runs.
image=ai-dev
if command -v docker >/dev/null; then
  info_heading "Docker found: $(docker --version)"
else
  info_heading "Docker isn't installed. Run ../01/install-and-configure-docker.sh first; nothing was run."
  exit 1
fi
if as_docker docker image inspect "$image" >/dev/null 2>&1; then
  info_heading "Image found: $image"
else
  info_heading "The $image image doesn't exist. Run build.sh first; nothing was run."
  exit 1
fi

# Decide whether to pass --gpus all. It needs a working NVIDIA driver on the
# host and the NVIDIA Container Toolkit from step 2; without them Docker
# refuses to start the container. A host with the driver but not the toolkit
# fails the same way, so the flag is tried with a container that only runs
# true and exits.
gpu_args=()
if ! command -v nvidia-smi >/dev/null || ! nvidia-smi >/dev/null 2>&1; then
  info_heading "No working NVIDIA driver (nvidia-smi failed), so --gpus all is left out"
elif as_docker docker run --rm --gpus all "$image" true >/dev/null 2>&1; then
  gpu_args=(--gpus all)
  info_heading "Docker can pass the GPU to containers, so --gpus all is used"
else
  info_heading "The NVIDIA driver works, but Docker can't use the GPU (is the step 2 toolkit installed?), so --gpus all is left out"
fi

# The models folder is mounted into the container. If it doesn't exist,
# Docker would create it owned by root, so it is made here first. The
# container runs as root, so files it writes into the folder belong to root.
# find looks for anything, the folder included, whose owner or group isn't
# the current user's; if it finds one, sudo chown -R hands all of it back.
models="$HOME/models"
if [ -e "$models" ] && [ ! -d "$models" ]; then
  info_heading "~/models exists but isn't a folder; nothing was run."
  exit 1
elif [ ! -d "$models" ]; then
  mkdir -p "$models"
  info_heading "Made the models folder: ~/models"
elif [ -z "$(find "$models" \( ! -user "$(id -u)" -o ! -group "$(id -g)" \) -print -quit 2>/dev/null || true)" ]; then
  info_heading "Models folder found, owned by this user with everything in it: ~/models"
else
  info_heading "~/models, or something in it, isn't owned by this user, so all of it is given back"
  sudo chown -R "$(id -u):$(id -g)" "$models"
fi

# Jupyter prints its access URL with a token, and anyone with the token can
# use the server. _output.sh copies everything printed to output.out, so each
# line that has a token is saved with the token replaced. The line with the
# real token is written straight to the terminal, which output.out never sees,
# so the URL can still be opened. The screen shows both lines.
scrub_token() {
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ "$line" =~ token=[0-9a-f]+ ]]; then
      { printf '%s\n' "$line" >/dev/tty; } 2>/dev/null || true
      line="${line//"${BASH_REMATCH[0]}"/token=<scrubbed>}"
    fi
    printf '%s\n' "$line"
  done
}

# Test Jupyter in the ai-dev container. Stop it with Control-C twice.
as_docker docker run --rm -it "${gpu_args[@]}" \
    -v "$(pwd)":/workspace \
    -v "$models":/models \
    -p 8888:8888 \
    "$image" jupyter notebook --ip=0.0.0.0 --port=8888 --no-browser --allow-root |
  scrub_token
