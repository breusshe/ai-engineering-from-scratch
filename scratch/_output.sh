# Shared by the step scripts in every lesson's scratch/ai-scripted/ folder.
# Each step loads it with ". path/to/scratch/_output.sh"; it isn't run on its
# own. Copies everything the step prints, stdout and stderr, to output.out in
# the step script's folder, appending under a header line, while still showing
# it on screen.
#
# A step can define a function named cleanup. It runs when the step exits,
# whether the step succeeded or failed, and its output is saved too.
#
# It also loads _colors.sh from this folder, so every step can use YELLOW,
# CYAN_BOLD_UNDERLINE, CYAN_BOLD, NC, heading, question and info_heading
# without defining them.

# BASH_SOURCE[0] is this file, so _colors.sh is found next to it.
. "$(dirname "${BASH_SOURCE[0]}")/_colors.sh"

# "$0" is the step script that loaded this file, not this file, so output.out
# goes in that lesson's ai-scripted/ folder. This runs before the step changes
# folders, so a relative "$0" still points at the right place.
out="$(cd "$(dirname "$0")" && pwd)/output.out"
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
