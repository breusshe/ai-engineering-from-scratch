# Sourced by each step script (not run on its own).
# Copies everything the step prints, stdout and stderr, to output.out in this
# folder, appending under a header line, while still showing it on screen.

out="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/output.out"
printf '\n===== %s  %s =====\n' "$(date '+%F %T')" "$(basename "$0" .sh)" >>"$out"

exec > >(tee -a "$out") 2>&1
tee_pid=$!
# On exit, close the pipe and wait so tee writes everything before the next step.
trap 'exec >&- 2>&-; wait "$tee_pid"' EXIT
