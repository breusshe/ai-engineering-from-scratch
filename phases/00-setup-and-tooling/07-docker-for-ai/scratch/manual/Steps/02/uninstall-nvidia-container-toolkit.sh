#!/bin/bash

# Undo install-nvidia-container-toolkit.sh, in reverse order. Each step checks
# first and only acts on what is still there, so the script is safe to run
# again, or after an install that stopped part way.
#
# Left alone on purpose:
#   - ca-certificates, curl and gpg: they were installed before the install
#     script ran, and Docker's own repository (step 1) needs them.
#   - Docker itself (step 1) and any NVIDIA driver.

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Logging setup for analysis.
. "$(dirname "$0")/../../../../../../../scratch/_output.sh"
cd "$(dirname "$0")"

daemon_json=/etc/docker/daemon.json
nvidia_list=/etc/apt/sources.list.d/nvidia-container-toolkit.list
nvidia_key=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
backup_root=/var/backups/nvidia-container-toolkit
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

# 0. Remove the test image, if the install downloaded it. The install picks
# nvidia/cuda on a host with a working NVIDIA driver and python:3.12-slim on
# one without, and lists each image it pulls in $pulled_images, so either one
# is found here. An image that was there before the install isn't listed, so
# it stays. docker image rm fails while a container
# still uses the image, so a failure is reported and the list is kept, so the
# uninstall can be run again after that container is removed.
if [ -f "$pulled_images" ]; then
  keep_list=false
  while IFS= read -r image; do
    [ -n "$image" ] || continue
    if ! as_docker docker image inspect "$image" >/dev/null 2>&1; then
      info_heading "The test image is already gone: $image"
    elif as_docker docker image rm "$image"; then
      info_heading "Removed the test image the install downloaded: $image"
    else
      info_heading "Couldn't remove $image; a container may still use it (see docker ps -a)"
      keep_list=true
    fi
  done < "$pulled_images"
  if [ "$keep_list" = false ]; then
    sudo rm "$pulled_images"
    # Leave the backup folder only if it still holds backups.
    sudo rmdir --ignore-fail-on-non-empty "$backup_root"
  fi
else
  info_heading "The install downloaded no test image"
fi

# 1a. Put back every original that the install script backed up.
# Each backup sits at its file's full path under $backup_root, so the original
# location is the backup's path with $backup_root taken off the front. A
# "<path>.absent" marker means the file didn't exist before the install, so it
# is deleted instead. Changes made to a file after the install are lost: the
# whole file goes back to how it was. Once everything is restored, the backups
# are deleted, so a later install backs up afresh.
# Docker reads daemon.json only when it starts, so the Docker that uses the
# file is restarted after a change: the system service for /etc/docker, or the
# current user's rootless service for their own ~/.config/docker/daemon.json.
restart_docker=false
restart_rootless=false
rootless_json="${XDG_CONFIG_HOME:-$HOME/.config}/docker/daemon.json"
# Note which Docker reads the file that was just changed.
mark_changed() {
  case "$1" in
    "$rootless_json") restart_rootless=true ;;
    */.config/docker/daemon.json)
      info_heading "$1 belongs to another user's rootless Docker; that user must run: systemctl --user restart docker" ;;
    *) restart_docker=true ;;
  esac
}
had_backups=false
if [ -d "$backup_root" ] &&
   [ -n "$(find "$backup_root" -type f ! -path "$pulled_images" -print -quit)" ]; then
  had_backups=true
  while IFS= read -r -d '' copy; do
    if [[ "$copy" == *.absent ]]; then
      file="${copy#"$backup_root"}"
      file="${file%.absent}"
      if [ -e "$file" ]; then
        info_heading "$file didn't exist before the install, so it is removed"
        sudo rm "$file"
        mark_changed "$file"
      else
        info_heading "$file is already gone"
      fi
    else
      file="${copy#"$backup_root"}"
      if cmp -s "$copy" "$file"; then
        info_heading "$file already matches its original"
      else
        info_heading "Restoring $file from $copy"
        sudo cp -a "$copy" "$file"
        mark_changed "$file"
      fi
    fi
  done < <(find "$backup_root" -type f ! -path "$pulled_images" -print0)
  info_heading "Removing the backups: $backup_root"
  if [ -f "$pulled_images" ]; then
    # Step 0 kept the image list for a later run, so delete everything else.
    sudo find "$backup_root" -mindepth 1 ! -path "$pulled_images" -delete
  else
    sudo rm -r "$backup_root"
  fi
else
  info_heading "No backups to restore in $backup_root"
fi
if [ "$restart_docker" = true ]; then
  sudo systemctl restart docker
fi
# A user service runs as that user, so no sudo here: under sudo, --user would
# point at root's services. try-restart restarts rootless Docker only if it is
# running; a stopped one reads the restored file the next time it starts.
# try-restart fails when the unit doesn't exist at all, which with set -e would
# stop the uninstall here, so that case is checked first.
if [ "$restart_rootless" = true ]; then
  if systemctl --user cat docker.service >/dev/null 2>&1; then
    systemctl --user try-restart docker
  else
    info_heading "This user has no rootless Docker service, so there is nothing to restart"
  fi
fi

# 1b. Fallback when there was no backup, such as after an install by the
# script's first version: take the nvidia runtime out of Docker's configuration.
# nvidia-ctk adds a "runtimes": {"nvidia": ...} entry, and creates the file if
# it didn't exist. This removes only that entry (and "default-runtime" if it
# was set to nvidia), so any other settings stay. If nothing else is left, the
# file is deleted, because Docker didn't have one before. The system Python is
# used, not the repository's .venv, so the script works without it.
# It is skipped when 1a restored backups: the restored file is the original,
# even if that original already had an nvidia runtime of its own.
if [ "$had_backups" = false ] && [ -f "$daemon_json" ] && grep -q '"nvidia"' "$daemon_json"; then
  cleaned="$(/usr/bin/python3 -I - "$daemon_json" <<'PY'
import json, sys
with open(sys.argv[1]) as f:
    config = json.load(f)
config.get("runtimes", {}).pop("nvidia", None)
if config.get("runtimes") == {}:
    del config["runtimes"]
if config.get("default-runtime") == "nvidia":
    del config["default-runtime"]
print(json.dumps(config, indent=4) if config else "")
PY
)"
  if [ -n "$cleaned" ]; then
    info_heading "Removing the nvidia runtime from $daemon_json; other settings stay"
    printf '%s\n' "$cleaned" | sudo tee "$daemon_json"
  else
    info_heading "Only the nvidia runtime was in $daemon_json, so the file is removed"
    sudo rm "$daemon_json"
  fi
  sudo systemctl restart docker
elif [ "$had_backups" = false ]; then
  info_heading "Docker has no nvidia runtime configured"
fi

# 2. Purge the toolkit packages. purge also deletes their configuration under
# /etc/nvidia-container-runtime. The second letter of dpkg's status code is
# "n" only when nothing of the package is on disk. Anything else ("ii" for
# installed, "rc" for removed with its configuration left, or a half-finished
# install) still needs purging.
toolkit_packages=(nvidia-container-toolkit nvidia-container-toolkit-base libnvidia-container-tools libnvidia-container1)
present=()
for pkg in "${toolkit_packages[@]}"; do
  status="$(dpkg-query -W -f='${db:Status-Abbrev}' "$pkg" 2>/dev/null || true)"
  if [ -n "$status" ] && [ "${status:1:1}" != "n" ]; then
    present+=("$pkg")
  fi
done
if [ "${#present[@]}" -gt 0 ]; then
  info_heading "Purging: ${present[*]}"
  sudo apt purge -y "${present[@]}"
else
  info_heading "No toolkit packages installed"
fi

# 3. Remove NVIDIA's repository, then refresh the package lists so apt forgets
# the packages it offered.
if [ -f "$nvidia_list" ]; then
  info_heading "Removing NVIDIA's repository: $nvidia_list"
  sudo rm "$nvidia_list"
  sudo apt update
else
  info_heading "NVIDIA's repository isn't configured"
fi

# 4. Remove NVIDIA's signing key.
if [ -f "$nvidia_key" ]; then
  info_heading "Removing NVIDIA's signing key: $nvidia_key"
  sudo rm "$nvidia_key"
else
  info_heading "NVIDIA's signing key isn't present"
fi
