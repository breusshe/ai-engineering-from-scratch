# Step 3: Cell types

Like step 2, this step has no script. It's done by hand in a notebook, opened
with one of the step 1 options. A notebook is a list of cells, and each cell
has a type that decides what happens when you run it.

## What step 3 covers

| Cell type | What it holds | What running it does |
|---|---|---|
| Code | Python | Runs the code and shows the output under the cell |
| Markdown | Formatted text | Renders the text, to document what you're doing and why |

To switch a selected cell between them in command mode, press `M` for markdown
or `Y` for code (from step 2).

### Code cells

The lesson's example:

```python
import numpy as np
data = np.random.randn(1000)
data.mean(), data.std()
```

- `np.random.randn(1000)` makes 1000 random numbers from a standard normal
  distribution, which has a mean of 0 and a standard deviation of 1.
- The last line has no `print()`. A notebook shows the value of a cell's last
  expression on its own, so the cell displays the pair of numbers.

The lesson shows the output as `(0.0032, 0.9987)`. The numbers are random, so
they change on every run, but they stay close to 0 and 1. With NumPy 2, which
`.venv` has (2.5.5), the output also names the number type:

```text
(np.float64(-0.033173964655957504), np.float64(1.0422374829082208))
```

That's the same pair of numbers. NumPy 2 changed how its numbers are shown;
`print(data.mean(), data.std())` shows them without the `np.float64(...)`
part.

### Markdown cells

Markdown cells render formatted text. The lesson lists what they support:

| Feature | Example to type in a markdown cell |
|---|---|
| Headers | `# Title`, `## Section` |
| Bold | `**bold**` |
| Italic | `*italic*` |
| LaTeX math | `$E = mc^2$` |
| Tables | `\| a \| b \|`, then `\|---\|---\|` and the rows |
| Images | `![description](picture.png)` |

## Trying them out

1. In a new notebook, put the lesson's example in a code cell and run it with
   `Shift+Enter`. Run it again and watch the numbers change.
2. Add a cell, press `M` to make it a markdown cell, and type:

   ```text
   # Cell types

   This cell is **markdown**, with *italic* text and math: $E = mc^2$
   ```

   Run it with `Shift+Enter` to see it rendered. Double-click it (or press
   `Enter`) to edit it again.
3. Add a small table and run the cell:

   ```text
   | Cell type | Runs |
   |---|---|
   | Code | Python |
   | Markdown | Formatting |
   ```

NumPy is already in `.venv`, from [`../fix-vscode-profile/requirements.txt`](../fix-vscode-profile/requirements.txt).

## My notebook: 03-cell-types.ipynb

`03-cell-types.ipynb`, in this folder, is where I tried the steps above in
VS Code. It runs on the repository's `.venv` (Python 3.12.16) and has four
cells:

| Cell | Type | Contents | Result |
|---|---|---|---|
| 1 | Code | The lesson's NumPy example | `(np.float64(0.00026816893206235194), np.float64(0.9932380920779357))` |
| 2 | Markdown | `# Cell types` and a line with **bold**, *italic* and `$E = mc^2$` | Markdown has no output |
| 3 | Markdown | The two-row table of cell types | Markdown has no output |
| 4 | Markdown | Empty | Markdown has no output |

The code cell's numbers came out close to 0 and 1, as expected for a standard
normal distribution: a mean of about 0.0003 and a standard deviation of about
0.993. They differ from the run earlier in this note, because the data is
random each time. Like any notebook, the file saves this output, so it shows
the result of the last time the cell was run.

Cell 4 is an empty markdown cell. It can be deleted with `DD` in command mode
without changing anything else in the notebook.
