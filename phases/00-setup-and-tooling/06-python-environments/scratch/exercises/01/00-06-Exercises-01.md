# Exercise 1: run env_setup.sh

The first exercise at the end of lesson 00-06 (Python environments),
[`../../../docs/en.md`](../../../docs/en.md):

> Run `env_setup.sh` and verify all checks pass

The lesson's hint: run the script from the repository root, read each line
of output, and when a check fails, fix that one item and run the script
again until no check fails.

## What env_setup.sh does

[`../../../code/env_setup.sh`](../../../code/env_setup.sh) sets up and checks
the course's shared environment, `.venv` at the repository root. It prints
each check as `[PASS]`, `[WARN]` or `[FAIL]`:

| Section | What it checks or does |
|---|---|
| Start | Moves to the repository root, four folders above `code/` |
| uv and Python | Looks for `uv`, then for a `python3` or `python` of version 3.12 or later |
| Creating virtual environment | Makes `.venv` with `uv venv`, or reuses it if it exists. Then activates it and checks that `python` now comes from `.venv` |
| Installing core packages | `uv pip install numpy matplotlib jupyter scikit-learn pandas` |
| Verifying installation | Imports each package and prints its version, then multiplies two 3 by 3 NumPy matrices |
| PyTorch | Prints the PyTorch version and whether CUDA is available, or a warning if PyTorch isn't installed |
| Summary | Exits with an error if any package failed to import |

The minimum Python version was 3.11 in the lesson's script. I raised it to
3.12 in commit `f9d1bbd9`, because the lesson installs 3.12 with uv and the
course `.venv` runs 3.12.

## How I ran it

From the `scratch/` folder, saving the output in this folder:

```bash
bash ../code/env_setup.sh > exercises/01/env_setup-output.out 2>&1
```

The hint says to run it from the repository root, but any folder works: the
script moves to the root itself, using its own path. It exited with code 0.

[`env_setup-output.out`](env_setup-output.out), in this folder, holds the
whole output. It includes the colour codes around `[PASS]` and `[WARN]`, so
`less -R env_setup-output.out` shows it as the terminal did.

The output, with the colour codes removed:

```text
=== AI Engineering from Scratch: Python Environment Setup ===

Repo root: /home/brett/ai-engineering-from-scratch

  [PASS] uv found: uv 0.13.13 (x86_64-unknown-linux-gnu)
  [PASS] Python: Python 3.12.16

--- Creating virtual environment ---

  [WARN] Existing .venv found. Reusing it.
  [PASS] Activated virtual environment
  [PASS] Python path: /home/brett/ai-engineering-from-scratch/.venv/bin/python

--- Installing core packages ---

Checked 5 packages in 54ms
  [PASS] Installed: numpy matplotlib jupyter scikit-learn pandas

--- Verifying installation ---

  numpy: 2.5.5
  matplotlib: 3.11.2
  scikit-learn: 1.9.1
  pandas: 3.1.2
  jupyter: 5.9.1

  Matrix multiply check: ((3, 3)) @ ((3, 3)) = ((3, 3))
  [PASS] NumPy operations working

  [PASS] PyTorch 2.15.0+cu132 (CUDA: False)

=== Summary ===

  Repo root:    /home/brett/ai-engineering-from-scratch
  Venv:         /home/brett/ai-engineering-from-scratch/.venv
  Python:       Python 3.12.16
  Packages:     numpy matplotlib jupyter scikit-learn pandas

  [PASS] All checks passed

Activate this environment in future sessions:

  source /home/brett/ai-engineering-from-scratch/.venv/bin/activate
```

## The results

Every check passed on the first run, so there was nothing to fix:

| Check | Result |
|---|---|
| uv | `[PASS] uv found: uv 0.13.13` |
| Python | `[PASS] Python: Python 3.12.16` |
| `.venv` | `[WARN] Existing .venv found. Reusing it.` |
| Activation | `[PASS] Activated virtual environment`, and `python` is `.venv/bin/python` |
| Core packages | `Checked 5 packages in 54ms`: all five were already installed |
| Versions | numpy 2.5.5, matplotlib 3.11.2, scikit-learn 1.9.1, pandas 3.1.2, jupyter 5.9.1 |
| NumPy | The matrix multiply worked: `[PASS] NumPy operations working` |
| PyTorch | `[PASS] PyTorch 2.15.0+cu132 (CUDA: False)` |
| Summary | `[PASS] All checks passed` |

## What the output shows

### The warning isn't a problem

`[WARN] Existing .venv found. Reusing it.` means the script found the
repository's existing `.venv`, and used it rather than making a new one.
It doesn't delete or recreate an existing `.venv`, so it's safe to run
again.

### The packages were checked, not installed

uv printed `Checked 5 packages in 54ms` and installed nothing, because all
five were already in `.venv`. The script prints
`[PASS] Installed: numpy matplotlib jupyter scikit-learn pandas` either
way. It only means the install command succeeded.

### The Python check found .venv's Python

The script uses the first `python3` on the `PATH`. The terminal I ran it
from already had `.venv` activated, so that was `.venv/bin/python3`,
version 3.12.16, the uv-managed Python that `.venv` was made with.

In a terminal without `.venv` activated, the first `python3` is the
system's, `/usr/bin/python3`, version 3.12.3. That also passes the 3.12
minimum. Either way the rest of the script uses `.venv`, which it
activates itself.

### "jupyter: 5.9.1" is jupyter_core

`jupyter` is a package that only installs the Jupyter tools, so it has no
`__version__` of its own. The script imports `jupyter_core` instead and
prints its version, 5.9.1, under the name `jupyter`. The `jupyter` package
itself is version 1.1.1.

### PyTorch passes without a GPU

PyTorch 2.15.0+cu132 is in `.venv` from the root `requirements.txt`. `+cu132`
means it was built for CUDA 13.2. `CUDA: False` because this machine has no
NVIDIA GPU. The script only reports CUDA, and doesn't count `False` as a
failure, so the line is still `[PASS]`. CUDA would need a GPU, such as the
T4 on Google Colab used in lessons 00-03 and 00-05.

### The matrix line prints double brackets

`Matrix multiply check: ((3, 3)) @ ((3, 3)) = ((3, 3))` has two sets of
brackets because the script's f-string puts brackets around `a.shape`, and
a shape is already a tuple, which prints with its own brackets. The check
itself worked: two 3 by 3 matrices multiply to a 3 by 3 matrix.

## Differences from the lesson

- I ran the script from `scratch/`, not the repository root. The script
  moves to the root itself, so the result is the same.
- The script's minimum Python version is 3.12, not the lesson's 3.11.
