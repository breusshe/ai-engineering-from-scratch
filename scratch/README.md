# scratch/

Tools that work across lessons:

- `run-steps.sh` runs a lesson's Build It steps one at a time.
- `_output.sh` is loaded by every step script and saves what the step prints.
- `_colors.sh` holds the colours and message helpers. `_output.sh` loads it.

## Where the step scripts are

Each lesson with scripted steps keeps them in its own `scratch/ai-scripted/`
folder:

```text
phases/PP-phase-slug/LL-lesson-slug/scratch/ai-scripted/
```

For example, lesson 00-02 keeps its scripts in
`phases/00-setup-and-tooling/02-git-and-collaboration/scratch/ai-scripted/`.

Step scripts are named `NN-step-title.sh`, where `NN` is the two-digit step
number from the lesson's Build It section. The `README.md` in each lesson's
`scratch/` folder explains what the lesson's steps do.

## Running run-steps.sh

Give it the phase and lesson as two two-digit numbers:

```bash
cd ~/ai-engineering-from-scratch
./scratch/run-steps.sh 00 02
```

It works from any folder, because it finds the repository root from its own
location. It finds the lesson folder that matches `phases/00-*/02-*/` and
collects every `NN-*.sh` file in that lesson's `scratch/ai-scripted/`, in
number order. Files that don't start with two digits, such as `RUN.sh`, are
never offered as steps.

For each step it shows the title and a menu:

| Choice | What it does |
|---|---|
| `r`, or Enter | Runs the step with `bash`. |
| `s` | Skips the step. |
| `v` | Prints the step's script, then shows the same menu again. |
| `b` | Goes back to the previous step. |
| `q` | Stops and goes to the summary. |

If a step exits with an error, it asks whether to retry the step, continue to
the next one, or quit. At the end it prints a summary with each step marked
`ok`, `failed`, `skipped` or `not run`.

Each step runs as a separate `bash` process, so a step that changes folders,
sets shell options or exits can't affect the runner or the steps after it.

It exits with code 2 if the arguments aren't two two-digit numbers, and with
code 1 if no lesson matches or the lesson has no step scripts.

## _output.sh

One helper in this folder, shared by the step scripts of every lesson.
Every step script loads it near the top with a path relative to its own
folder:

```bash
. "$(dirname "$0")/../../../../../scratch/_output.sh"
```

A lesson's `scratch/ai-scripted/` folder is five folders below the repository
root (`phases/`, the phase, the lesson, `scratch/`, `ai-scripted/`), so
`../../../../../` goes from the step's folder back up to the root. Because the
path starts from the step script's own folder, the step finds the helper
whether it's started by `run-steps.sh` or on its own with `bash`, from any
folder.

It isn't run on its own. Once loaded, it:

- Writes a header line with the date, time and step name to `output.out`.
- Sends everything the step prints, both normal output and errors, to the
  screen and to `output.out`.
- Runs the step's `cleanup` function on exit, if the step defines one, even
  when the step fails. Its output is saved too. Lesson 00-02's steps use this
  to switch back to the branch you started on and to delete temporary folders.
- Waits for all of that output to be written before the step exits, so the
  next step's output doesn't mix with it.
- Keeps the step's exit code, so `run-steps.sh` still sees whether it failed.
- Loads `_colors.sh` from this folder, so the step can use its colours and
  helpers.

## _colors.sh

Colours and message helpers shared by the scripts in every lesson's
`scratch/` folder, so each script doesn't define its own:

| Name | What it is |
|---|---|
| `YELLOW`, `CYAN`, `NC` | Colour codes for `echo -e`. `NC` ("no colour") ends a colour |
| `heading "text"` | Prints `*** text ***` in bold, underlined cyan |
| `info_heading "text"` | Prints the text in bold yellow, for status messages such as "already installed" |

`_output.sh` loads it, so any script that loads `_output.sh` can use them. A
script that doesn't want logging can load `_colors.sh` on its own:

```bash
. "$(dirname "$0")/../../../../../scratch/_colors.sh"
```

The colour codes are printed even when the output goes to a file. After
`_output.sh` runs, everything goes through `tee`, so a check for a terminal
would always turn them off. `less -R output.out` shows the log in colour.

## output.out

The saved output of a lesson's steps, in the same folder as the scripts that
wrote it:

```text
phases/PP-phase-slug/LL-lesson-slug/scratch/ai-scripted/output.out
```

For example, `./scratch/run-steps.sh 00 02` writes to
`phases/00-setup-and-tooling/02-git-and-collaboration/scratch/ai-scripted/output.out`.
After each step, the runner prints this path along with the step's exit code.

- Each run adds to the end of the file under a new header line. Earlier runs
  are kept, so you can compare a failed run with a later one.
- Delete the file to start fresh. The next step creates it again.
- Running a step on its own with `bash NN-step-title.sh` writes to the same
  file, because `_output.sh` takes the path from the step script's location
  (`$0`), not from the folder you run it in or from its own location.
- `.gitignore` excludes it with the rule `**/output.out`, which matches
  `output.out` in any folder of the project, so it is never committed.
