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

The script uses only NumPy, pandas and matplotlib, which run on the CPU, so
on its own it gives the GPU nothing to do. I added a PyTorch version of each
function that runs on the GPU when there is one.

## My notebook: 00-05-Exercises-03.ipynb

`00-05-Exercises-03.ipynb`, in this folder, has a markdown title and eight
code cells. Its metadata records `"accelerator": "GPU"` and
`"gpuType": "T4"`, the Colab runtime type it was run with.

| Cell | Title | Contents |
|---|---|---|
| 1 | | Markdown: `# Exercise 03: Run code/notebook_tips.py in Google Collab` |
| 2 | `import block` | The script's imports, plus `import torch` |
| 3 | `Test for CUDA` | `test_cuda()`, which returns `True` when `torch.cuda.is_available()` does |
| 4 | `def timing_comparison()` | The function, with a GPU branch |
| 5 | `def inline_plotting()` | The function, with a GPU branch |
| 6 | `def dataframe_display()` | The function, with a GPU branch |
| 7 | `def memory_check()` | The function, with a GPU branch |
| 8 | `def magic_command_equivalents()` | The function, with a GPU branch |
| 9 | `main block` | The `if __name__ == "__main__":` block |

Each code cell starts with `# @title`. That's a Colab form: Colab shows the
title as the cell's heading, and the code can be hidden under it. Other
Jupyter interfaces treat the line as an ordinary comment.

Only cell 9 prints anything. Its `if __name__ == "__main__":` block runs
because a notebook's code runs with `__name__` set to `"__main__"`, the same
as a script started from the terminal. It calls `test_cuda()` once and
passes the result to each function as `cuda_exists`. Each function then
takes one of two branches:

- **`cuda_exists` is `True`:** it prints `Cuda is available with name: ...`
  with the GPU's name, then runs its PyTorch code on the GPU.
- **`cuda_exists` is `False`:** it prints `Cuda is not available`, then runs
  the script's NumPy code.

## The GPU branches

Every PyTorch tensor in the GPU branches is made with `device="cuda"`, so it
is created and worked on in the GPU's memory. matplotlib and pandas can only
read data in the computer's main memory, so `.cpu()` copies a result back
before they use it.

### Cell 4: timing_comparison()

```python
t = torch.arange(size, device="cuda")
t ** 2 # preload the torch environment so it is not part of the timer.
torch.cuda.synchronize()
start = time.perf_counter()
squares = t ** 2
torch.cuda.synchronize()
```

- `t ** 2` squares all 1,000,000 numbers in one operation on the GPU.
- The first `t ** 2` is a warm-up. The first time PyTorch runs an operation
  on the GPU, it does one-off setup, such as loading the GPU code for `**`.
  The warm-up keeps that setup out of the timed run.
- GPU work runs in the background, and Python carries on without waiting.
  `torch.cuda.synchronize()` waits until the GPU has finished. The first
  call makes sure the warm-up is done before the timer starts. The second
  makes the timer include all of the timed squaring.

The labels depend on the branch. On the GPU, the first line is
`PyTorch on GPU` and the last is `GPU vs NumPy:`, which divides the NumPy
time by the GPU time, so a number above 1 means the GPU was faster. Without
a GPU, they're the script's `List comprehension:` and `Speedup:`.

`{first_label:<20}` in the `print()` line pads the label with spaces to 20
characters, so the times line up whichever label is printed.

### Cell 5: inline_plotting()

`torch.linspace()` and `torch.normal()` make the x values and the noise on
the GPU, and `torch.sin()` and the addition run there too. One line then
copies all three results back for matplotlib:

```python
x, y_sin, y_noisy = x.cpu(), y_sin.cpu(), y_noisy.cpu()
```

`torch.manual_seed(42)` makes the noise the same on every run, as
`np.random.seed(42)` does for NumPy. The two generators produce different
numbers from the same seed, so the GPU plot's noise is different from the
NumPy plot's.

### Cell 6: dataframe_display()

A tensor holds only numbers, so the model names can't go in it. The tensor
has one row per model, with the accuracy, training time and parameter count
in that order:

```python
t = torch.tensor([[0.72, 0.1, 102], ...], dtype=torch.float64, device="cuda").cpu()
df = pd.DataFrame(t.numpy(), columns=["accuracy", "train_time_sec", "parameters"])
df.insert(0, "model", ["Linear Regression", "Random Forest", "Neural Network", "XGBoost"])
```

`df.insert(0, "model", ...)` adds the names as the first column.
`dtype=torch.float64` stores 64-bit floats. PyTorch's default is 32-bit,
which can't hold 0.72 exactly and would print it as `0.7200000286102295`.

### Cell 7: memory_check()

The arrays are made on the GPU with `dtype=torch.float64`, 8 bytes per
number, the same as NumPy's default, so the table gives the same sizes as
the NumPy branch. For the large array alone, the cell reads the GPU memory
in use before and after making it:

```python
before = torch.cuda.memory_allocated()
large = torch.randn(10_000_000, device="cuda", dtype=torch.float64)
process_memory = (torch.cuda.memory_allocated() - before) / 1e6
```

`torch.cuda.memory_allocated()` reports the memory held by all of PyTorch's
tensors on the GPU, so one reading on its own would include `small` and
`medium`. The difference leaves only `large`. The NumPy branch uses
`sys.getsizeof(large)`, which for a NumPy array is its data plus a header of
about 100 bytes.

### Cell 8: magic_command_equivalents()

The GPU branch times `torch.randn(range_value, device="cuda")`, with one
warm-up call and `torch.cuda.synchronize()` before and after the loop, for
the same reasons as cell 4. The label is set in each branch, so the output
names the call that was timed.

Two variables set the work:

| Variable | Value | What it sets |
|---|---|---|
| `iterations` | 10,000 | How many times the call is repeated |
| `range_value` | 10,000 | How many random numbers each call makes |

Keeping them separate means changing the number of repeats changes only how
long the measurement takes, not what's measured.

## The two runs

I exported the output of cell 9 from each run to a file in this folder:

| File | Where it ran | GPU |
|---|---|---|
| `00-05-Exercises-03-gpu-output.out` | Google Colab, T4 GPU runtime | `Tesla T4` |
| `00-05-Exercises-03-no-gpu-output.out` | My machine, the repository's `.venv` (Python 3.12.16) | None |

Both runs printed all five sections with no errors. The GPU run printed
`Cuda is available with name: Tesla T4` in every section, and the local run
printed `Cuda is not available`, so each run took the branch it should.

### Comparison

| Section | Local, no GPU | Colab, Tesla T4 |
|---|---|---|
| Timing | List comprehension 0.1156 s, NumPy 0.0064 s: `Speedup: 18.0x` | PyTorch on GPU 0.0002 s, NumPy 0.0127 s: `GPU vs NumPy: 62.5x faster on the GPU` |
| Inline Plotting | Plot saved | Plot saved |
| DataFrame Display | Same four models; best Neural Network, fastest Linear Regression | The same, with `parameters` shown as `102.0`, `50000.0` and so on |
| Memory Usage | 0.01, 0.80 and 80.00 MB; `~80.0 MB for the large array` | The same figures |
| Magic Command Equivalents | `np.random.randn(10000)`: 221.3 us per call | `torch.randn(10000, device="cuda")`: 26.2 us per call |

### What the comparison shows

- **The GPU squared 1,000,000 numbers 62.5 times faster than NumPy.** The
  GPU time prints as `0.0002s` because `.4f` keeps four decimal places, so
  that figure has only one significant digit. The 62.5 is worked out from
  the unrounded times.
- **The list comprehension is the slowest of the three.** Locally, NumPy was
  18 times faster than the list. On Colab, the GPU was another 62.5 times
  faster than NumPy.
- **Making 10,000 random numbers took 26.2 µs per call on the GPU and
  221.3 µs with NumPy,** about 8.4 times faster.
- **The two runs are on different machines.** NumPy took 0.0064 s locally
  and 0.0127 s on Colab for the same squaring, so Colab's CPU was about half
  as fast as mine. The GPU-against-NumPy figures compare the T4 with Colab's
  CPU, not with my machine.
- **The tables and memory figures match.** Both branches compute the same
  table and the same array sizes. The `parameters` column prints with `.0`
  on the GPU because the whole tensor, including the parameter counts, is
  64-bit floats. In the NumPy branch, pandas keeps that column as integers.
- **The plots differ.** Both runs save `notebook_plot.png` in the kernel's
  working folder. PyTorch's random numbers differ from NumPy's, so the GPU
  run's noise is different. That file was on Colab's disk, which isn't kept
  after the session (step 6).

`notebook_plot.png`, in this folder, is from the local run: two panels,
1200 by 400 pixels, "Signal vs Noise" and "Noise Distribution".
`np.random.seed(42)` makes the NumPy branch draw the same plot on every run.

The times change from run to run. The order of the results stays the same:
the list comprehension is slowest and the GPU is fastest.

## No plot appears under the cell

The import cell calls `matplotlib.use("Agg")` before it imports
`matplotlib.pyplot`, as the script does. Agg is a matplotlib backend that
draws plots to image files only, so the plot is saved but not shown. The
`plt.show()` at the end of `inline_plotting()` is commented out, because
with Agg it would show nothing. Removing the `matplotlib.use("Agg")` line
and calling `plt.show()` would show the plot under the cell.

The `df` line in `dataframe_display()` is also commented out. A notebook
shows the value of the last line of a cell (step 3), not of a line inside a
function, so on its own it showed nothing. The table comes from
`print(df.to_string(index=False))`.

## Differences from the lesson

- The lesson pastes the script into one cell. I split it into nine cells,
  one per function, with Colab `# @title` headings.
- I added `import torch`, `test_cuda()` and a PyTorch branch to each
  function. The lesson's script has no GPU code.
- The hint checks `torch.cuda.is_available()` in a cell of its own. Here
  `test_cuda()` checks it, and each section prints the result.
- The timing section is titled `Timing: PyTorch/List vs NumPy`, and its
  labels change with the branch.
- `magic_command_equivalents()` repeats each call 10,000 times; the script
  does 1,000. The label names the call that was timed.
- I also ran the notebook on my own machine, without a GPU, to compare the
  two branches.

## Colab saves Google account details in the notebook

Colab adds an `executionInfo` block to each code cell's metadata. As well as
the cell's run time and status, it holds the Google display name, Google
user ID (`user`) and time zone (`user_tz`) of whoever ran it. That's
personal information, and git would publish it with the file.

I removed the `user` and `user_tz` keys from all eight code cells before
committing. The rest of `executionInfo` and the cells are unchanged.
