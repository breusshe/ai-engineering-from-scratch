#!/bin/bash

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Logging setup for analysis. Everything printed, stdout and stderr, is also
# saved to output.out in this folder.
. "$(dirname "$0")/../../../../../../../scratch/_output.sh"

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

# Pick one running container at random and print its ID, for the commands
# below that need a container. The lesson writes <container_id> there; bash
# would read the < as a redirect from a file named container_id.
pick_container() {
  local container_id
  
  container_id="$(as_docker docker ps -q | shuf -n 1)"
  if [ -z "$container_id" ]; then
    echo "No running containers found. Start the step 6 stack first." >&2
    exit 1
  fi
  echo "$container_id"
  echo $(info_heading "Picked container: $container_id") >&2
}

heading "List running containers"
as_docker docker ps

heading "List all images and their sizes"
as_docker docker images

heading "Remove unused images (reclaim disk space)"
# Remove unused images (reclaim disk space). This can't be undone, so the
# script says what it deletes, shows how much that is right now, and asks
# first. Only y or Y runs it; Enter, anything else, or no terminal to answer
# from (read fails, so "|| answer=" makes the answer empty) skips it.
# After a yes, -f skips docker's own y/N question, which would only ask again.
echo "docker system prune -a deletes, with no way to get them back:"
echo "  - every stopped container, and anything written inside it"
echo "  - every network no container is using"
echo "  - every image no container is using, not only dangling ones;"
echo "    with the stack down, that is ai-dev, 06-ai-dev and qdrant,"
echo "    so each would have to be pulled or rebuilt (PyTorch included)"
echo "  - the whole build cache, so the next build starts from scratch"
echo "Volumes are kept. Even --volumes removes only anonymous ones, so a named"
echo "volume such as Qdrant's 06_qdrant_data survives either way."
echo "What Docker could reclaim now:"
as_docker docker system df
read -r -p "Run docker system prune -a? (y/N): " answer || answer=""
if [[ "$answer" =~ ^[Yy]$ ]]; then
  as_docker docker system prune -a -f
else
  echo $(info_heading "Skipped docker system prune -a; nothing was deleted.")
fi

# Pick the container here, not at the top. ps, images and prune need no
# container, so they run even when none is running; only the commands below
# do. With none running, pick_container says so and set -e ends the script
# at this line, after the parts that could still run. Picking after the
# prune also means the ID is read once prune is done; prune removes only
# stopped containers, so the running one picked here is still there.
container_id="$(pick_container)"

heading "Check GPU usage inside a running container"
# nvidia-smi is NVIDIA's GPU status tool. A container has it only when the
# image includes it, or when the NVIDIA Container Toolkit (step 2) adds it
# from a host with an NVIDIA driver, for a container started with --gpus or
# the compose deploy block. This machine has no NVIDIA GPU, and none of
# ai-dev, 06-ai-dev or qdrant includes it, so the lesson's command fails
# with "executable file not found", and set -e would end the script there.
# Checking first logs whether it exists and lets the rest of the script run.
# The check runs command -v through sh inside the container, which says
# whether nvidia-smi is on the container's PATH without running it.
if as_docker docker exec "$container_id" sh -c 'command -v nvidia-smi' >/dev/null 2>&1; then
  info_heading "nvidia-smi found in container $container_id; showing its GPU usage"
  as_docker docker exec -it "$container_id" nvidia-smi
else
  info_heading "nvidia-smi not found in container $container_id, so GPU usage can't be shown (no NVIDIA GPU on the host, or the container wasn't started with one)"
fi

heading "Copy a file from container to host"
# docker cp copies a file or folder out of a container's filesystem, here
# /workspace/results.csv, into the current folder on the host. It works on
# stopped containers too. It is commented out because results.csv has to
# exist in the container first, and nothing in this lesson writes it, so the
# command would fail with "Could not find the file". To try it, write a
# results.csv to /workspace in the ai-dev container (from Jupyter, for
# example), then remove the # below. In the step 6 stack, /workspace is a
# folder on the host already, so the file would be there without docker cp.
# as_docker docker cp "$container_id":/workspace/results.csv ./results.csv

heading "View container logs"
# -f follows the log: it prints what is there, then keeps waiting for new
# lines and never ends on its own, so this is the script's last command.
info_heading "Following the logs of container $container_id. Press Ctrl+C to stop; that also ends this script."
as_docker docker logs -f "$container_id"
