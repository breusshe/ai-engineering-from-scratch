# Exercise 3: a pyproject.toml for PyTorch and the Anthropic SDK

The third exercise at the end of lesson 00-06 (Python environments),
[`../../../docs/en.md`](../../../docs/en.md):

> Write a `pyproject.toml` for a project that needs both PyTorch and the
> Anthropic SDK

The lesson's hint: start from the example in pyproject.toml Basics and list
`torch` and `anthropic` under `dependencies`. Run `uv pip install -e .` or
`uv sync` in a new environment; the file is correct when both packages
import without an error.

## The files

| File | What it is |
|---|---|
| [`pyproject.toml`](pyproject.toml) | The project file I wrote |
| [`uv.lock`](uv.lock) | The lock file `uv sync` wrote: the exact version of all 47 packages |
| [`03-create-pyproject.toml-and-load-torch-and-anthropic.out`](03-create-pyproject.toml-and-load-torch-and-anthropic.out) | A copy of the terminal session |
| `.venv/` | The environment `uv sync` created. About 5.3 GB, and not tracked by git |

Before saving the log, I removed my login name and machine name from it.
Every prompt shows `user@machine`, the `ll` listings show `user` as the
file owner and group, and paths start at `~` instead of my home folder.

## The pyproject.toml

```toml
[project]
name = "exercise-03"
version = "0.1.0"
requires-python = ">=3.12"
dependencies = [
    "anthropic>=0.39",
    "numpy>=2.0.0",
    "torch>=2.3",
]

[project.optional-dependencies]
```

`numpy` wasn't in the file for the first install. I added it after the
first import check, for the reason under
[torch warns when numpy is missing](#torch-warns-when-numpy-is-missing).

After the log was made, I removed torch and anthropic and then added them
back, so the list is now in alphabetical order. The order doesn't change
what gets installed.

The empty `[project.optional-dependencies]` table is valid TOML and does
nothing.

### Getting the file to parse

The file took several tries. Each mistake stopped Python's TOML parser
(`tomllib`) at a different place:

| Mistake | Parser error | Fix |
|---|---|---|
| Named groups inside the array: `dependencies = [ torch = [...], llm = [] ]` | `Invalid value (at line 6, column 5)` | `dependencies` is a flat list of quoted requirement strings. `name = [...]` pairs belong in a table such as `[project.optional-dependencies]` |
| No comma between two items: `"torchvision>=0.18"` then `"anthropic>=0.39"` | `Unclosed array (at line 8, column 5)` | Every item except the last needs a comma. The parser reports the line after the missing comma |
| A bare string in a table: `"torchvision>=0.18"` under `[project.optional-dependencies]` | `Expected '=' after a key in a key/value pair (at line 11, column 20)` | A table only holds `key = value` lines, for example `vision = ["torchvision>=0.18"]` |
| An extra named `torch` that held only torchvision | No error | Valid, but confusing: `--extra torch` wouldn't install torch. I removed the extra |

Two checks were useful before installing anything:

```bash
python3 -c "import tomllib; tomllib.load(open('pyproject.toml','rb')); print('valid TOML')"
uv pip compile pyproject.toml     # resolves the dependencies; installs nothing
```

The first one only checks TOML syntax. The second one also checks the
`[project]` fields and that every requirement can be met on PyPI.

## What was done

| Log lines | Command | Result |
|---|---|---|
| 1-5 | `ll` | Only `pyproject.toml` in the folder; no `.venv` |
| 6-55 | `uv sync` | Creates `.venv` and installs 44 packages |
| 56-59 | `python -c "..."` | `Command 'python' not found`: no environment was active |
| 60-66 | `ll` | `uv sync` added `.venv/` and `uv.lock` |
| 67 | `source .venv/bin/activate` | The prompt changes to `(exercise-03)` |
| 68-73 | `python -c "...print(anthropic.__version__torch.__version__)"` | Both imports succeed; `print` fails with `AttributeError` |
| 74-77 | `python -c "...print(anthropic.__version__, torch.__version__)"` | `2.19.0 2.15.0+cu132`, with a NumPy warning |
| 78-81 | The same command again | The same result |
| (not logged) | Added `"numpy>=2.0.0"` to `pyproject.toml` | |
| 82-85 | `uv sync` | Installs `numpy==2.5.5`; nothing else changes |
| 86-87 | The same `python -c` | `2.19.0 2.15.0+cu132` with no warning |
| 88 | `deactivate` | The `(exercise-03)` prefix disappears from the prompt |

## What I learned

### uv sync creates the environment

`uv sync` did everything in one command. It:

1. Read `pyproject.toml`.
2. Created `.venv` with uv's CPython 3.12.16 (lines 7-8). I didn't run
   `uv venv` first.
3. Resolved the dependencies and wrote `uv.lock`.
4. Installed the packages (lines 9-55).

`Prepared 6 packages` on line 10 means only 6 had to be downloaded and
unpacked. uv took the other 38 from its cache, so 44 packages took about two
seconds to install.

uv named the environment's prompt after the project, `(exercise-03)`, not
the folder. A venv made with `uv venv`, as in exercise 2, is named after the
folder.

### The project itself isn't installed

`uv sync` reported `Resolved 46 packages` and `Installed 44 packages`. Two
entries in `uv.lock` weren't installed:

- **`exercise-03`, the project itself.** `pyproject.toml` has no
  `[build-system]` table, so uv treats the project as virtual
  (`source = { virtual = "." }` in `uv.lock`). It installs the
  dependencies but doesn't build or install the project. That's all this
  exercise needs, because there's no code to import. This is also why I
  used `uv sync` rather than `uv pip install -e .`, which has to build the
  project.
- **`httpx2-jsfetch`**, which `httpx2` (anthropic's HTTP library) only uses
  when `sys_platform == 'emscripten'`, meaning Python running in a web
  browser. `uv.lock` records the dependencies for every platform, and
  `uv sync` installs only what this machine needs.

The second `uv sync` resolved 47 packages because numpy had been added.

### torch brings the CUDA libraries

Only 3 of the 44 packages are what I listed: `torch`, `anthropic` and,
later, `numpy`. The rest are their dependencies. Most of the size comes from
torch: `triton`, 3 `cuda-*` packages and 15 `nvidia-*` packages. The
torch version is `2.15.0+cu132`, the build for CUDA 13.2. Those libraries
are installed even on a machine without an NVIDIA GPU, which is why `.venv`
is about 5.3 GB. On this machine `torch.cuda.is_available()` returns
`False`, and torch runs on the CPU.

anthropic's dependencies are much smaller: `httpx2`, `httpcore2`,
`pydantic`, `anyio`, `jiter` and a few others.

### `python` only exists inside an environment

Line 56 ran `python` before activating `.venv`. Ubuntu has no `python`
command, only `python3`, so bash reported `Command 'python' not found`.
Activating `.venv` (line 67) puts `.venv/bin` first on `PATH`, and that
folder has a `python`.

`uv run` needs no activation. It finds the project's `.venv` and runs the
command in it:

```bash
uv run python -c "import torch, anthropic; print(torch.__version__, anthropic.__version__)"
```

### A missing comma changes what Python reads

Line 68 printed `anthropic.__version__torch.__version__`, with no comma
between the two. Python read that as one attribute, `__version__torch`, on
the `anthropic` module:

```text
AttributeError: module 'anthropic' has no attribute '__version__torch'. Did you mean: '__version__'?
```

The imports had already worked by then. The NumPy warning on line 69 comes
from torch, so torch was imported. The error came from the `print`, not from
either import. With the comma back (line 74), the command printed
`2.19.0 2.15.0+cu132`.

### torch warns when numpy is missing

Each import of torch before line 82 printed:

```text
UserWarning: Failed to initialize NumPy: No module named 'numpy'
```

torch doesn't require numpy, so `uv sync` didn't install it. torch still
imports, but anything that converts between tensors and NumPy arrays, such
as `tensor.numpy()`, won't work. The warning isn't an error, so the
exercise had already passed. I added `"numpy>=2.0.0"` to `dependencies` to
remove it.

The second `uv sync` (lines 82-85) compared `pyproject.toml` with
`uv.lock`, saw the new requirement, and installed only `numpy==2.5.5`.
Everything else was already up to date. This time `.venv` was active, and it
is the project's own environment, so uv gave no `VIRTUAL_ENV` warning.
Option 1 got that warning because a different environment was active.

## Does the log meet the exercise?

| Requirement | Met? | Evidence |
|---|---|---|
| `torch` and `anthropic` under `dependencies` | Yes | `pyproject.toml` lines 6 and 8 |
| `uv sync` or `uv pip install -e .` in a new environment | Yes | Lines 1-8: the folder had no `.venv`, then `uv sync` created one |
| Both packages import without an error | Yes | Lines 74-77 print `2.19.0 2.15.0+cu132`, and lines 86-87 do the same without the NumPy warning |

## Differences from the lesson

- The lesson's example puts torch and anthropic in optional groups
  (`torch` and `llm`). The exercise and this file put them in
  `dependencies`, so a plain `uv sync` installs both.
- `requires-python` is `>=3.12`, not the example's `>=3.11`.
- I added `numpy`. The exercise doesn't ask for it, but without it every
  import of torch prints a warning.
- The project is installed with `uv sync`, and `uv.lock` is kept next to
  `pyproject.toml`, as in option 1.
