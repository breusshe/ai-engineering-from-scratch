#!/bin/bash

# Stop the step 6 stack that start-everything.sh started, from
# docker-compose.yml in this folder. docker compose down removes the
# containers and the network. With -v it also deletes the stack's volumes,
# which holds everything Qdrant has stored, so that is a choice made here.
# Running it again is safe: down on a stack that isn't there does nothing.
#
# Usage:
#   stop-everything.sh       asks whether to delete the volumes
#   stop-everything.sh -v    deletes the volumes without asking

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Logging setup for analysis.
. "$(dirname "$0")/../../../../../../../scratch/_output.sh"
# docker compose reads docker-compose.yml from the current folder, so this
# cd is what picks this step's stack and not the lesson's code/ copy.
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

# Choose between keeping the volumes (docker compose down) and deleting them
# too (docker compose down -v). down_args holds the extra options for down;
# left empty, the volumes are kept. -v on the command line sets it now and
# skips the question. Anything else stops the script before Docker is
# touched, so a typo such as --volumes can't be taken for either choice.
# $# is checked first, so $1 is only read when it exists (set -u).
down_args=()
ask=yes
if [ "$#" -eq 1 ] && [ "$1" = "-v" ]; then
  down_args=(-v)
  ask=no
  info_heading "Option passed: $1"
elif [ "$#" -gt 0 ]; then
  info_heading "Usage: $(basename "$0") [-v]  (-v deletes the volumes without asking). Nothing was stopped."
  info_heading "Option passed: $(printf '%q ' "$@")"
  exit 1
fi

# Docker and its Compose plugin come from Build It step 1. Both are checked
# before anything runs.
if command -v docker >/dev/null; then
  info_heading "Docker found: $(docker --version)"
else
  info_heading "Docker isn't installed, so there is no stack to stop."
  exit 1
fi
if docker compose version >/dev/null 2>&1; then
  info_heading "Compose found: $(docker compose version)"
else
  info_heading "The Docker Compose plugin isn't installed. Run ../01/install-and-configure-docker.sh first; nothing was stopped."
  exit 1
fi

# Show what is there before anything is removed. Compose names everything
# after the project, which comes from this folder's name, and labels each
# volume it makes with that project, so the label finds this stack's volumes
# and no others.
project="$(as_docker docker compose config | sed -n 's/^name: //p' | tr -d '"')"
info_heading "Containers in project $project:"
as_docker docker compose ps -a
volumes="$(as_docker docker volume ls -q --filter "label=com.docker.compose.project=$project")"
if [ -n "$volumes" ]; then
  info_heading "Volumes in project $project: $(echo $volumes)"
else
  info_heading "Project $project has no volumes"
fi

# Without -v, ask. The question is shown with question from _colors.sh, in
# bold cyan. $(...) drops the newline question ends with, so the answer is
# typed on the same line. With no input to read (no terminal, or </dev/null),
# read fails; "|| choice=" turns that into an empty answer, which keeps the
# volumes, instead of set -e stopping here.
if [ "$ask" = yes ]; then
  read -r -p "$(question "Do you want to delete the volumes? (y/n):") " choice || choice=""
  if [[ "$choice" =~ ^[Yy]$ ]]; then
    down_args=(-v)
  fi
else
  info_heading "-v given, so the volumes are deleted without asking"
fi

if [ "${#down_args[@]}" -gt 0 ]; then
  info_heading "Stopping the stack and deleting its volumes"
else
  info_heading "Stopping the stack and keeping its volumes"
fi
info_heading "Running docker compose down ${down_args[*]}"
as_docker docker compose down "${down_args[@]}"

# Confirm what is left: no containers, and the volumes only if they were kept.
left="$(as_docker docker volume ls -q --filter "label=com.docker.compose.project=$project")"
info_heading "Containers left in project $project: $(as_docker docker compose ps -aq | wc -l)"
info_heading "Volumes left in project $project: ${left:-none}"
