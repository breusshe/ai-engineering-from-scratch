# Sourced by each step script (not run on its own).
# Copies everything the step prints, stdout and stderr, to output.out in this
# folder, appending under a header line, while still showing it on screen.
#
# A step can define a function named cleanup. It runs when the step exits,
# whether the step succeeded or failed, and its output is saved too.

out="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/output.out"
printf '\n===== %s  %s =====\n' "$(date '+%F %T')" "$(basename "$0" .sh)" >>"$out"

exec > >(tee -a "$out") 2>&1
tee_pid=$!

on_exit() {
  local status=$?
  if declare -F cleanup >/dev/null; then cleanup || true; fi
  # Close the pipe and wait so tee writes everything before the next step.
  exec >&- 2>&-
  wait "$tee_pid" || true
  exit "$status"
}
trap on_exit EXIT
