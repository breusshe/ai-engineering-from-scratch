#!/bin/bash

set -ueo pipefail

# Logging setup for analysis.
. "$(dirname "$0")/../../../../../scratch/_output.sh"
cd "$(dirname "$0")"

YELLOW='\033[1;33m'
NC='\033[0m' # no color
info() { echo -e "${YELLOW}$1${NC}"; }

# Verify Docker installation
docker --version
docker compose --version
#sudo docker run hello-world # test Docker installation done later.  Here for historical reference.
#sudo systemctl status docker      # if it isn't running: sudo systemctl start docker

# Add current user to the docker group to avoid using sudo
if getent group docker >/dev/null; then
  info "The docker group already exists"
else
  sudo groupadd docker
fi
if getent group docker | cut -d: -f4 | tr ',' '\n' | grep -qx "$USER"; then
  info "$USER is already in the docker group"
else
  sudo usermod -aG docker "$USER"
fi

# The following commands are commented out for historical reference.
#newgrp docker                     # or log out and back in
#docker run hello-world
# --rm deletes the container when it exits, so repeated runs don't leave stopped containers behind.
sg docker -c "docker run --rm hello-world"

# Ensure the current user has ownership and permissions for the Docker configuration directory
if [ -d "$HOME/.docker" ]; then
  sudo chown "$USER":"$USER" "$HOME/.docker" -R
  sudo chmod g+rwx "$HOME/.docker" -R
fi

# Start Docker and containerd at boot.  Ubuntu enables both when they're installed,
# so this normally finds them already enabled.
for service in docker.service containerd.service; do
  if systemctl is-enabled --quiet "$service"; then
    info "$service is already enabled"
  else
    sudo systemctl enable "$service"
  fi
done
