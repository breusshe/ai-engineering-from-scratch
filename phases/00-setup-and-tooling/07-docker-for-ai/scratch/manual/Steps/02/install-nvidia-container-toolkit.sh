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

# Install the given packages, plus any of their dependencies that are missing.
# apt-get -s (simulate) plans the install without sudo and without changing
# anything: "Inst" lines name each package or dependency it would install, and
# -f (--fix-broken) makes the plan include dependencies that were removed later.
# --no-upgrade leaves packages that are already installed at their version.
# If apt can't plan it (for example, a package from a repository that was just
# added), the package lists are refreshed and the install runs anyway.
ensure_packages() {
  local plan
  if plan="$(apt-get -s -f install --no-upgrade "$@" 2>/dev/null)"; then
    if ! grep -q '^Inst ' <<<"$plan"; then
      info_heading "Already installed, with all dependencies: $*"
      return
    fi
    info_heading "Missing packages or dependencies for: $*"
    grep '^Inst ' <<<"$plan" | cut -d' ' -f2
  else
    info_heading "apt can't plan the install yet (package lists may be out of date): $*"
  fi
  sudo apt update
  sudo apt install -f --no-upgrade "$@"
}

# Prerequisites this script can't install for you. Both are checked before
# anything on the system is changed.
# The toolkit passes the host's NVIDIA driver into containers, so the driver
# must already work on the host. Install it with Mint's Driver Manager.
if command -v nvidia-smi >/dev/null && nvidia-smi >/dev/null 2>&1; then
  info_heading "NVIDIA driver found: $(nvidia-smi --query-gpu=name,driver_version --format=csv,noheader | head -n 1)"
else
  info_heading "No working NVIDIA driver (nvidia-smi failed). Install the driver first; nothing was changed."
  exit 1
fi
# Docker comes from Build It step 1.
if command -v docker >/dev/null; then
  info_heading "Docker found: $(docker --version)"
else
  info_heading "Docker isn't installed. Run ../01/install-and-configure-docker.sh first; nothing was changed."
  exit 1
fi

# Add NVIDIA's signing key. gpg --dearmor needs the gpg package. NVIDIA's guide
# names gnupg2, but on Ubuntu 24.04 that is an empty transitional package whose
# dependency forces the installed gnupg packages to upgrade.
ensure_packages ca-certificates curl gpg
nvidia_key=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
if [ -f "$nvidia_key" ]; then
  info_heading "NVIDIA's signing key already exists: $nvidia_key"
else
  curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o "$nvidia_key"
fi

# Add NVIDIA's repository to APT sources.
# NVIDIA publishes one list for every Debian-based distribution. -f makes curl
# fail on an HTTP error instead of passing the error page on to the file.
nvidia_list=/etc/apt/sources.list.d/nvidia-container-toolkit.list
wanted_list="$(curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list |
  sed "s#deb https://#deb [signed-by=$nvidia_key] https://#g")"
if [ -f "$nvidia_list" ] && [ "$(cat "$nvidia_list")" = "$wanted_list" ]; then
  info_heading "NVIDIA repository already configured: $nvidia_list"
else
  printf '%s\n' "$wanted_list" | sudo tee "$nvidia_list"
fi

# Install the toolkit
ensure_packages nvidia-container-toolkit

# Back up a file before this script changes it, so the uninstall script can put
# the original back. The copy keeps the file's full path under $backup_root:
# /etc/docker/daemon.json is saved as $backup_root/etc/docker/daemon.json, so
# two files with the same name never share a backup. A file that doesn't exist
# yet gets an empty "<path>.absent" marker instead, which tells the uninstall
# script to delete the file rather than restore it. An existing backup is never
# replaced, so running this script again keeps the true original.
backup_root=/var/backups/nvidia-container-toolkit
backup_file() {
  local file="$1"
  local copy="$backup_root$file"
  if [ -e "$copy" ] || [ -e "$copy.absent" ]; then
    info_heading "The original is already backed up: $file"
  elif [ -e "$file" ]; then
    sudo mkdir -p "$(dirname "$copy")"
    sudo cp -a "$file" "$copy"
    info_heading "Backed up $file to $copy"
  else
    sudo mkdir -p "$(dirname "$copy")"
    sudo touch "$copy.absent"
    info_heading "$file doesn't exist yet; recorded that as $copy.absent"
  fi
}

# Register the nvidia runtime with Docker. nvidia-ctk writes it into
# /etc/docker/daemon.json, and Docker reads that file only when it starts, so
# Docker is restarted only when the file changed.
daemon_json=/etc/docker/daemon.json
if [ -f "$daemon_json" ] && grep -q '"nvidia"' "$daemon_json"; then
  info_heading "Docker already has the nvidia runtime: $daemon_json"
else
  backup_file "$daemon_json"
  sudo nvidia-ctk runtime configure --runtime=docker --config="$daemon_json"
  sudo systemctl restart docker
fi

# Test the installation by running a container. The image depends on the host:
#   - With a working NVIDIA driver, the CUDA image runs nvidia-smi with
#     --gpus all. The image doesn't contain nvidia-smi: the toolkit mounts the
#     host's copy into the container, so this shows that Docker can use the GPU.
#   - Without one, --gpus all would fail, so the CPU-only Python image (see
#     Build It step 3) runs a line of Python instead. That shows Docker can run
#     containers, but not that the toolkit works.
# --rm removes the container when it exits, so reruns leave nothing behind.
# The image is kept, so a rerun doesn't download it again.
# An image this script downloads is listed in $pulled_images, so the
# uninstall script removes it. An image that was already there isn't listed,
# so the uninstall leaves it alone.
cuda_image=nvidia/cuda:12.4.1-base-ubuntu22.04 # For systems with CUDA
cpu_image=python:3.12-slim                     # For systems without CUDA

pulled_images="$backup_root/pulled-images"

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

if command -v nvidia-smi >/dev/null && nvidia-smi >/dev/null 2>&1; then
  test_image="$cuda_image"
  test_run=(docker run --rm --pull=never --gpus all "$test_image" nvidia-smi)
  test_passed="Docker can use the GPU: nvidia-smi ran inside $test_image"
  test_failed="The GPU test failed: Docker couldn't run nvidia-smi inside $test_image"
else
  test_image="$cpu_image"
  test_run=(docker run --rm --pull=never "$test_image" python -c "print('Hello from a CPU-only container')")
  test_passed="Docker ran $test_image without a GPU; GPU access wasn't tested"
  test_failed="The CPU test failed: Docker couldn't run Python inside $test_image"
fi
info_heading "Test image for this system: $test_image"

if as_docker docker image inspect "$test_image" >/dev/null 2>&1 ||
   { info_heading "Downloading the test image: $test_image"
     as_docker docker pull "$test_image" &&
     sudo mkdir -p "$backup_root" &&
     echo "$test_image" | sudo tee -a "$pulled_images" >/dev/null; }; then
  if as_docker "${test_run[@]}"; then
    info_heading "$test_passed"
  else
    info_heading "$test_failed"
    exit 1
  fi
else
  info_heading "Skipping the test: the image $test_image couldn't be downloaded"
  exit 1
fi
