# Lesson 00-01 manual step scripts

I wrote the scripts in `manual/` by hand, copying the commands from each step
of the lesson's Build It section (`../docs/en.md`) into its own file. They
work on a machine where everything is already set up, but they have bugs that
show up on a fresh machine, on a second run, or when they're run from the wrong
folder.

The fixed versions are in `ai-scripted/`, and `scratch/run-steps.sh`
(in the `scratch/` folder at the repository root) runs those. The manual scripts are kept to show what changed
and why.

## Files in manual/

| File | Lesson step |
|---|---|
| `01-system-foundation.sh` | Step 1: installs the build tools with `apt` |
| `02-python-with-uv.sh` | Step 2: uv, Python 3.12, a `.venv`, NumPy, Matplotlib and Jupyter |
| `02-python-with-uv-verify.py` | The Step 2 check: prints the Python and NumPy versions |
| `03-node-js-with-pnpm.sh` | Step 3: fnm, Node 22 and pnpm |
| `04-rust.sh` | Step 4: Rust through rustup |
| `05-julia-optional.sh` | Step 5: Julia through juliaup |
| `06-gpu-setup-if-you-have-one.sh` | Step 6: CUDA builds of PyTorch |
| `06-gpu-setup-if-you-have-one-verify.py` | The Step 6 check: is CUDA or MPS available? |
| `07-verify-the-route-you-want-to-start.sh` | Step 7: runs `code/verify.py --route beginner` |

The `.sh` files are executable, so you can run them as `./NN-name.sh`. The
`.py` files are plain Python; run them with the `.venv` Python.

## Bugs that affect every script

### 1. They keep going after a command fails

None of the scripts start with `set -euo pipefail`, so bash runs every line
even after an earlier one fails. The last command decides the exit code, so a
script can report success after a step in the middle failed.

This matters most for the `curl ... | sh` installers. Without `pipefail`, the
pipeline's result is the result of `sh`. If `curl` fails (no network, a moved
URL), `sh` reads nothing, exits 0, and the install looks like it worked.

### 2. They reinstall on every run

Nothing checks whether a tool is already installed, so every run downloads and
runs its installer again. Most installers cope with that, but not all:

- **The fnm installer appends its `# fnm` block to `~/.bashrc` every time,**
  with no check for an existing copy. Running `03-node-js-with-pnpm.sh` twice
  leaves two copies. That's how `~/.bashrc` ended up with a duplicate block,
  which was cleaned up on 2026-12-03.
- The rustup and juliaup installers ask their questions again on every run.

### 3. A newly installed tool isn't on PATH yet

The uv, fnm, rustup and juliaup installers add their folders to PATH by
editing `~/.bashrc` and `~/.profile`. A running script never reads those files:
they only take effect in the **next** terminal you open. So on a machine that
doesn't have the tool yet, the line right after the install fails:

```text
02-python-with-uv.sh:     uv python install 3.12  ->  uv: command not found
03-node-js-with-pnpm.sh:  fnm install 22          ->  fnm: command not found
04-rust.sh:               rustc --version         ->  rustc: command not found
05-julia-optional.sh:     julia -e ...            ->  julia: command not found
```

They work on this machine only because the tools were already installed and
the terminal that runs the script already has them on PATH.

### 4. They depend on the folder you run them from

`02-python-with-uv.sh` creates `.venv` in whatever folder you're in, and
`07-verify-the-route-you-want-to-start.sh` uses a path relative to the
repository root. Run either from another folder and you get a `.venv` in the
wrong place, or `can't open file '.../phases/...'` from Python.

### 5. Nothing is saved

Output only goes to the screen. Once the terminal scrolls or closes, there's
no record of what each step printed.

## Bugs in individual scripts

**`01-system-foundation.sh`** is fine. The `&&` between `apt update` and
`apt install` already stops the install when the update fails.

**`02-python-with-uv.sh`** has three problems besides PATH:

- `uv venv` runs every time. When `.venv` already exists, uv asks in a
  terminal whether to replace it. Answering yes **deletes every package already
  installed**, PyTorch and Jupyter included. When the script isn't attached to a
  terminal, uv stops with `error: Failed to create virtual environment`, and
  the script carries on anyway (bug 1).
- `uv venv` doesn't ask for Python 3.12, so the line before it doesn't decide
  which Python the venv uses.
- `source .venv/bin/activate` only lasts until the script ends. Your terminal
  is not left with the venv active.

**`06-gpu-setup-if-you-have-one.sh`** is the one that "does wonky stuff" on a machine with no
GPU. `nvidia-smi` fails with `command not found`, but the script carries on
(bug 1) and installs the CUDA builds of PyTorch anyway. That's a download of
several gigabytes that the CPU-only machine can't use.

**`07-verify-the-route-you-want-to-start.sh`** works only from the repository
root (bug 4). It also runs `python3`, which is the system Python unless a venv
is active. The beginner route passes either way, but with `--show-later` the
NumPy, Matplotlib, Jupyter, PyTorch and accelerator checks come back `[LATER]`
instead of `[PASS]`: those packages are installed in `.venv`, and the system
Python can't import them.

## How the two folders compare

Both folders have one script per Build It step, in the same order, running the
same lesson commands. The `ai-scripted/` versions wrap those commands with the
fixes for the bugs above.

| | `manual/` | `ai-scripted/` |
|---|---|---|
| Written by | Me, copied from the lesson | Claude, then revised |
| File names | Same as `ai-scripted/`, plus `-verify.py` files | The full step titles from the lesson |
| Failed command | Keeps going | Stops (`set -euo pipefail`) |
| Already installed | Reinstalls | Skips the installer |
| PATH after an install | Not updated (`command not found`) | Reloads the env file or the `~/.bashrc` block the installer wrote |
| Current folder | Must be the repository root | Any; the scripts `cd` to the repository root |
| Existing `.venv` | Asks to replace it, or fails | Keeps it |
| No GPU | Installs CUDA PyTorch anyway | Prints a message and skips |
| Step checks | Separate `-verify.py` files you run yourself | Built into steps 02 and 06 |
| Output | Screen only | Screen and `output.out` in that folder |
| How to run | `./NN-name.sh`, one at a time | `./scratch/run-steps.sh 00 01` from the repository root |
| Permissions | Executable | Not executable; the runner starts them with `bash` |

`run-steps.sh` only looks in `ai-scripted/`. It never runs the scripts in
`manual/`.

## Running the manual scripts

From the repository root:

```bash
./phases/00-setup-and-tooling/01-dev-environment/scratch/manual/01-system-foundation.sh
.venv/bin/python phases/00-setup-and-tooling/01-dev-environment/scratch/manual/06-gpu-setup-if-you-have-one-verify.py
```

To run the fixed versions instead:

```bash
./scratch/run-steps.sh 00 01
```
