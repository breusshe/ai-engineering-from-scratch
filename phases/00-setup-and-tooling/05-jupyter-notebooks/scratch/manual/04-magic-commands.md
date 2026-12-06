# Step 4: Magic commands

Like steps 2 and 3, this step has no script. It's done in a notebook, opened
with one of the step 1 options. Magic commands aren't Python: they're
commands that Jupyter (through IPython, the engine behind the Python kernel)
handles itself.

## What step 4 covers

| Kind | Starts with | Applies to |
|---|---|---|
| Line magic | `%` | The rest of that line |
| Cell magic | `%%` | The whole cell. It must be alone on the cell's first line. |
| Shell command | `!` | Runs the rest of the line in the shell, like a terminal |

| Command | What it does |
|---|---|
| `%timeit np.random.randn(10000)` | Runs the code many times and reports the average time per run |
| `%%time` | Runs the cell once and reports how long it took |
| `%matplotlib inline` | Shows `plt.plot()` and `plt.show()` charts inside the notebook |
| `!pip install scikit-learn` | Installs a package without leaving the notebook |
| `%env CUDA_VISIBLE_DEVICES` | Shows an environment variable |

The lesson's rule: use `%timeit` for small benchmarks, and `%%time` for
training runs, which are too slow to repeat many times.

## What I found when trying them

### %timeit doesn't keep results

`%timeit` throws away what the code returns, and runs it in a temporary
namespace, so even `%timeit data = np.random.randn(10000)` doesn't create
`data`. To keep a result, make it on a separate line, or use `%time` (one
`%`), which runs the line once in the notebook's own namespace:

```python
%time data = np.random.randn(10000)
```

### %%time must be on its own line

`%%time model.fit(X_train, y_train, epochs=10)` on one line fails with:

```text
UsageError: %%time is a cell magic, but the cell body is empty. Did you mean the line magic %time (single %)?
```

The lesson puts `%%time` on its own line with the code below it. For a single
line, `%time` (one `%`) works too.

### The lesson's model.fit is only an example

The lesson never creates `model`, `X_train` or `y_train`, so the cell fails
with `NameError: name 'model' is not defined`. `.fit(..., epochs=10)` is the
Keras style, and Keras isn't installed in `.venv`. I used scikit-learn, which
is installed, as a stand-in, making the data and model in one cell and timing
only the training in the next:

```python
from sklearn.datasets import make_classification
from sklearn.neural_network import MLPClassifier

X_train, y_train = make_classification(n_samples=5000, n_features=20, random_state=0)
model = MLPClassifier(max_iter=10, random_state=0)
```

```python
%%time
model.fit(X_train, y_train)
```

`max_iter=10` plays the role of `epochs=10`: ten passes over the data.

### !pip install doesn't work in this .venv

The repository's `.venv` was made with uv, which doesn't include pip. Both
forms fail:

| Command | Result |
|---|---|
| `!pip install scikit-learn` | `pip: command not found` |
| `%pip install scikit-learn` | `No module named pip` |
| `!uv pip install scikit-learn` | Works: uv finds the repository's `.venv` |

This is the same fix as the step 1 scripts: use `uv pip install` instead of
`pip install`.

### %env shows an error for an unset variable

`%env CUDA_VISIBLE_DEVICES` shows which NVIDIA GPUs a program may use. This
machine has no GPU, so the variable isn't set, and the command stops with:

```text
UsageError: Environment does not have key: CUDA_VISIBLE_DEVICES
```

`%env` on its own lists every environment variable instead. Be careful
sharing that output, because it can include secrets such as API keys.

`%matplotlib inline` needs no changes: matplotlib 3.11.2 is in `.venv`, and
current Jupyter shows charts inline already, so the command just makes that
explicit.

## My notebook: 04-magic-commands.ipynb

`04-magic-commands.ipynb`, in this folder, runs on the repository's `.venv`
(Python 3.12.16). It has six cells, one for each command in the lesson's
table plus the cell that makes the model:

| Cell | Contents | Result |
|---|---|---|
| 1 | `import numpy as np` and `%timeit np.random.randn(1000)` | `23 μs ± 566 ns per loop (mean ± std. dev. of 7 runs, 10,000 loops each)` |
| 2 | Makes the scikit-learn data and model (above) | No output |
| 3 | `%%time` on its own line, then `model.fit(X_train, y_train)` | `CPU times: user 273 ms, sys: 3.78 ms, total: 277 ms` and `Wall time: 305 ms` |
| 4 | `!uv pip install scikit-learn` | `Using Python 3.12.16 environment at: .../.venv` and `Checked 1 package in 3ms` |
| 5 | `%matplotlib inline` | No output |
| 6 | `%env CUDA_VISIBLE_DEVICES` | `UsageError: Environment does not have key: CUDA_VISIBLE_DEVICES` |

- Cell 1 times `randn(1000)`, a tenth of the lesson's `randn(10000)`. The
  lesson shows `45.2 us` for the larger array.
- `%timeit` chose 10,000 runs per loop and 7 loops on its own, and the
  `± 566 ns` shows how much the runs varied.
- Cell 3 also printed a `ConvergenceWarning`: the model stopped after the 10
  iterations it was given, before it fully settled. That's expected for a
  short run like this one.
- Cell 4 uses `uv pip install` in place of the lesson's `!pip install`, as
  explained above. scikit-learn was already in `.venv`, so uv only checked it
  and changed nothing. The first line shows uv found the repository's `.venv`.
- Cell 5 prints nothing. It only changes a setting, which takes effect the
  next time a chart is drawn.
- Cell 6's error is expected on this machine, as explained above: there's no
  GPU, so the variable isn't set.
- All six cells were run once, in order from top to bottom (execution counts
  27 to 32). The counts start at 27 because the kernel wasn't restarted
  first, but every cell's output comes from this one pass.
