#!/bin/bash

# Start the step 6 stack in the background: ai-dev (Jupyter) and Qdrant, from
# docker-compose.yml in this folder. Running it again is safe: Compose leaves
# containers that are already up to date alone.
# Stop the stack with stop-everything.sh in this folder, which asks whether to
# delete Qdrant's volume too, or with stop-everything.sh -v, which deletes it
# without asking.

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Logging setup for analysis.
. "$(dirname "$0")/../../../../../../../scratch/_output.sh"
# docker compose reads docker-compose.yml from the current folder, so this
# cd is what picks this step's file and not the lesson's code/ copy.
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

# Docker and its Compose plugin come from Build It step 1. Both are checked
# before anything runs.
if command -v docker >/dev/null; then
  info_heading "Docker found: $(docker --version)"
else
  info_heading "Docker isn't installed. Run ../01/install-and-configure-docker.sh first; nothing was started."
  exit 1
fi
if docker compose version >/dev/null 2>&1; then
  info_heading "Compose found: $(docker compose version)"
else
  info_heading "The Docker Compose plugin isn't installed. Run ../01/install-and-configure-docker.sh first; nothing was started."
  exit 1
fi

# Make sure a host folder that the compose file mounts exists and belongs to
# the current user, with everything in it. Compose would create a missing one
# owned by root, and a container running as root leaves root-owned files in
# it. find looks for anything, the folder included, whose owner or group isn't
# the current user's; if it finds one, sudo chown -R hands all of it back.
# $2 is the name shown in the log, so the home path isn't logged.
ensure_own_folder() {
  local dir="$1" shown="$2"
  if [ -e "$dir" ] && [ ! -d "$dir" ]; then
    info_heading "$shown exists but isn't a folder; nothing was started."
    exit 1
  elif [ ! -d "$dir" ]; then
    mkdir -p "$dir"
    info_heading "Made the folder: $shown"
  elif [ -z "$(find "$dir" \( ! -user "$(id -u)" -o ! -group "$(id -g)" \) -print -quit 2>/dev/null || true)" ]; then
    info_heading "Folder found, owned by this user with everything in it: $shown"
  else
    info_heading "$shown, or something in it, isn't owned by this user, so all of it is given back"
    sudo chown -R "$(id -u):$(id -g)" "$dir"
  fi
}
ensure_own_folder "$HOME/models" "~/models"
ensure_own_folder "$HOME/datasets" "~/datasets"

# Build ai-dev from ../04/Dockerfile.cpu if needed (step 4's build cache
# makes that quick), pull the Qdrant image on the first run, and start both
# containers in the background. -d returns once they have started, which
# doesn't mean Qdrant is ready to answer yet.
as_docker docker compose up -d
as_docker docker compose ps

# Wait for Qdrant to answer before saying the stack is up. A container counts
# as running as soon as it starts, before Qdrant listens on port 6333, so the
# script asks Qdrant itself: its /readyz address answers only once it is
# ready, and curl -f fails until then. It tries about once a second and gives
# up after max_tries, so a Qdrant that never starts can't hang the script.
# --max-time keeps one try that hangs from stretching the wait.
max_tries=60
info_heading "Waiting up to $max_tries seconds for Qdrant to answer on port 6333..."
tries=0
until curl -fsS --max-time 2 -o /dev/null http://localhost:6333/readyz 2>/dev/null; do
  tries=$((tries + 1))
  if [ "$tries" -ge "$max_tries" ]; then
    info_heading "Qdrant didn't answer within $max_tries seconds. See: docker compose logs qdrant"
    exit 1
  fi
  sleep 1
done
info_heading "Qdrant is ready (after $tries retries)."

# Jupyter's access URL, with its token, is in the ai-dev container's log. It
# isn't printed here, so the token never reaches output.out.
info_heading "The stack is running. For Jupyter's URL with its token, run from this folder: docker compose logs ai-dev"
info_heading "To stop it, run stop-everything.sh in this folder; it asks whether to delete Qdrant's volume, and -v deletes it without asking"
