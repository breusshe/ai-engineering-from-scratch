# Step 5: Display rich output inline

Like steps 2 to 4, this step has no script. It's done in a notebook, opened
with one of the step 1 options. A notebook shows more than text under a cell:
tables, plots and images appear inline, next to the code that made them.

## What step 5 covers

A notebook shows the value of a cell's last expression on its own (from
step 3). Rich output goes further: some objects tell Jupyter how to draw
themselves, such as an HTML table or a PNG image, and the notebook shows that
form instead of plain text.

| Output | How it's made | What appears under the cell |
|---|---|---|
| Table | A pandas `DataFrame` as the last line of the cell | A formatted HTML table, not a text dump |
| Plot | `matplotlib.pyplot` calls, then `plt.show()` | The chart as an image |
| Image | `display(Image(filename=...))` from `IPython.display` | The image file |

`display()` shows an object's rich form from anywhere in a cell, not only the
last line, and can be called more than once.

The lesson's point: you see the data, the plot and the code together, which
is why notebooks are used so much in AI work.

### The lesson's examples

A table of three models:

```python
import pandas as pd

df = pd.DataFrame({
    "model": ["Linear", "Random Forest", "Neural Net"],
    "accuracy": [0.72, 0.89, 0.94],
    "training_time": [0.1, 2.3, 45.6]
})
df
```

A line plot:

```python
import matplotlib.pyplot as plt

plt.figure(figsize=(8, 4))
plt.plot([1, 2, 3, 4], [1, 4, 2, 3])
plt.title("Inline Plot")
plt.show()
```

An image:

```python
from IPython.display import Image, display
display(Image(filename="architecture.png"))
```

## What I found when trying them

### The lesson doesn't include architecture.png

The image example needs a file named `architecture.png`, and the lesson
doesn't supply one. Without it, the cell stops with a `FileNotFoundError`.
Any PNG works. I used the plot from the second example: I saved it from the
notebook as `architecture.png`, in this folder, next to the notebook.

The file name is relative to the kernel's working folder, which is the folder
that holds the notebook, not the folder Jupyter was started from:

- JupyterLab and Jupyter Notebook start each kernel in the notebook's folder.
  In Jupyter Server 2.21.1, `get_kernel_path()` returns the notebook's parent
  folder, and the kernel manager uses it as the kernel's `cwd`.
- VS Code does the same, because the Jupyter extension's
  `jupyter.notebookFileRoot` setting defaults to `${fileDirname}`, the
  notebook's own folder.

So the image loads even when Jupyter is started from `scratch/`: the kernel
still runs in `manual/`. The folder Jupyter is started from only sets the
root of its file browser.

The notebook and `architecture.png` must stay in the same folder, though.
Cell 3 fails with `FileNotFoundError` when:

- The notebook is moved or copied without the image, or the image is moved
  or renamed.
- The code runs outside a notebook, such as pasted into `python` or
  `ipython` in a terminal. Then the working folder is the shell's folder.
- `jupyter.notebookFileRoot` is changed in VS Code, for example to
  `${workspaceFolder}`, or a cell runs `%cd` before cell 3.

### The packages are already installed

pandas (3.1.2), matplotlib (3.11.2) and IPython (9.19.1) are in `.venv`, from
the `requirements.txt` at the repository root. Nothing needed installing.

## My notebook: 05-display-rich-output-inline.ipynb

`05-display-rich-output-inline.ipynb`, in this folder, runs on the
repository's `.venv` (Python 3.12.16). It has three code cells, one for each
example, each starting with a comment saying what it shows:

| Cell | Contents | Result |
|---|---|---|
| 1 | The lesson's DataFrame, with `df` as the last line | An HTML table of the three models: accuracy 0.72, 0.89 and 0.94, and training time 0.1, 2.3 and 45.6 |
| 2 | The lesson's line plot | A PNG of the plot titled "Inline Plot", and the text `<Figure size 800x400 with 1 Axes>` |
| 3 | `display(Image(filename="architecture.png"))`, as in the lesson | `architecture.png`, shown inline |

- The notebook saves both the HTML table and a plain text version of it. The
  text version is what a viewer shows when it can't draw HTML.
- `figsize=(8, 4)` asks for 8 by 4 inches, which is 800 by 400 pixels at the
  default 100 dots per inch. The PNG is 671 by 372, because the inline
  display trims the empty margin around the plot.
- The cells were run once each, in order, with execution counts 13, 14 and
  15.

The notebook is about 64 KB because it holds the same image twice: once as
the output of cell 2 and once as the output of cell 3. `architecture.png` is
an exact copy of that image (all three have the same MD5 hash).
