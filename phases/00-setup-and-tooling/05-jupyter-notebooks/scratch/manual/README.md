# Lesson 00-05 scratch files

This README covers `manual/`: my files for the Build It steps of lesson 00-05
(Jupyter notebooks), `../../docs/en.md`.

- **Step 1: Pick your interface.** The lesson offers three ways to work with
  notebooks, so there is one file for each. The two Jupyter scripts started as
  exact copies of the lesson's commands, and have since been fixed to use `uv`
  (see [Fixes](#fixes-made-to-the-manual-scripts)).
- **Step 2: Keyboard shortcuts that matter.** Done by hand in a notebook, so
  there is no script: a note and the practice notebook (see
  [Step 2](#step-2-keyboard-shortcuts-that-matter)).
- **Step 3: Cell types.** Also done by hand: a note and the notebook I tried
  code and markdown cells in (see [Step 3](#step-3-cell-types)).
- **Step 4: Magic commands.** A note and a notebook that runs each of the
  lesson's magic commands, with the changes this setup needed (see
  [Step 4](#step-4-magic-commands)).

The other files in `scratch/` are in `../fix-vscode-profile/`, and its
`SUMMARY.md` explains them.

## Files in manual/

| File | Step | What it is |
|---|---|---|
| `01-pick-your-interface-jupyterlab.sh` | 1: JupyterLab | Script. Runs after the fixes. |
| `01-pick-your-interface-jupyternotebook.sh` | 1: Jupyter Notebook | Script. Runs after the fixes. |
| `01-pick-your-interface-jupyter-extension.sh` | 1: VS Code with the Jupyter extension | Script. Runs. |
| `01-pick-your-interface-jupyter-extension-README.md` | 1: VS Code with the Jupyter extension | Instructions: nothing to run |
| `02-keyboard-shortcuts-that-matter.md` | 2 | Note: the modes and shortcuts, and how to try them |
| `02-keyboard-shortcuts-practice.ipynb` | 2 | The notebook I practised the shortcuts in |
| `03-cell-types.md` | 3 | Note: code and markdown cells, and how to try them |
| `03-cell-types.ipynb` | 3 | The notebook I tried the cell types in |
| `04-magic-commands.md` | 4 | Note: the magic commands, what I found when trying them, and the notebook's results |
| `04-magic-commands.ipynb` | 4 | The notebook that runs each magic command |
| `requirements.txt` | 2 to 4 | Installs `ipykernel`, which VS Code needs to run notebook cells |
| `output.out` | 1 | Output of the step 1 runs below. Not committed. |

## Step 1: What each script does

All three scripts start the same way:

- `set -euo pipefail` stops the script at the first failed command, an unset
  variable, or a failure anywhere in a pipeline.
- They load the shared helper `scratch/_output.sh` from the repository root,
  five folders up from `manual/`. Everything a script prints goes to the
  screen and to `manual/output.out`, under a header line with the date, time
  and script name.
- Before each section, they print a message saying what comes next, such as
  `Installing JupyterLab into .venv...`, with a blank line between sections.
  Each install is followed by a check, so `output.out` shows what happened
  and that it worked.

### 01-pick-your-interface-jupyterlab.sh

1. Installs JupyterLab into the repository's `.venv` with
   `uv pip install jupyterlab`.
2. Checks the install with `uv pip show jupyterlab` (name, version and
   location).
3. Checks that the program runs with `uv run jupyter lab --version`.
4. Starts it with `uv run jupyter lab`. JupyterLab is the full notebook IDE:
   tabs, a file browser and a terminal in the browser.

### 01-pick-your-interface-jupyternotebook.sh

The same four steps for the classic, simpler interface:
`uv pip install notebook`, `uv pip show notebook`,
`uv run jupyter notebook --version`, then `uv run jupyter notebook`.

Both Jupyter commands start a local server and print its address, such as
`http://localhost:8888/lab?token=...`. They normally open that address in
your browser. The server keeps running until you press `Ctrl+C` (twice to skip
the "Shutdown this Jupyter server?" question), and the file browser starts in
the folder you ran the script from.

### 01-pick-your-interface-jupyter-extension.sh

Installs the two VS Code extensions with the `code` command, one section
each, then lists them with `code --list-extensions` to confirm:

- `ms-toolsai.jupyter`, the Jupyter extension
- `ms-python.python`, which lets VS Code find the repository's `.venv`

`01-pick-your-interface-jupyter-extension-README.md` gives the same steps by
hand, and explains how to choose `.venv` as the notebook's kernel.

## How I ran them

From the `manual/` folder:

```bash
cd phases/00-setup-and-tooling/05-jupyter-notebooks/scratch/manual
bash 01-pick-your-interface-jupyterlab.sh
bash 01-pick-your-interface-jupyternotebook.sh
bash 01-pick-your-interface-jupyter-extension.sh
```

To capture the output without a browser tab opening each time, I ran them
with `BROWSER=true`, and stopped each server once it printed its address.

### Before the fixes

The original scripts, exactly as in the lesson:

```bash
pip install jupyterlab
jupyter lab
```

| Script | Result |
|---|---|
| JupyterLab | `pip: command not found`, then `jupyter: command not found`. Exit 127. |
| Jupyter Notebook | `pip: command not found`, then `jupyter: command not found`. Exit 127. |
| VS Code extension | No script before the fixes. The lesson only says to install the "Jupyter" extension, so there was no command to copy; the script was written later with the fixes already in place. |

The originals had no `set -e`, so after `pip` failed, the second line ran and
failed too. Exit code 127 means "command not found".

### After the fixes

`manual/output.out` holds every run, before and after: each command,
everything it printed and its exit code. Like every `output.out` in a lesson,
it stays on my machine: `.gitignore` keeps it out of git. The last run of each
script is the one below, with the progress messages and checks.

| Script | Install | Checks | Server |
|---|---|---|---|
| JupyterLab | `Checked 1 package`: already installed, nothing changed | `uv pip show`: jupyterlab 4.6.7 in `.venv`. `--version`: 4.6.7 | Started at `http://localhost:8888/lab`. Stopped cleanly, exit 0. |
| Jupyter Notebook | `Checked 1 package`: already installed, nothing changed | `uv pip show`: notebook 7.6.5 in `.venv`. `--version`: 7.6.5 | Started at `http://localhost:8888/tree`. Stopped cleanly, exit 0. |
| VS Code extension | Both reported `already installed` (v2025.9.1 and v2026.10.0) | `code --list-extensions` listed both | No server. Exit 0. |

Both servers ran on Jupyter Server 2.21.1, serving files from `manual/`.

The server's address includes a `token=` value, a one-time password for that
server. The tokens in `output.out` stopped working when the servers stopped.

### VS Code extension script

The first run of `01-pick-your-interface-jupyter-extension.sh` installed the
extensions into my default VS Code profile, which had neither before. Each
`code --install-extension` also installed the extensions the main one depends
on:

| Command | Installed |
|---|---|
| `code --install-extension ms-toolsai.jupyter` | Jupyter v2025.9.1, Jupyter Keymap, Jupyter Notebook Renderers, Jupyter Cell Tags, Jupyter Slide Show |
| `code --install-extension ms-python.python` | Python v2026.10.0, Pylance, Python Debugger, Python Environments |

Running it again only reports each extension as `already installed`. To
update to a newer version, `code --install-extension` needs `--force`.

Two things in the output look like problems but aren't:

- In the first run, each `code` command printed a `DeprecationWarning` about
  `url.parse()`. It comes from inside the `code` command itself, not the
  script, and doesn't affect the install. The second run didn't print it.
- The final check listed four extensions, not two. The `grep` pattern
  `ms-toolsai.jupyter` also matches `ms-toolsai.jupyter-keymap` and
  `ms-toolsai.jupyter-renderers`, because the names start the same way.

## Bugs and problems found

Both are fixed; see the next section for how.

- **`pip` isn't on the PATH.** The repository's `.venv` was made with `uv`,
  which doesn't put `pip` in the environment, and scripts don't activate
  `.venv` anyway. So `pip install` fails with `command not found`.
- **`jupyter` isn't on the PATH either.** JupyterLab and Notebook were already
  installed in `.venv` (from `../fix-vscode-profile/requirements.txt`), at
  `.venv/bin/jupyter`. But without activating `.venv`, the shell can't find
  `jupyter`, so the second line fails too.

## Fixes made to the manual scripts

| Problem | Fix |
|---|---|
| `pip` isn't on the PATH | `uv pip install ...`: uv finds the repository's `.venv` by searching from the current folder upward |
| `jupyter` isn't on the PATH | `uv run jupyter ...`: runs the program from that same `.venv` without activating it |
| Errors weren't logged and didn't stop the script | `set -euo pipefail` and the shared `_output.sh` helper |

The repository has no `pyproject.toml`, so `uv run` uses `.venv` as it is and
doesn't try to sync or change it.

## Known issues

- **Run the Jupyter scripts from inside the repository.** uv finds `.venv` by
  searching from the folder you're in. From outside the repository,
  `uv pip install` stops with `No virtual environment found`.
- **The notebook file browser starts in the current folder.** Run from
  `manual/`, it shows only `manual/`. To browse the whole lesson or the
  repository, run the script from that folder instead.
- **Port 8888 may be taken.** If another Jupyter server is already running,
  the new one picks the next free port, such as 8889. The address it prints
  is always the right one.

## Step 2: Keyboard shortcuts that matter

Step 2 teaches how to operate a notebook from the keyboard. It's all done by
hand in the Jupyter interface, so there is no script to run or log.
`02-keyboard-shortcuts-that-matter.md` covers it:

- The two modes: command mode (`Escape`) for working with whole cells, and
  edit mode (`Enter`) for typing inside a cell.
- The command mode shortcuts (`Shift+Enter`, `A`, `B`, `DD`, `M`, `Y`, `Z`,
  `Ctrl+Shift+H`) and edit mode shortcuts (`Tab`, `Shift+Tab`, `Ctrl+/`).
- Eight short steps that try every shortcut once in a notebook.

I went through those steps in VS Code, in `02-keyboard-shortcuts-practice.ipynb`.
It runs on the repository's `.venv`, which VS Code picks because of the
`python.defaultInterpreterPath` setting in `.vscode/settings.json` at the
repository root (a local file that git ignores). The note lists what each of
its four cells holds.

Running notebook cells needs `ipykernel` in `.venv`. It was already there, and
`requirements.txt` in this folder installs it on a fresh setup:

```bash
uv pip install -r requirements.txt
```

## Step 3: Cell types

Step 3 covers the two kinds of cell, and is also done by hand with no script.
`03-cell-types.md` covers:

- Code cells, which run Python and show the value of the last line, and
  markdown cells, which render formatted text. `M` and `Y` switch between them.
- The lesson's NumPy example. With NumPy 2 (2.5.5 in `.venv`), its output
  shows each number as `np.float64(...)`, where the lesson shows plain
  numbers such as `(0.0032, 0.9987)`. The values are the same.
- What markdown cells support: headers, bold, italic, LaTeX math, tables and
  images.

I tried them in VS Code in `03-cell-types.ipynb`: one code cell with the
NumPy example and three markdown cells. The note lists each cell and the
output that was saved.

## Step 4: Magic commands

Step 4 covers magic commands: lines starting with `%` or `%%` that Jupyter
handles itself, and `!` for shell commands. `04-magic-commands.md` lists the
lesson's five commands and what changed when I ran them here:

| Lesson command | What I found |
|---|---|
| `%timeit np.random.randn(10000)` | Works. It doesn't keep the result; `%time data = ...` does. |
| `%%time` with `model.fit(X_train, y_train, epochs=10)` | `%%time` must be alone on the first line. The lesson's `model` is only an example, so I used a scikit-learn `MLPClassifier` with `max_iter=10` instead. |
| `%matplotlib inline` | Works, with no output |
| `!pip install scikit-learn` | Fails: the uv-made `.venv` has no pip. `!uv pip install scikit-learn` works, the same fix as the step 1 scripts. |
| `%env CUDA_VISIBLE_DEVICES` | `UsageError`, because there's no GPU and the variable isn't set |

`04-magic-commands.ipynb` runs each of them in its own cell, in order, on the
repository's `.venv`. The note lists each cell's saved output, such as
`23 μs ± 566 ns per loop` for `%timeit`.

Besides `ipykernel` from `requirements.txt`, steps 3 and 4 use NumPy,
matplotlib and scikit-learn. NumPy and matplotlib come from
`../fix-vscode-profile/requirements.txt`. scikit-learn isn't listed in any
requirements file, but it was already in `.venv`. On a fresh setup, run
`uv pip install scikit-learn` first: cell 4 of the step 4 notebook installs
it too, but cell 2 imports it before then.
