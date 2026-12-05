# Lesson 00-05 scratch files

This README covers `manual/`: the scripts for Build It step 1 of lesson 00-05
(Jupyter notebooks), `../docs/en.md`. Step 1 offers three ways to work with
notebooks, so there is one file for each. The two Jupyter scripts started as
exact copies of the lesson's commands, and have since been fixed to use `uv`
(see [Fixes](#fixes-made-to-the-manual-scripts)).

The other files in this folder are covered elsewhere: `SUMMARY.md` explains
`fixPythonProfiles.sh` and `python-clean.code-profile`.

## Files in manual/

| File | Interface | Runs? |
|---|---|---|
| `01-pick-your-interface-jupyterlab.sh` | JupyterLab | Yes, after the fixes |
| `01-pick-your-interface-jupyternotebook.sh` | Jupyter Notebook | Yes, after the fixes |
| `01-pick-your-interface-jupyter-extension.sh` | VS Code with the Jupyter extension | Yes |
| `01-pick-your-interface-jupyter-extension-README.md` | VS Code with the Jupyter extension | Instructions: nothing to run |
| `output.out` | | Output of the runs below. Not committed. |

## What each script does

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
  installed in `.venv` (from `requirements.txt`), at `.venv/bin/jupyter`. But
  without activating `.venv`, the shell can't find `jupyter`, so the second
  line fails too.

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
