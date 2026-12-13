#!/bin/bash

# Check the claim in Build It step 5: a file written to a mounted folder
# outlives the container, and a file written anywhere else doesn't.
# One container writes a file to each place and exits, and --rm removes it.
# A second, new container then looks for both files.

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

# Docker comes from Build It step 1, and the ai-dev image from step 4's
# build.sh. Both are checked before anything runs.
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
  info_heading "The $image image doesn't exist. Run ../04/build.sh first; nothing was run."
  exit 1
fi

# The host folder for the mount is a new, empty temporary folder, so the test
# never touches ~/models or ~/datasets, and a file left by an earlier run
# can't make it pass. cleanup (called by _output.sh when the script exits,
# even after an error) deletes that folder and everything in it.
data_dir="$(mktemp -d -t volume-check.XXXXXX)"
cleanup() { rm -rf "$data_dir"; }
info_heading "Host folder for the mount: $data_dir"

# Each run writes a new random marker, so a match proves the file came from
# this run. The containers run as the current user, not root, so the file
# they leave in the host folder belongs to the user and cleanup can delete it.
marker="run-$(date +%s)-$RANDOM"
run_args=(--rm --user "$(id -u):$(id -g)" -v "$data_dir":/data "$image")

# Container 1: write the marker to the mounted folder and to /tmp, which is
# inside the container only.
info_heading "Container 1 writes $marker to /data/mounted.txt and /tmp/unmounted.txt"
as_docker docker run "${run_args[@]}" \
  sh -c 'echo "$1" > /data/mounted.txt && echo "$1" > /tmp/unmounted.txt' _ "$marker"

# Container 2: a new container from the same image, with the same mount.
# It reads the mounted file back, and checks whether /tmp/unmounted.txt exists.
mounted="$(as_docker docker run "${run_args[@]}" cat /data/mounted.txt 2>/dev/null || true)"
if as_docker docker run "${run_args[@]}" test -e /tmp/unmounted.txt; then
  unmounted_left=yes
else
  unmounted_left=no
fi
# The host's view of the same file, read without Docker.
host_copy="$(cat "$data_dir/mounted.txt" 2>/dev/null || true)"

info_heading "Container 2 read from /data/mounted.txt: ${mounted:-<nothing>}"
info_heading "Container 2 found /tmp/unmounted.txt: $unmounted_left"
info_heading "The host read from $data_dir/mounted.txt: ${host_copy:-<nothing>}"
# Verdict. The claim holds only if all three checks pass. Each failed check
# adds its own reason, so a failed run says which part of the claim broke.
info_heading "Checking against this run's marker: $marker"
failures=()
[[ "$mounted" == "$marker" ]] ||
  failures+=("container 2 didn't read this run's marker from /data/mounted.txt")
[[ "$unmounted_left" == "no" ]] ||
  failures+=("/tmp/unmounted.txt outlived container 1")
[[ "$host_copy" == "$marker" ]] ||
  failures+=("the host folder doesn't hold this run's marker")
if [ "${#failures[@]}" -eq 0 ]; then
  info_heading "Volume persistence check passed."
else
  for reason in "${failures[@]}"; do
    info_heading "Failed: $reason"
  done
  info_heading "Volume persistence check failed."
  exit 1
fi
info_heading "End of volume persistence check."