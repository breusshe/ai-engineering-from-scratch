# Step 1: Pick your interface (VS Code)

The lesson's third option is VS Code with the Jupyter extension. Like
JupyterLab and Jupyter Notebook, it opens and saves the same `.ipynb` files.

To install the extensions in one go, run the script next to this file from
the `scratch/` folder. It runs the commands from
[Install from the terminal](#install-from-the-terminal):

```bash
bash manual/01-pick-your-interface-jupyter-extension.sh
```

The steps below do the same by hand, and explain what the script does.

## What gets installed

| Extension | ID | Why |
|---|---|---|
| Jupyter | `ms-toolsai.jupyter` | Opens, runs and saves notebooks inside VS Code |
| Python | `ms-python.python` | Finds Python environments such as the repository's `.venv` |

Installing Jupyter also adds a few small companion extensions it depends on,
such as Jupyter Keymap and Jupyter Notebook Renderers.

## Install from VS Code

1. Open the Extensions view: **View > Extensions**, or `Ctrl+Shift+X`.
2. Search for `Jupyter`.
3. Choose the one published by **Microsoft** (ID `ms-toolsai.jupyter`) and
   select **Install**.
4. Search for `Python`, choose the one published by **Microsoft** (ID
   `ms-python.python`), and select **Install**.

## Install from the terminal

The `code` command does the same thing. These are the commands in
`01-pick-your-interface-jupyter-extension.sh`:

```bash
code --install-extension ms-toolsai.jupyter
code --install-extension ms-python.python
```

To check that they're installed:

```bash
code --list-extensions | grep -E 'ms-toolsai.jupyter|ms-python.python'
```

Extensions belong to a VS Code profile. Both commands use the profile VS Code
opens by default. To install into another profile, add
`--profile "Profile Name"`. The `Python Clean Template` profile in
[`../fix-vscode-profile/python-clean.code-profile`](../fix-vscode-profile/python-clean.code-profile) already lists both
extensions, so importing that profile installs them too (see
[`python-clean.code-profile`](../README.md#python-cleancode-profile) in the scratch folder's README).

## Run a notebook with the repository's .venv

A notebook runs its code in a *kernel*, a Python process in the environment
you choose. VS Code needs the `ipykernel` package in that environment. The
repository's `.venv` already has it: `jupyter`, which includes it, is listed
in [`../fix-vscode-profile/requirements.txt`](../fix-vscode-profile/requirements.txt). To add it to a different
environment:

```bash
uv pip install ipykernel
```

Then:

1. Open the repository folder in VS Code (**File > Open Folder**).
2. Create a notebook: **File > New File**, then **Jupyter Notebook**, or open
   any `.ipynb` file.
3. Select **Select Kernel** in the top-right corner of the notebook, then
   **Python Environments**, then the `.venv` in the repository root.
4. Type `print("hello")` in the first cell and press `Shift+Enter` to run it.
   The output appears under the cell.

## Checks if something doesn't work

- **No "Jupyter Notebook" in File > New File:** the Jupyter extension isn't
  installed or is disabled in the current profile. Check the Extensions view.
- **`.venv` isn't in the kernel list:** the Python extension isn't installed,
  or VS Code was opened on a subfolder instead of the repository root.
- **"Running cells requires the ipykernel package":** install `ipykernel` into
  the selected environment, as above. VS Code also offers to install it.
- **Extensions download slowly or hang:** see
  [`../fix-vscode-profile/fixPythonProfiles.sh`](../fix-vscode-profile/fixPythonProfiles.sh), which makes the system try
  IPv4 before IPv6. [`fixPythonProfiles.sh`](../README.md#fixpythonprofilessh) in the scratch folder's
  README explains it.
