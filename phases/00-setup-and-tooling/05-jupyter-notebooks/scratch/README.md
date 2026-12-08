# Lesson 00-05 Notes

## Lesson Summary

Lesson 00-05, [Jupyter Notebooks](../docs/en.md), teaches how to work in
notebooks: the tool most AI papers, tutorials and courses use to try out
code. A notebook is a list of code and markdown cells. A kernel, a separate
Python process, runs each cell and keeps its variables in memory, so later
cells can use them. The lesson's rule is **explore in notebooks, ship in
scripts**.

The lesson covers:

- Three ways to open a notebook: JupyterLab, Jupyter Notebook, or VS Code
  with the Jupyter extension.
- Keyboard shortcuts for command mode and edit mode.
- Code cells and markdown cells.
- Magic commands such as `%timeit`, `%%time`, `%matplotlib inline`, `!` for
  shell commands and `%env`.
- Rich output: tables, plots and images shown under the cell.
- Google Colab, a free notebook service in the cloud with a GPU.
- When to use a notebook and when to use a script, and three common traps:
  running cells out of order, hidden state from deleted cells, and memory
  that isn't freed.

### What I did

| Part | What I did | Details |
|---|---|---|
| Step 1 | Wrote a script for each of the three interfaces, then fixed the two Jupyter scripts to use `uv` | [Step 1](#step-1-what-each-script-does) |
| Steps 2 to 5 | Tried the shortcuts, cell types, magic commands and rich output in a notebook for each step, run on the repository's `.venv` | [Step 2](#step-2-keyboard-shortcuts-that-matter), [Step 3](#step-3-cell-types), [Step 4](#step-4-magic-commands), [Step 5](#step-5-display-rich-output-inline) |
| Step 6 | Ran the step 4 notebook on Colab with a T4 GPU runtime | [Step 6](#step-6-google-colab) |
| Exercises | Timed a list comprehension against NumPy, loaded and plotted a CSV, and ran `notebook_tips.py` on a Colab T4 with a PyTorch branch for each function | [Exercises](#exercises) |
| VS Code setup | A clean Python profile, and a script that makes the system prefer IPv4 over IPv6 | [Scratch Files Summary](#scratch-files-summary) |

### What I learned

- **This repository's `.venv` has no `pip`, and `jupyter` isn't on the
  PATH.** The lesson's `pip install` and `jupyter lab` commands fail here.
  `uv pip install` and `uv run jupyter` work, and `!uv pip install` does the
  same inside a notebook.
- **A notebook's kernel runs in the notebook's own folder.** Relative paths,
  such as the step 5 image and the exercise 2 CSV, start from there, not
  from the folder Jupyter was started in.
- **NumPy was about 10 to 18 times faster than a list comprehension in my runs,**
  and a GPU is faster again for large arrays. Exercise 3 measured the T4 at 62.5 times
  faster than NumPy for squaring 1,000,000 numbers.
- **GPU timings need care.** Warm up once before timing, call
  `torch.cuda.synchronize()` before and after, and make tensors with
  `device="cuda"`, or the work runs on the CPU.
- **Selecting a GPU in Colab doesn't guarantee one.** Two of my exercise 3
  runs got no GPU, even with the T4 runtime selected.
- **Colab saves Google account details in each notebook it runs.** I remove
  them from every download before committing.
- **`matplotlib.use("Agg")` stops plots appearing under a cell.** It only
  saves them to files.
- **The lesson leaves some things out.** Step 4's `model.fit` example isn't
  defined, step 5 needs an `architecture.png` that the lesson doesn't
  supply, and exercise 2 doesn't name a CSV.

## Scratch Files Summary

Helper files for setting up a clean Python and Jupyter workspace in VS Code on Linux. They're in [`fix-vscode-profile/`](fix-vscode-profile/), next to `manual/`.

| File | Type | Purpose |
|------|------|---------|
| [`fixPythonProfiles.sh`](fix-vscode-profile/fixPythonProfiles.sh) | Bash script | Makes the system prefer IPv4 over IPv6 when it resolves hostnames |
| [`python-clean.code-profile`](fix-vscode-profile/python-clean.code-profile) | VS Code profile export (JSON) | A reusable "Python Clean Template" profile with settings, snippets, and extensions |
| [`requirements.txt`](fix-vscode-profile/requirements.txt) | pip requirements | The Python packages for the notebooks: `numpy`, `matplotlib`, `jupyter` and `pandas` |

---

### `fixPythonProfiles.sh`

```bash
#!/bin/bash

sudo sed -i 's/#precedence ::ffff:0:0\/96  100/precedence ::ffff:0:0\/96  100/' /etc/gai.conf
```

#### What it does

- Edits `/etc/gai.conf`, the glibc config file that controls address sorting for `getaddrinfo()` (RFC 6724).
- Uncomments the line `precedence ::ffff:0:0/96  100`. This gives IPv4-mapped addresses the highest precedence, so programs try IPv4 before IPv6.
- Needs `sudo` because `/etc/gai.conf` is owned by root.

#### Why it helps

On networks where IPv6 is advertised but does not work, connections stall until the IPv6 attempt times out. The symptoms include slow or hanging VS Code Marketplace downloads (for example when you import a profile and its extensions install), slow `pip install`, and slow kernel or package downloads. With IPv4 first, these connections succeed at once.

#### Notes

- The change is system-wide and takes effect for new processes. No reboot is needed. Restart VS Code to pick it up.
- The `sed` pattern must match the commented line exactly, including the **two spaces** before `100`. If your distro formats the line differently, the script does nothing and prints no error. Check with:

  ```bash
  grep precedence /etc/gai.conf
  ```

- To undo it, put the `#` back in front of the line.
- Run it from `scratch/` with `./fix-vscode-profile/fixPythonProfiles.sh` (the file is already executable).

---

### `python-clean.code-profile`

A VS Code **Profile** export named **Python Clean Template** (icon: `snake`). To import it, open the Command Palette and run **Profiles: Import Profile...**, then select this file. Disable GitHub Copilot Chat first, or the import fails. See [Activating Copilot after import](#activating-copilot-after-import).

#### Settings

```json
{
    "python.analysis.autoImportCompletions": true,
    "python.analysis.fixAll": ["source.unusedImports"],
    "editor.defaultFormatter": "charliermarsh.ruff",
    "workbench.startupEditor": "none",
    "chat.disableAIFeatures": true
}
```

| Setting | Effect |
|---------|--------|
| `python.analysis.autoImportCompletions` | Pylance suggests symbols that are not imported yet and adds the import for you |
| `python.analysis.fixAll` | **Fix All** removes unused imports |
| `editor.defaultFormatter` | Ruff formats code |
| `workbench.startupEditor` | VS Code opens with no Welcome page |
| `chat.disableAIFeatures` | Turns off VS Code's built-in AI chat features (see [Activating Copilot after import](#activating-copilot-after-import)) |

#### Snippets (`python.json`)

25 Python snippets. Each one inserts a code block with tab stops for its blanks.

| Group | Prefixes |
|-------|----------|
| Conditionals | `if`, `if/else`, `elif`, `else` |
| Loops | `while`, `while/else`, `for`, `for/else` |
| Exceptions | `try/except`, `try/finally`, `try/except/else`, `try/except/finally`, `try/except/else/finally` |
| Functions and classes | `def`, `def(class method)`, `def(static class method)`, `def(abstract class method)`, `class`, `lambda` |
| Async | `async/def`, `async/for`, `async/for/else`, `async/with` |
| Other | `with`, `__main__` |

#### Extensions

| Category | Extensions |
|----------|------------|
| Python core | `ms-python.python`, `ms-python.vscode-pylance`, `ms-python.debugpy`, `ms-python.vscode-python-envs` |
| Python helpers | `charliermarsh.ruff`, `kevinrose.vsc-python-indent`, `njpwerner.autodocstring`, `mukundan.python-docs` |
| Jupyter | `ms-toolsai.jupyter`, `ms-toolsai.jupyter-keymap`, `ms-toolsai.jupyter-renderers`, `ms-toolsai.vscode-jupyter-cell-tags`, `ms-toolsai.vscode-jupyter-slideshow` |
| AI assistants | `anthropic.claude-code`, `andrepimenta.claude-code-chat`, `huggingface.huggingface-vscode-chat`, `github.copilot-chat` (**disabled**) |
| Remote and containers | `ms-vscode-remote.remote-containers`, `ms-vscode-remote.remote-ssh`, `ms-vscode-remote.remote-ssh-edit`, `ms-vscode-remote.remote-wsl`, `ms-vscode-remote.vscode-remote-extensionpack`, `ms-vscode.remote-explorer`, `ms-vscode.remote-server`, `ms-azuretools.vscode-docker`, `ms-kubernetes-tools.vscode-kubernetes-tools` |
| Other languages and formats | `golang.go`, `esbenp.prettier-vscode`, `tamasfe.even-better-toml`, `wholroyd.jinja` |
| Productivity | `alefragnani.bookmarks` |

#### Activating Copilot after import

> **Important:** You must disable GitHub Copilot Chat **before** you import this profile. Otherwise the import fails.

##### Why the import fails

Current versions of VS Code load GitHub Copilot Chat automatically every time VS Code opens. The profile was exported with its own record of `github.copilot-chat`, and importing the profile tries to install that recorded version. That version is older than the one VS Code already has loaded, so the install of the older Copilot Chat fails, and the profile import fails with it.

The template avoids the conflict by marking `github.copilot-chat` as **disabled** and by setting `"chat.disableAIFeatures": true`. VS Code then skips Copilot Chat during the import. This only works if Copilot Chat is also disabled in the VS Code instance that does the import.

##### Steps

1. **Before import, disable Copilot Chat.** In the Extensions view (`Ctrl+Shift+X`), find **GitHub Copilot Chat** (`github.copilot-chat`) and select **Disable**. Reload the window (**Developer: Reload Window**).
2. **Import the profile.** Open the Command Palette (`Ctrl+Shift+P`), run **Profiles: Import Profile...**, and select `fix-vscode-profile/python-clean.code-profile`.
3. **After import, enable the extension by hand.** In the Extensions view, find **GitHub Copilot Chat** and select **Enable**. VS Code uses the version that ships with it, not the older one recorded in the profile. Enabling it also sets `chat.disableAIFeatures` back to `false` automatically, so you do not need to change that setting yourself.
4. **Reload the window** if Copilot Chat does not appear right away.

#### Global state

The export also stores UI layout state: which panels and views are visible, and the order of the Activity Bar items. This keeps the workbench layout the same on every machine that imports the profile.

---

### How the two files fit together

1. Run `fix-vscode-profile/fixPythonProfiles.sh` once so that network calls do not stall on broken IPv6.
2. Disable GitHub Copilot Chat, then import `fix-vscode-profile/python-clean.code-profile` in VS Code (see [Activating Copilot after import](#activating-copilot-after-import)). Its ~30 extensions then download from the Marketplace without timeouts.
3. Open the lesson notebooks with a consistent Python and Jupyter setup.

---

## Scratch files

This section covers `manual/`: my files for the Build It steps of lesson 00-05
(Jupyter notebooks), [`../docs/en.md`](../docs/en.md).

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
- **Step 5: Display rich output inline.** A note and a notebook that shows a
  table, a plot and an image under their cells, plus the image file the
  lesson leaves out (see [Step 5](#step-5-display-rich-output-inline)).
- **Step 6: Google Colab.** Done in the browser: the step 4 notebook run on
  Colab, the results downloaded, and a note comparing them with this machine
  (see [Step 6](#step-6-google-colab)).

The other files in `scratch/` are in [`fix-vscode-profile/`](fix-vscode-profile/), and
[Scratch Files Summary](#scratch-files-summary) above explains them. My work on
the lesson's exercises is in [`exercises/`](exercises/) (see
[Exercises](#exercises) below).

### Files in manual/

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
| `05-display-rich-output-inline.md` | 5 | Note: rich output, what I found when trying it, and the notebook's results |
| `05-display-rich-output-inline.ipynb` | 5 | The notebook that shows a table, a plot and an image inline |
| `architecture.png` | 5 | The image the step 5 notebook displays: the notebook's plot, saved as a file |
| `06-google-collab.md` | 6 | Note: Colab, how I ran the step 4 notebook there, and how the results compare |
| `06-google-collab.ipynb` | 6 | The step 4 notebook with its Colab results, downloaded from Colab |
| `requirements.txt` | 2 to 5 | Installs `ipykernel`, which VS Code needs to run notebook cells |
| `output.out` | 1 | Output of the step 1 runs below. Not committed. |

### Step 1: What each script does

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

#### 01-pick-your-interface-jupyterlab.sh

1. Installs JupyterLab into the repository's `.venv` with
   `uv pip install jupyterlab`.
2. Checks the install with `uv pip show jupyterlab` (name, version and
   location).
3. Checks that the program runs with `uv run jupyter lab --version`.
4. Starts it with `uv run jupyter lab`. JupyterLab is the full notebook IDE:
   tabs, a file browser and a terminal in the browser.

#### 01-pick-your-interface-jupyternotebook.sh

The same four steps for the classic, simpler interface:
`uv pip install notebook`, `uv pip show notebook`,
`uv run jupyter notebook --version`, then `uv run jupyter notebook`.

Both Jupyter commands start a local server and print its address, such as
`http://localhost:8888/lab?token=...`. They normally open that address in
your browser. The server keeps running until you press `Ctrl+C` (twice to skip
the "Shutdown this Jupyter server?" question), and the file browser starts in
the folder you ran the script from.

#### 01-pick-your-interface-jupyter-extension.sh

Installs the two VS Code extensions with the `code` command, one section
each, then lists them with `code --list-extensions` to confirm:

- `ms-toolsai.jupyter`, the Jupyter extension
- `ms-python.python`, which lets VS Code find the repository's `.venv`

`01-pick-your-interface-jupyter-extension-README.md` gives the same steps by
hand, and explains how to choose `.venv` as the notebook's kernel.

### How to run them

From the `scratch/` folder:

```bash
cd phases/00-setup-and-tooling/05-jupyter-notebooks/scratch
bash manual/01-pick-your-interface-jupyterlab.sh
bash manual/01-pick-your-interface-jupyternotebook.sh
bash manual/01-pick-your-interface-jupyter-extension.sh
```

Each script still writes its log to `manual/output.out`, next to the script.

To capture the output without a browser tab opening each time, I ran them
with `BROWSER=true`, and stopped each server once it printed its address.

#### Before the fixes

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

#### After the fixes

`manual/output.out` holds every run, before and after: each command,
everything it printed and its exit code. Like every `output.out` in a lesson,
it stays on my machine: `.gitignore` keeps it out of git. The last run of each
script is the one below, with the progress messages and checks.

| Script | Install | Checks | Server |
|---|---|---|---|
| JupyterLab | `Checked 1 package`: already installed, nothing changed | `uv pip show`: jupyterlab 4.6.7 in `.venv`. `--version`: 4.6.7 | Started at `http://localhost:8888/lab`. Stopped cleanly, exit 0. |
| Jupyter Notebook | `Checked 1 package`: already installed, nothing changed | `uv pip show`: notebook 7.6.5 in `.venv`. `--version`: 7.6.5 | Started at `http://localhost:8888/tree`. Stopped cleanly, exit 0. |
| VS Code extension | Both reported `already installed` (v2025.9.1 and v2026.10.0) | `code --list-extensions` listed both | No server. Exit 0. |

Both servers ran on Jupyter Server 2.21.1.

The server's address includes a `token=` value, a one-time password for that
server. The tokens in `output.out` stopped working when the servers stopped.

#### VS Code extension script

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

### Bugs and problems found

Both are fixed; see the next section for how.

- **`pip` isn't on the PATH.** The repository's `.venv` was made with `uv`,
  which doesn't put `pip` in the environment, and scripts don't activate
  `.venv` anyway. So `pip install` fails with `command not found`.
- **`jupyter` isn't on the PATH either.** JupyterLab and Notebook were already
  installed in `.venv` (from [`fix-vscode-profile/requirements.txt`](fix-vscode-profile/requirements.txt)), at
  `.venv/bin/jupyter`. But without activating `.venv`, the shell can't find
  `jupyter`, so the second line fails too.

### Fixes made to the manual scripts

| Problem | Fix |
|---|---|
| `pip` isn't on the PATH | `uv pip install ...`: uv finds the repository's `.venv` by searching from the current folder upward |
| `jupyter` isn't on the PATH | `uv run jupyter ...`: runs the program from that same `.venv` without activating it |
| Errors weren't logged and didn't stop the script | `set -euo pipefail` and the shared `_output.sh` helper |

The repository has no `pyproject.toml`, so `uv run` uses `.venv` as it is and
doesn't try to sync or change it.

### Known issues

- **Run the Jupyter scripts from inside the repository.** uv finds `.venv` by
  searching from the folder you're in. From outside the repository,
  `uv pip install` stops with `No virtual environment found`.
- **The notebook file browser starts in the current folder.** Run from
  `scratch/`, it shows `manual/` and `fix-vscode-profile/`, but not the rest
  of the lesson or the repository.
- **Port 8888 may be taken.** If another Jupyter server is already running,
  the new one picks the next free port, such as 8889. The address it prints
  is always the right one.

### Step 2: Keyboard shortcuts that matter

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
`manual/requirements.txt` installs it on a fresh setup. From the `scratch/`
folder:

```bash
uv pip install -r manual/requirements.txt
```

### Step 3: Cell types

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

### Step 4: Magic commands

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

Besides `ipykernel` from `manual/requirements.txt`, steps 3 and 4 use
NumPy, matplotlib and scikit-learn. All three are in the `requirements.txt` at
the repository root, so they need no entry in `manual/requirements.txt`.

### Step 5: Display rich output inline

Step 5 covers rich output: tables, plots and images that a notebook draws
under the cell instead of showing plain text. `05-display-rich-output-inline.md`
covers the lesson's three examples and what I found:

| Lesson example | What I found |
|---|---|
| A pandas `DataFrame` as the last line of a cell | Works: a formatted HTML table of three models |
| A matplotlib line plot with `plt.show()` | Works: the plot appears under the cell |
| `display(Image(filename="architecture.png"))` | The lesson doesn't include `architecture.png`, so the cell fails with `FileNotFoundError`. I saved the plot from the second example as `architecture.png`. |

The image path is relative to the notebook's folder, because every kernel
starts there, whichever folder Jupyter is started from. So
`architecture.png` has to stay in `manual/` with the notebook. The note
explains why, and lists the cases where the path breaks.

`05-display-rich-output-inline.ipynb` runs the three examples in its own
cells, in order, on the repository's `.venv`. The note lists each cell's
saved output.

Step 5 uses pandas and matplotlib, from the `requirements.txt` at the
repository root, and IPython, which comes with `ipykernel` from
`manual/requirements.txt`.

### Step 6: Google Colab

Step 6 runs a notebook on Google Colab, a free Jupyter service in the cloud
with a GPU. There's nothing to install or run on this machine.
`06-google-collab.md` covers the lesson's steps and how Colab differs from
local Jupyter.

I uploaded `04-magic-commands.ipynb` to Colab, chose the T4 GPU runtime, ran
all six cells, and downloaded the results as `06-google-collab.ipynb`. Colab
also offered to save it to Google Drive, but I downloaded it by hand instead
of connecting Drive. `04-magic-commands.ipynb` still holds the results from
this machine.

| What I found | Details |
|---|---|
| It ran without changes | Every cell worked as it does here. `uv` is installed on Colab, so `!uv pip install` works, using the system Python in `/usr`. |
| A different Python | Colab ran Python 3.13.16; `.venv` has 3.12.16 |
| Slower here, and the GPU didn't help | `%timeit` took 44.4 µs against 23 μs here, and `model.fit` 387 ms against 305 ms. Both run only on the CPU. |
| `CUDA_VISIBLE_DEVICES` isn't set | Cell 6 gives the same `UsageError` on Colab. Colab doesn't set the variable, so the error doesn't mean the GPU is missing. |
| Google account details in the file | Colab saves the display name, user ID and time zone of whoever ran each cell. I removed them before committing. |

The note lists each cell's Colab output, and the lesson's items that the
notebook doesn't use: `google.colab.files`, `drive.mount()` and the session
timeout.

---

## Exercises

[`exercises/`](exercises/) holds my work on the three exercises at the end of
lesson 00-05. Each exercise has a notebook and a note with the same name; the
note explains what the notebook does and what its results show.

| Exercise | Note | What it does | Result |
|---|---|---|---|
| 1 | [`00-05-Exercises-01.md`](exercises/00-05-Exercises-01.md) | `%timeit` comparison of a list comprehension and NumPy, each making 100,000 random numbers | NumPy about 11.5 times faster: 536 μs against 6.19 ms |
| 2 | [`00-05-Exercises-02.md`](exercises/00-05-Exercises-02.md) | Loads a CSV, shows it as a table, and plots a bar chart of a pivot table, then passes Restart & Run All | Both code cells ran from a fresh kernel with no errors |
| 3 | [`00-05-Exercises-03.md`](exercises/00-05-Exercises-03.md) | `code/notebook_tips.py` split into Colab cells, with a PyTorch GPU branch added to each function, run on a Colab T4 and on my machine without a GPU | Both runs printed all five sections with no errors. On the T4, squaring 1,000,000 numbers was 62.5 times faster than NumPy |

| File | Exercise | What it is |
|---|---|---|
| `00-05-Exercises-01.ipynb` | 1 | The timing notebook |
| `00-05-Exercises-02.ipynb` | 2 | The CSV and plot notebook |
| `00-05-Exercises-03.ipynb` | 3 | The notebook, with the PyTorch GPU branches |
| `00-05-Exercises-03-gpu-output.out` | 3 | The exercise 3 output from Colab, on a Tesla T4 |
| `00-05-Exercises-03-no-gpu-output.out` | 3 | The exercise 3 output from my machine, without a GPU |
| `notebook_plot.png` | 3 | The plot that `notebook_tips.py` saves |

Things to know:

- Exercise 2 reads `sample.csv` from the `csv-sql-question-workbench` project
  with a relative path from `exercises/`, so the notebook has to stay in that
  folder.
- Exercise 3 runs PyTorch on the GPU when `torch.cuda.is_available()`
  returns `True`, and the lesson's NumPy code otherwise. The same notebook
  runs on Colab and on a machine without a GPU.
- The exercise 3 notebook only keeps the output of its last run. The two
  `.out` files hold the output of each run, and the note compares them.
- The two exercise 3 runs were on different machines. Colab's CPU took about
  twice as long as mine for the same NumPy work, so the GPU figures compare
  the T4 with Colab's CPU.
- `notebook_plot.png` is from the run without a GPU. The Colab run saved its
  plot on Colab's disk, which isn't kept after the session (step 6).
- Colab adds my Google account details to the notebook's metadata each time
  it runs. I remove them from every download before committing, as in
  step 6.
