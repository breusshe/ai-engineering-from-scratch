# Step 2: Keyboard shortcuts that matter

This step has no script. Everything is done by hand in the Jupyter interface,
in a notebook opened with one of the step 1 options (JupyterLab, Jupyter
Notebook or VS Code). The goal is only to get familiar with how a notebook is
operated from the keyboard, so there is nothing to install, run or log.

## What step 2 covers

### The two modes

| Mode | How to enter it | What it's for |
|---|---|---|
| Command mode | Press `Escape` (blue bar on the left of the cell) | Working with whole cells: adding, deleting, converting, running |
| Edit mode | Press `Enter` (green bar) | Typing inside a cell |

### Command mode shortcuts

| Key | Action |
|---|---|
| `Shift+Enter` | Run cell, move to next |
| `A` | Insert cell above |
| `B` | Insert cell below |
| `DD` | Delete cell (press `D` twice) |
| `M` | Convert to markdown |
| `Y` | Convert to code |
| `Z` | Undo cell operation |
| `Ctrl+Shift+H` | Show all shortcuts |

### Edit mode shortcuts

| Key | Action |
|---|---|
| `Tab` | Autocomplete |
| `Shift+Tab` | Show function signature |
| `Ctrl+/` | Toggle comment |

The lesson singles out `Shift+Enter` as the one to learn first, since it's
used constantly.

## Trying them out

A quick way to go through every item above in a new notebook. I did this in
VS Code, in `02-keyboard-shortcuts-practice.ipynb` (see
[My practice notebook](#my-practice-notebook)):

1. Press `Escape` and `Enter` a few times and watch the bar on the left of the
   cell change colour.
2. In command mode, press `B` twice to add two cells, then `A` to add one
   above.
3. Type `print("hello")` in a cell (edit mode), then press `Shift+Enter` to run
   it and move to the next cell.
4. Select a cell, press `M`, type `# A heading`, and run it with `Shift+Enter`
   to see it rendered as markdown. Press `Y` on it to turn it back into code.
5. Press `DD` to delete a cell, then `Z` to bring it back.
6. In a code cell, type `pri` and press `Tab` to autocomplete `print`. With the
   cursor inside `print(`, press `Shift+Tab` to see its signature.
7. Press `Ctrl+/` on a line to comment it out, and again to undo that.
8. Press `Ctrl+Shift+H` to see the full list of shortcuts.

Some shortcuts differ between interfaces, especially in VS Code, which uses
its own key bindings in some places. The full list (`Ctrl+Shift+H` in
Jupyter, or the Command Palette in VS Code) shows what each one does in the
interface you're using.

## My practice notebook

`02-keyboard-shortcuts-practice.ipynb`, in this folder, is the notebook I used
for the steps above. It started with two cells: a markdown cell with the
reminder about the two modes, and a code cell with `print("hello")`. While
trying the shortcuts, I left it with four cells:

| Cell | Type | Contents | Run? |
|---|---|---|---|
| 1 | Markdown | The reminder about command mode, edit mode and `Shift+Enter` | Markdown has no output |
| 2 | Code | `print("hello")`, `print("world")` and the comment `# This is a comment.` | Yes: printed `hello` and `world` |
| 3 | Markdown | `Here is a markdown cell.` | Markdown has no output |
| 4 | Code | `print("hello world")` | No: it has no output saved |

The notebook runs on the repository's `.venv` (Python 3.12.16), which VS Code
uses because of the `python.defaultInterpreterPath` setting in
`.vscode/settings.json` at the repository root (a local file that git
ignores). Running cells needs the `ipykernel` package in that environment;
`requirements.txt` in this folder installs it. From the `scratch/` folder:

```bash
uv pip install -r manual/requirements.txt
```

A notebook saves the output of each cell inside the `.ipynb` file, so the
`hello` and `world` output above is part of the file. To save it without
output, use **Clear All Outputs** in the notebook toolbar before saving.
