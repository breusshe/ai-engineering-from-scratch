#!/usr/bin/env bash
# Walk through a lesson's Build It step scripts one at a time.
# Usage: ./scratch/run-steps.sh PP LL   (for example: ./scratch/run-steps.sh 00 01)
# Step scripts live in phases/PP-*/LL-*/scratch/ai-scripted/ and are named
# NN-step-title.sh. Each step script copies its own output to output.out in
# that same folder (see scratch/_output.sh, next to this script).

# Safety options:
#   -u          stop on an unset variable (catches typos in variable names)
#   -o pipefail a pipeline fails if any command in it fails, not only the last
# There is deliberately no -e: a failing step must not end the runner. The
# loop below checks each step's exit code itself and asks what to do next.
set -uo pipefail

# ---------------------------------------------------------------------------
# 1. Read and check the phase and lesson arguments
# ---------------------------------------------------------------------------

# Print how to call the script and stop. ">&2" sends the message to stderr
# (the error stream), and exit code 2 is the usual code for "bad arguments".
usage() { echo "Usage: $0 PP LL   (phase and lesson, two digits each, e.g. 00 01)" >&2; exit 2; }

# "$#" is the number of arguments. Exactly two are allowed: $1 is the phase
# and $2 is the lesson.
[ $# -eq 2 ] || usage

# "=~" matches a value against a regular expression. ^[0-9]{2}$ means exactly
# two digits from start (^) to end ($), so "1", "001" and "ab" are rejected.
[[ $1 =~ ^[0-9]{2}$ && $2 =~ ^[0-9]{2}$ ]] || usage
phase=$1
lesson=$2

# ---------------------------------------------------------------------------
# 2. Find the lesson folder
# ---------------------------------------------------------------------------

# The repo root is the folder above this script's scratch/ folder. "$0" is
# the path used to run the script; dirname strips the file name, "/.." goes up
# one level, and "cd ... && pwd" turns a relative path such as "scratch/.."
# into an absolute one. Using an absolute root means the script works no
# matter which folder you run it from.
root=$(cd "$(dirname "$0")/.." && pwd)

# By default, a wildcard pattern that matches nothing stays as the literal
# text (for example "phases/99-*/99-*/"). nullglob makes it expand to nothing
# instead, so the arrays below are empty when nothing matches.
shopt -s nullglob

# Expand the wildcards into an array of matching folders. For "00 01" this
# finds phases/00-setup-and-tooling/01-dev-environment/. The trailing "/"
# limits the matches to directories. The hyphens in the pattern come from the
# folder names, which is why you don't have to type one on the command line.
lesson_dirs=("$root"/phases/"$phase"-*/"$lesson"-*/)

# "${#array[@]}" is the number of items in an array. Anything other than one
# match means the numbers are wrong (zero matches) or ambiguous (two or more).
if [ ${#lesson_dirs[@]} -ne 1 ]; then
  echo "No lesson found for $phase $lesson (looked for phases/$phase-*/$lesson-*/)." >&2
  exit 1
fi

# "%/" removes the trailing slash from the end of the path.
lesson_dir=${lesson_dirs[0]%/}

# The folder that holds this lesson's step scripts.
steps_dir="$lesson_dir/scratch/ai-scripted"

# ---------------------------------------------------------------------------
# 3. Collect the step scripts
# ---------------------------------------------------------------------------

# Every file in scratch/ai-scripted/ whose name starts with two digits and a
# hyphen and ends in .sh. Wildcards expand in alphabetical order, so the
# two-digit prefix puts the steps in order. Other files, such as RUN.sh, don't
# match, so they are never offered as steps.
steps=("$steps_dir"/[0-9][0-9]-*.sh)
if [ ${#steps[@]} -eq 0 ]; then
  # "${steps_dir#"$root"/}" removes the repo root from the front of the path,
  # so messages show a short relative path.
  echo "No step scripts in ${steps_dir#"$root"/}/ (expected NN-step-title.sh)." >&2
  exit 1
fi

echo "Lesson ${lesson_dir#"$root"/phases/}: ${#steps[@]} steps"

# ---------------------------------------------------------------------------
# 4. Helper functions
# ---------------------------------------------------------------------------

# Turn "03-node-js-with-pnpm.sh" into "Step 03: node js with pnpm".
#   basename "$1" .sh  -> file name without its folder or .sh ending
#   ${n%%-*}           -> everything before the first hyphen ("03")
#   ${n#*-}            -> everything after the first hyphen ("node-js-with-pnpm")
#   tr '-' ' '         -> replace the remaining hyphens with spaces
# "local" keeps n inside the function so it can't overwrite another variable.
title() { local n; n=$(basename "$1" .sh); echo "Step ${n%%-*}: ${n#*-}" | tr '-' ' '; }

# Run one step script in a new bash process. Running it with "bash" rather
# than "source" means its set options, cd and exit stay inside the step and
# can't change or end the runner. "$?" is the exit code of the last command,
# which the function passes back to its caller with "return".
run_step() {
  bash "$1"
  local status=$?
  echo "-- exit $status, output: ${steps_dir#"$root"/}/output.out"
  return "$status"
}

# ---------------------------------------------------------------------------
# 5. Main loop: one menu per step
# ---------------------------------------------------------------------------

# An associative array (a dictionary) that maps each step's path to what
# happened to it: ok, failed or skipped. It feeds the summary at the end.
declare -A result

# i is the position of the current step in the steps array (0 is the first).
# A while loop is used rather than "for" because the "back" choice has to move
# i backwards and the "retry" choice has to leave it where it is.
i=0
while [ $i -lt ${#steps[@]} ]; do
  step=${steps[$i]}

  # Show the step title and progress, for example "(3/7)". "$(( ))" does
  # arithmetic; i + 1 because people count from 1.
  echo
  echo "=== $(title "$step")  ($((i + 1))/${#steps[@]})"

  # Wait for one line of input and store it in $choice.
  #   -r  keep backslashes as typed
  #   -p  show the prompt text first
  read -rp "[r]un, [s]kip, [v]iew, [b]ack, [q]uit? " choice

  case $choice in
    # Run. "" means the user just pressed Enter, so run is the default.
    r|R|"")
      if run_step "$step"; then
        # Exit code 0: record success and move to the next step.
        result[$step]=ok
        i=$((i + 1))
      else
        # Non-zero exit code: record the failure and ask what to do.
        result[$step]=failed
        read -rp "Step failed. [r]etry, [c]ontinue, [q]uit? " next
        case $next in
          c|C) i=$((i + 1)) ;;  # continue: move on to the next step
          q|Q) break ;;         # quit: leave the loop, go to the summary
          *) ;;                 # retry: i is unchanged, so the loop shows this step again
        esac
      fi
      ;;

    # Skip: record it and move on without running anything.
    s|S) result[$step]=skipped; i=$((i + 1)) ;;

    # View: print the script's contents. i is unchanged, so the same step's
    # menu comes back afterwards.
    v|V) echo "--- ${step#"$root"/}"; cat "$step" ;;

    # Back: go to the previous step, unless this is already the first one.
    b|B) [ $i -gt 0 ] && i=$((i - 1)) ;;

    # Quit: leave the loop early and go straight to the summary.
    q|Q) break ;;

    # Anything else: explain the choices and show the same menu again.
    *) echo "Choose r, s, v, b, or q." ;;
  esac
done

# ---------------------------------------------------------------------------
# 6. Summary
# ---------------------------------------------------------------------------

# One line per step. "${result[$step]:-not run}" uses the recorded result, or
# "not run" when the step has none (the user quit before reaching it).
# "%-8s" pads the result to 8 characters so the titles line up in a column.
echo
echo "Summary:"
for step in "${steps[@]}"; do
  printf '  %-8s %s\n' "${result[$step]:-not run}" "$(title "$step")"
done
