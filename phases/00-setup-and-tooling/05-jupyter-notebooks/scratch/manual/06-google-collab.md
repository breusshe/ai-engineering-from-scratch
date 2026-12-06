# Step 6: Google Colab

This step has no script either. It's done in a web browser, on Google Colab,
not on this machine. Colab is a free Jupyter notebook service in the cloud:
it runs the same `.ipynb` files, on Google's machines, with a GPU available.

## What step 6 covers

The lesson's three steps:

1. Go to [colab.research.google.com](https://colab.research.google.com).
2. Upload any `.ipynb` file from the course (**File > Upload notebook**).
3. Choose a GPU: **Runtime > Change runtime type > T4 GPU** (free).

How Colab differs from local Jupyter, from the lesson:

| Difference | What it means |
|---|---|
| Files don't persist between sessions | Anything the notebook writes is lost when the session ends. Save it to Google Drive or download it. |
| Libraries are already installed | numpy, pandas, matplotlib, torch, tensorflow and scikit-learn are ready to import |
| `from google.colab import files` | Uploads files from, or downloads them to, your computer |
| `from google.colab import drive; drive.mount('/content/drive')` | Connects Google Drive, for storage that lasts between sessions |
| Sessions time out | After 90 minutes without activity on the free tier |

## My notebook: 06-google-collab.ipynb

`06-google-collab.ipynb`, in this folder, holds the Colab results of the
step 4 notebook. I followed the lesson's steps with `04-magic-commands.ipynb`:

1. Uploaded it to Colab with **File > Upload notebook**.
2. Chose the T4 GPU runtime and ran all the cells.
3. Downloaded the notebook with its Colab results (**File > Download >
   Download .ipynb**), and saved it here as `06-google-collab.ipynb`.

Colab also offered to save the notebook to Google Drive. I downloaded it by
hand instead, because I didn't want to connect my Google Drive to Colab.

`04-magic-commands.ipynb` itself is unchanged; it still holds the results
from this machine. The downloaded file's metadata records the runtime choice:
`"accelerator": "GPU"` and `"gpuType": "T4"`. It has the same six cells as
step 4:

| Cell | Contents | Result on Colab |
|---|---|---|
| 1 | `import numpy as np` and `%timeit np.random.randn(1000)` | `44.4 µs ± 9.73 µs per loop (mean ± std. dev. of 7 runs, 10000 loops each)` |
| 2 | Makes the scikit-learn data and model | No output |
| 3 | `%%time` on its own line, then `model.fit(X_train, y_train)` | `CPU times: user 310 ms, sys: 1.98 ms, total: 312 ms` and `Wall time: 387 ms`, plus the same `ConvergenceWarning` as step 4 |
| 4 | `!uv pip install scikit-learn` | `Using Python 3.13.16 environment at: /usr` and `Checked 1 package in 288ms` |
| 5 | `%matplotlib inline` | No output |
| 6 | `%env CUDA_VISIBLE_DEVICES` | `UsageError: Environment does not have key: CUDA_VISIBLE_DEVICES` |

All six cells were run once, in order, with execution counts 1 to 6.

## What I found

### It ran without changes

Every cell gives the same kind of result as on this machine, with no edits.
scikit-learn and matplotlib were already installed, as the lesson says, and
`uv` is installed on Colab too, so cell 4's `!uv pip install` works there.
On Colab, uv uses the system Python in `/usr`, not a `.venv`.

### Colab ran a different Python

The outputs show Python 3.13.16, with packages in
`/usr/local/lib/python3.13/dist-packages`. This machine's `.venv` has Python
3.12.16. The notebook's `language_info` metadata still says `3.12.16`,
because Colab didn't rewrite that field when it saved the file; the outputs
show the Python that actually ran.

### Colab was slower here, and the GPU didn't help

| Measurement | This machine (step 4) | Colab |
|---|---|---|
| `%timeit np.random.randn(1000)` | 23 μs ± 566 ns | 44.4 µs ± 9.73 µs |
| `model.fit(...)` wall time | 305 ms | 387 ms |

Both measurements run only on the CPU. NumPy and scikit-learn don't use a
GPU, so the T4 does nothing for them, and Colab's shared CPU was slower and
varied more (± 9.73 µs against ± 566 ns). A GPU speeds up code that uses it,
such as PyTorch tensors moved to `cuda`.

### CUDA_VISIBLE_DEVICES isn't set on Colab either

Cell 6 gives the same `UsageError` as on this machine, even with a T4
runtime. Colab doesn't set `CUDA_VISIBLE_DEVICES`, so the error doesn't mean
the GPU is missing: the variable only limits which GPUs a program may use,
and when it's unset, programs can use all of them. The notebook doesn't
check the GPU itself. A cell with `!nvidia-smi`, or
`import torch; torch.cuda.is_available()`, would show it.

### Done, and not tried

The lesson's three steps are all done: I uploaded one of my notebooks from
steps 2 to 5 (`04-magic-commands.ipynb`), chose the T4 GPU, and ran it, then
downloaded the results.

Three items from the lesson's list of differences weren't tried, because the
notebook's cells don't use them:

- `from google.colab import files`, a Python module for uploading or
  downloading files from inside a cell. It's separate from **File > Upload
  notebook**, which moves the notebook itself.
- `drive.mount('/content/drive')`, which connects Google Drive. I chose not
  to connect Drive (see [My notebook](#my-notebook-06-google-collabipynb)), so
  the results only lasted beyond the session because I downloaded them.
- The session timeout: the session didn't sit idle for 90 minutes.

### Colab saves Google account details in the notebook

Colab adds an `executionInfo` block to each cell's metadata. As well as the
run time and status of each cell, it holds the Google display name, Google
user ID (`user`) and time zone (`user_tz`) of whoever ran it. That's personal
information, and git would publish it with the file.

I removed the `user` and `user_tz` keys from all six cells before committing.
The rest of `executionInfo`, the cells and their outputs are unchanged. A
notebook downloaded from Colab needs the same check every time.
