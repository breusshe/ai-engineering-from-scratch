# Option 1: uv venv

Option 1 of the Build It section in lesson 00-06 (Python environments),
[`../../docs/en.md`](../../docs/en.md), sets up a Python environment with
`uv`. The lesson calls it the recommended option. `option1.sh`, in this
folder, runs the lesson's commands, with the changes they needed to work
here.

## The lesson's commands

The lesson gives three groups of commands:

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh

uv python install 3.12

cd your-project
uv venv
source .venv/bin/activate
```

```bash
uv pip install torch numpy
```

```bash
uv init my-ai-project
cd my-ai-project
uv add torch numpy matplotlib
```

They show two ways of working with uv:

| Way | Commands | What owns the environment |
|---|---|---|
| A plain virtual environment | `uv venv`, then `uv pip install` | You do. `uv pip` installs into whichever environment is active, like `pip` |
| A uv project | `uv init`, then `uv add` | The project. `uv add` records each package in `pyproject.toml`, pins every version in `uv.lock`, and installs into the project's own `.venv` |

## What option1.sh does

`option1.sh` runs the steps in order. Each step first checks whether its
work is already done, so the script can be run again safely.

| Step | Check | When the check finds it | Otherwise |
|---|---|---|---|
| Install uv | `command -v uv` | Prints `uv is already installed:` and the version | Runs Astral's installer, then adds `~/.local/bin` to the `PATH` |
| Install Python 3.12 | `uv python find --system 3.12` | Prints `Python 3.12 is already installed:` and its path | `uv python install 3.12` |
| Make `option1-project/.venv` | `.venv/bin/activate` exists | Prints `.venv already exists:` | `uv venv` |
| Install packages | None | | `uv pip install torch numpy` into the activated `.venv` |
| Make `my-ai-project` | `my-ai-project/pyproject.toml` exists | Prints `my-ai-project already exists:` | `uv init my-ai-project` |
| Add packages to the project | None | | `uv add torch numpy matplotlib` |

The steps without a check are safe to repeat. `uv pip install` and `uv add`
only check the packages when they're already installed.

Before the steps, the script does three things:

- **`set -euo pipefail`** stops the script at the first command that fails,
  at a variable that was never set, or at a failure anywhere in a pipeline.
- **It loads `scratch/_output.sh`** from the repository root. Everything the
  script prints still appears on screen, and is also added to `output.out`
  in this folder, under a line with the date and time.
- **`cd "$(dirname "$0")"`** moves to this folder, `manual/`, so
  `option1-project/` is always made here, whichever folder the script is
  started from.

`heading` prints the section titles in bold, underlined cyan, and
`info_heading` prints the "already" messages in bold yellow. Both come from
[`scratch/_colors.sh`](../../../../../scratch/_colors.sh) at the repository
root, which `_output.sh` loads, so the script doesn't define them itself.

### How to run it

From the `scratch/` folder:

```bash
bash manual/option1.sh
```

### What it creates

```text
manual/option1-project/
  .venv/                   the plain environment, from uv venv
  my-ai-project/
    .venv/                 the project's environment, from uv add
    .python-version        3.12
    README.md              empty
    pyproject.toml         the project and its dependencies
    src/my_ai_project/     the package, with a main() that prints a greeting
    uv.lock                every package pinned to an exact version
```

Git ignores both `.venv` folders, which are over 5 GB each, mostly the
NVIDIA CUDA libraries that come with torch. The other files in
`my-ai-project/` are committed. With `uv.lock`, `uv sync` in `my-ai-project/`
rebuilds the same environment.

`uv init` in uv 0.13.13 made a packaged project: a `src/` folder, a
`[project.scripts]` entry and the `uv_build` build backend. So `uv add` also
builds and installs `my-ai-project` itself, which is why it installs 41
packages where `uv pip` installs 30. `uv init` also copied my name and email
from my git config into the `authors` line of `pyproject.toml`.

## The two runs in output.out

`output.out` holds two runs, seven seconds apart. Run 1 started after
`option1-project/` had been deleted; run 2 started straight after run 1.

| Step | Run 1, 09:45:14 | Run 2, 09:45:21 |
|---|---|---|
| uv | Already installed: uv 0.13.13 | Already installed |
| Python 3.12 | Already installed, the uv-managed CPython in `~/.local/share/uv/python/` | Already installed |
| `option1-project/.venv` | Created with CPython 3.12.16 | `.venv already exists` |
| `uv pip install torch numpy` | Installed 30 packages in 796 ms, including torch 2.15.0 and numpy 2.5.5 | `Checked 2 packages in 14ms` |
| `my-ai-project` | Created by `uv init` | `my-ai-project already exists` |
| `uv add torch numpy matplotlib` | Created the project's `.venv` and installed 41 packages in 841 ms | `Resolved 41 packages in 1ms`, `Checked 41 packages in 0.77ms` |

Both runs ended without an error.

- **Run 1 made everything except uv and Python.** It created both
  environments and the project. No packages were downloaded: there are no
  "Downloaded" lines, so all 71 installs came from uv's cache, which earlier
  runs had filled. The only package built was `my-ai-project` itself
  (`Prepared 1 package`).
- **Run 2 changed nothing.** Every check found its work already done and
  printed its "already" message, and the two install steps only confirmed
  that the packages were in place. The whole run took well under a second
  of uv's time.

Run 2 shows the script is safe to repeat: it reports what exists instead of
reinstalling, replacing an environment, or stopping with an error.

`output.out` contains the colour codes as well as the text, such as
`ESC[1;4;36m` before each heading. `less -R output.out` shows the colours.
Git ignores `output.out`, as it does in every lesson.

## From the original script to the current one

The first committed version, `eb10a3bc`, copied the lesson's commands:

```bash
#!/bin/bash

echo "Option 1:  uv venv (recommended)"
echo
echo "Setup uv, python, and generate virtul enviroment"
curl -LsSf https://astral.sh/uv/install.sh | sh

uv python install 3.12

cd your-project
uv venv
source .venv/bin/activate

echo "Install packages"
uv pip install torc numpy

echo "Create pyproject.toml"
uv init my-ai-project
cd my-ai-project
uv add torch numpy matplotlib
```

Each later commit fixed something found by reading or running it:

| Commit | Problem | Fix |
|---|---|---|
| `31012420` | `torc` was a typo for `torch`. `torc` is a real but unrelated package on PyPI, for magnetic coil calculations, so the typo would have installed it | Changed to `torch` |
| `349d558f` | `your-project` didn't exist, so `cd` failed, and without `set -e` the script carried on in the wrong folder | `set -euo pipefail`, and `mkdir -p option1-project` before the `cd` |
| `349d558f` | `uv add` warned that `VIRTUAL_ENV` did not match the project environment and would be ignored | `deactivate` before `uv init` |
| `79733050` | The installer ran every time, replacing the installed uv. A second run stopped at `uv init`, and `uv venv` would have replaced the existing `.venv` | A check before each of the four steps |
| `79733050` | Nothing was logged | Loaded `scratch/_output.sh` and added coloured headings |
| `c5562ee6` | `option1-project/` was made in the folder the script was started from, so runs from `scratch/` and from `manual/` left two copies | `cd "$(dirname "$0")"` |
| `6825b5c3` | The committed project was in `scratch/` | Moved it into `manual/`, with no change to its files |
| `57f64878`, `7eebff31` | The second heading said "virtul enviroment" | Corrected to "virtual environment" |
| `a6dcc8b5` | Each new script copied the same colour codes and helpers | Moved `YELLOW`, `CYAN`, `NC`, `heading` and `info_heading` into the shared `scratch/_colors.sh`, which `_output.sh` loads, and removed them from this script |

The finished script, as of `7eebff31`:

```bash
#!/bin/bash

YELLOW='\033[1;33m'
CYAN='\033[1;4;36m'
NC='\033[0m' # no color
heading() { echo -e "${CYAN}*** $1 ***${NC}"; }
info_heading() { echo -e "${YELLOW} $1 ${NC}";  }

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Load the shared output helper from scratch/ at the repository root,
# five folders up from this lesson's scratch/manual/ folder. It copies
# everything this script prints to output.out in this folder. It must be
# loaded before the script changes folders.
. "$(dirname "$0")/../../../../../scratch/_output.sh"

# Work in this script's own folder, manual/, whichever folder it's run
# from, so option1-project/ is always created next to this script.
cd "$(dirname "$0")"

heading "Option 1:  uv venv (recommended)"
echo
heading "Setup uv, python, and generate virtual environment"

# Install uv only when the uv command isn't found. Running Astral's
# installer again would replace the uv that's already installed.
if command -v uv >/dev/null 2>&1; then
  info_heading "uv is already installed: $(uv --version)"
else
  curl -LsSf https://astral.sh/uv/install.sh | sh
  # The installer puts uv in ~/.local/bin, which may not be on this
  # script's PATH yet.
  export PATH="$HOME/.local/bin:$PATH"
fi

# Install Python 3.12 only when uv can't find it. --system skips virtual
# environments, which aren't Python installations, and still finds both
# uv-managed and system versions.
if python_path="$(uv python find --system 3.12 2>/dev/null)"; then
  info_heading "Python 3.12 is already installed: $python_path"
else
  uv python install 3.12
fi

mkdir -p option1-project
cd option1-project

# Create .venv only when it doesn't exist. uv venv on an existing .venv
# would replace it and remove the packages already installed in it.
# Checking for the activate script also catches a .venv folder that was
# only partly created.
if [ -f .venv/bin/activate ]; then
  info_heading ".venv already exists: $(pwd)/.venv"
else
  uv venv
fi
source .venv/bin/activate

heading "Install packages"
uv pip install torch numpy

heading "Create pyproject.toml"
deactivate

# Create the project only when it doesn't exist. uv init stops with an
# error on a project that's already initialized, and set -e would then
# stop the script.
if [ -f my-ai-project/pyproject.toml ]; then
  info_heading "my-ai-project already exists: $(pwd)/my-ai-project"
else
  uv init my-ai-project
fi
cd my-ai-project
uv add torch numpy matplotlib
```

Since `7eebff31`, the only change is `a6dcc8b5`: the five colour lines at the
top (`YELLOW`, `CYAN`, `NC`, `heading` and `info_heading`) moved to
`scratch/_colors.sh`. The rest of the script is the same, and its output
looks the same.

## What I learned

- **Read a script before running it.** One wrong letter, `torc` for
  `torch`, would have installed an unrelated package. A misspelled package
  name can install whatever is published under that name.
- **`curl ... | sh` downloads a script and runs it in one step.** `curl`
  only downloads: without `| sh`, it prints the installer's text and nothing
  runs. I tried removing `| sh` and put it back. Without it, a machine with
  no uv would stop at the next step, `uv python find`, with
  `uv: command not found`. On this machine it made no difference, because
  uv is installed and the script never reaches that line, so a run wouldn't
  have shown the problem. To read the installer before it runs, download it
  to a file first:

  ```bash
  curl -LsSf https://astral.sh/uv/install.sh -o /tmp/uv-install.sh
  sh /tmp/uv-install.sh
  ```

- **A script with no `set -e` keeps going after a failure.** The `cd` into a
  missing folder would have left every later command working in the wrong
  folder.
- **`uv pip` and uv's project commands choose the environment differently.**
  `uv pip install` uses the active environment, the one in `VIRTUAL_ENV`.
  `uv add`, `uv sync` and `uv run` always use the project's own `.venv`,
  next to `pyproject.toml`, and warn when a different environment is active.
  `--active` would make them use the active one instead, but that defeats
  the point of a project owning its environment.
- **`source .venv/bin/activate` only lasts as long as the script.** It sets
  `VIRTUAL_ENV` and the `PATH` for the script's own shell. The terminal that
  ran the script isn't activated afterwards.
- **`uv python find` counts virtual environments.** Without `--system`, it
  returned the repository's `.venv` as "Python 3.12", which isn't an
  installation. `--system` skips environments, but still finds both
  uv-managed and system Pythons, including the system's
  `/usr/bin/python3.12`.
- **Check for the file a step needs, not just the folder.** Checking
  `.venv/bin/activate` and `my-ai-project/pyproject.toml` also catches a
  folder left half-made by an earlier run that stopped.
- **A relative path in a script starts from the folder it's run in, not the
  folder it's saved in.** `cd "$(dirname "$0")"` fixes that. It has to come
  after `_output.sh` is loaded, which also uses `$0` to place `output.out`.
- **A one-line bash function needs a `;` before the closing `}`.** Without
  it, bash reads `}` as another argument, never closes the function, and
  reports the error at the end of the file instead of on the function's
  line.
- **`echo -e` with ANSI codes colours text,** and `\033[0m` at the end
  resets it so the colour doesn't run into the next output. The codes are
  saved in `output.out` too.
- **`uv.lock` makes the project reproducible.** Each time the project was
  deleted and made again, `pyproject.toml`, `uv.lock` and the other files
  came out byte for byte the same, so moving it to `manual/` was a pure
  rename in git.
- **uv's cache makes repeat installs fast.** The 5 GB torch environment
  installed in under a second, because nothing had to be downloaded.

## Still to fix

- `uv pip install torch numpy` doesn't pin versions, so the plain
  `option1-project/.venv` can get different versions on a later run. Only
  the project's `uv.lock` pins them.
