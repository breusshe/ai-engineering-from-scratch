# Exercise 3: notebook_tips.py on Google Colab

The third exercise at the end of lesson 00-05 (Jupyter notebooks),
[`../../docs/en.md`](../../docs/en.md):

> Take the code from `code/notebook_tips.py`, paste it into a Colab notebook,
> and run it with a free GPU

The lesson's hint: in Colab, select **Runtime > Change runtime type > GPU**
before pasting the code. The run is correct when each function in
`code/notebook_tips.py` prints its section, and `torch.cuda.is_available()`
returns `True` in a cell.

## What notebook_tips.py does

[`../../code/notebook_tips.py`](../../code/notebook_tips.py) is the lesson's
script. It defines five functions, and its `if __name__ == "__main__":`
block calls them in order. Each one prints a section:

| Function | Section | What it does |
|---|---|---|
| `timing_comparison()` | Timing: List vs NumPy | Squares 1,000,000 numbers with a list comprehension and with NumPy, timing each with `time.perf_counter()` |
| `inline_plotting()` | Inline Plotting | Draws a sine wave with random noise and a histogram of the noise, and saves them as `notebook_plot.png` |
| `dataframe_display()` | DataFrame Display | Prints a table of four models, then the most accurate and the fastest |
| `memory_check()` | Memory Usage | Shows how much memory NumPy arrays of 1K, 100K and 10M numbers use |
| `magic_command_equivalents()` | Magic Command Equivalents | Lists the step 4 magic commands, then times `np.random.randn(10000)` by hand, the way `%timeit` would |

## My notebook: 00-05-Exercises-03.ipynb

`00-05-Exercises-03.ipynb`, in this folder, ran on Google Colab with a T4
GPU runtime. Its metadata records `"accelerator": "GPU"` and
`"gpuType": "T4"`. It has two cells:

| Cell | Contents | Result |
|---|---|---|
| 1 | Markdown: `# Exercise 03: Run code/notebook_tips.py in Google Collab` | Markdown has no output |
| 2 | The whole of `notebook_tips.py` | All five sections printed, with no errors (below) |

Cell 2 is the script's code with its imports in a different order and one
more blank line; from the first function on, it's the same line for line.
The cell's execution count is 2, so it was run twice, or after another cell
that's no longer in the notebook. Its output is from the last run.

The script's `if __name__ == "__main__":` block runs in a notebook, because
a notebook's code runs with `__name__` set to `"__main__"`, the same as a
script started from the terminal.

### The output

| Section | Result on Colab |
|---|---|
| Timing: List vs NumPy | List comprehension 0.0911 s, NumPy 0.0076 s: NumPy 11.9 times faster |
| Inline Plotting | `Saved plot to notebook_plot.png` and `In a notebook, plt.show() displays this inline.` |
| DataFrame Display | The four models as a text table. Best model: Neural Network (accuracy 0.94). Fastest model: Linear Regression (0.1 s). |
| Memory Usage | 0.01 MB, 0.80 MB and 80.00 MB for 1K, 100K and 10M numbers, then `~80.0 MB for the large array` |
| Magic Command Equivalents | The list of magic commands, then `224.5 us per call (1000 iterations)` for `np.random.randn(10000)` |

The memory figures are exact, not measured: each number is a 64-bit float,
8 bytes, so 10,000,000 numbers take 80,000,000 bytes, which is 80 MB.

## What I found

### The plot doesn't appear in the notebook

The script calls `matplotlib.use("Agg")` before it imports
`matplotlib.pyplot`. Agg is a matplotlib backend that draws plots to image
files only, so nothing shows under the cell. The script saves the plot with
`plt.savefig("notebook_plot.png")` instead, and its message says
`plt.show()` would display it inline in a notebook.

The file was saved on Colab's own disk, in the session's working folder.
Colab doesn't keep files between sessions (step 6), so that copy was lost
when the session ended.

`notebook_plot.png`, in this folder, is that plot: two panels, 1200 by 400
pixels, "Signal vs Noise" and "Noise Distribution". The script seeds NumPy's
random numbers with `np.random.seed(42)`, so every run draws the same noise
and the same plot.

### The GPU wasn't used or checked

The hint's second check, `torch.cuda.is_available()` returning `True`, isn't
in the notebook, so the notebook doesn't show that the GPU was available.
Adding a cell with this code would check it:

```python
import torch
torch.cuda.is_available()
```

Nothing in `notebook_tips.py` uses the GPU. NumPy, pandas and matplotlib
run on the CPU, so the T4 runtime made no difference to these results.

## Differences from the lesson

- The notebook doesn't include the `torch.cuda.is_available()` cell from
  the hint.
- Cell 2's imports are in a different order from the script's. That doesn't
  change what the code does.

## Colab saves Google account details in the notebook

Colab adds an `executionInfo` block to each code cell's metadata. As well as
the cell's run time and status, it holds the Google display name, Google
user ID (`user`) and time zone (`user_tz`) of whoever ran it. That's
personal information, and git would publish it with the file.

I removed the `user` and `user_tz` keys before committing, the same way as
for `../manual/06-google-collab.ipynb`. The rest of `executionInfo`, the
cells and their output are unchanged.
