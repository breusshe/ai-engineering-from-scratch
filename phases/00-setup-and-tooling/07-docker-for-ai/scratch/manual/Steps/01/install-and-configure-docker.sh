#!/bin/bash
set -ueo pipefail

# Logging setup for analysis.
. "$(dirname "$0")/../../../../../../../scratch/_output.sh"
cd "$(dirname "$0")"

# Install the given packages, plus any of their dependencies that are missing.
# apt-get -s (simulate) plans the install without sudo and without changing
# anything: "Inst" lines name each package or dependency it would install, and
# -f (--fix-broken) makes the plan include dependencies that were removed later.
# --no-upgrade leaves packages that are already installed at their version.
# If apt can't plan it (for example, a package it doesn't know about yet), the
# package lists are refreshed and the install runs anyway.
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

# Add Docker's signing key
ensure_packages ca-certificates curl
if [ -f /etc/apt/keyrings/docker.asc ]; then
  info_heading "Docker's signing key already exists: /etc/apt/keyrings/docker.asc"
else
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
fi

# Add Docker repository to APT sources
docker_sources=/etc/apt/sources.list.d/docker.sources
wanted_sources="$(cat <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
)"
if [ -f "$docker_sources" ] && [ "$(cat "$docker_sources")" = "$wanted_sources" ]; then
  info_heading "Docker repository already configured: $docker_sources"
else
  printf '%s\n' "$wanted_sources" | sudo tee "$docker_sources"
fi

# Install Docker
ensure_packages docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
