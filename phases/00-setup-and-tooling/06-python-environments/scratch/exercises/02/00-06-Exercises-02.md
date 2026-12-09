# Exercise 2: install numpy in two environments

The second exercise at the end of lesson 00-06 (Python environments),
[`../../../docs/en.md`](../../../docs/en.md):

> Create a second virtual environment, install a different version of numpy
> in it, and confirm the two environments are isolated

The lesson's hint: make the second environment in a new folder with
`uv venv`, activate it, and install an older numpy with a version pin such as
`numpy==1.26.4`. Run `python -c "import numpy; print(numpy.__version__)"` in
each environment; the two versions must be different.

## The log

[`install-numpy-in-two-environments.out`](install-numpy-in-two-environments.out)
is a copy of the terminal session. I ran every command by hand; no script
was used.

Before saving the log, I removed my login name and machine name from it:

- Every prompt shows `login@machine` instead of my login and machine name.
- Paths start at `~` instead of my home folder, including the three
  `which python` results (lines 3, 176 and 200).
- The `ll` listing (lines 167-169) shows `user group` in place of the file
  owner and group, which were my login name.

## What was done

The session uses two environments:

| Environment | Folder | numpy |
|---|---|---|
| First | `exercises/01/.venv` (prompt `(01)`) | 2.5.5, the newest release |
| Second | `exercises/02/.venv` (prompt `(02)`) | 2.0.0, pinned |

### First environment (`exercises/01`)

| Log lines | Command | Result |
|---|---|---|
| 1 | `source .venv/bin/activate` | The prompt changes to `(01)` |
| 2-3 | `which python` | `.../exercises/01/.venv/bin/python` |
| 4-5 | `uv pip show numpy` | `Package(s) not found`: numpy isn't installed yet |
| 6-9 | `uv pip install numpy` | Installs `numpy==2.5.5` |
| 10-15 | `uv pip show numpy` | Version 2.5.5, location `exercises/01/.venv/...` |
| 16-158 | `python -v "import numpy; ..."` | The mistake described below; no version printed |
| 159-160 | `python -c "import numpy; print(numpy.__version__)"` | `2.5.5` |
| 161-162 | `uv pip list \| grep numpy` | `numpy   2.5.5` |
| 163 | `deactivate` | The `(01)` prefix disappears from the prompt |

### Second environment (`exercises/02`)

| Log lines | Command | Result |
|---|---|---|
| 164 | `cd ../02` | Moves to the new folder |
| 165-169 | `ll` | Only the log file is in the folder; no `.venv` yet |
| 170-173 | `uv venv` | Creates `.venv` with CPython 3.12.16 |
| 174 | `source .venv/bin/activate` | The prompt changes to `(02)` |
| 175-176 | `which python` | `.../exercises/02/.venv/bin/python` |
| 177-178 | `uv pip show numpy` | `Package(s) not found`: the new environment is empty |
| 179-181 | `uv pip install numpy 2.0.0` | Error: no package called `2-0-0` |
| 182-185 | `uv pip install "numpy==2.0.0"` | Installs `numpy==2.0.0` |
| 186-191 | `uv pip show numpy` | Version 2.0.0, location `exercises/02/.venv/...` |
| 192-193 | `python -c "import numpy; print(numpy.__version__)"` | `2.0.0` |
| 194-195 | `uv pip list \| grep numpy` | `numpy   2.0.0` |
| 196 | `deactivate` | The `(02)` prefix disappears from the prompt |

### Back to the first environment

| Log lines | Command | Result |
|---|---|---|
| 197 | `cd ../01` | Back to the first folder |
| 198 | `source .venv/bin/activate` | The prompt changes to `(01)` |
| 199-200 | `which python` | `.../exercises/01/.venv/bin/python` again |
| 201-202 | `python -c "import numpy; print(numpy.__version__)"` | Still `2.5.5` |
| 203 | `deactivate` | The `(01)` prefix disappears from the prompt |

`which python` after each activation shows that the shell's `python` is the
one inside the environment just activated. Each version was checked three
ways: `uv pip show` reads the installed package's metadata, `uv pip list`
lists every package in the environment, and `python -c` imports numpy and
prints the version it loaded.

## Mistakes in the log

### `python -v` instead of `python -c`

On line 16 I typed `-v` where I meant `-c`. The two options do completely
different things, so picking the right one matters:

| Option | Meaning | What happens to the quoted string |
|---|---|---|
| `-c <command>` | Run the string as Python code | numpy is imported and the version printed |
| `-v` | Verbose: print a line each time a module is loaded, and each time one is cleaned up at exit | `-v` takes no value, so Python reads the string as the path of a script to run |

With `-c`, the command prints one line on stdout and exits with status 0:

```text
2.5.5
```

With `-v`, the command printed 142 lines (log lines 17-158) and no version.
In order:

1. **Lines 17-57, startup trace.** Python lists each module it loads during
   startup (`_io`, `codecs`, `encodings`, `os`, `site`, ...) and where each
   one came from. numpy isn't among them.
2. **Lines 58-59, the interactive banner.** `Python 3.12.16 ... Type "help"
   ...` normally appears only when Python starts its interactive prompt. In
   verbose mode Python always prints it.
3. **Line 60, the real error.** Python treated
   `import numpy; print(numpy.__version__)` as a file name in the current
   folder and failed to open it:
   `can't open file '.../exercises/01/import numpy; print(numpy.__version__)': [Errno 2] No such file or directory`.
   The code never ran, so numpy was never imported.
4. **Lines 61-158, shutdown trace.** Python lists each module as it clears
   and destroys it.

I reran the same command against `exercises/02/.venv/bin/python` to confirm
the details. All 142 lines of output went to stderr, nothing went to stdout,
and the exit status was 2. That means `2>/dev/null` would hide every line,
and a script that runs the command would see a failure.

The verbose trace does show which environment Python used. Lines 53 and 56
add `exercises/01/.venv/lib/python3.12/site-packages`, and lines 30-39 show
the standard library loading from uv's CPython 3.12.16 in
`~/.local/share/uv/python/`. So the activated `(01)` Python was the one
that ran.

Combining the two options works: `python -v -c "import numpy; print(numpy.__version__)"`
prints the version along with the trace (154 `import` lines, numpy's
included). `-v` is useful for seeing where an import comes from. It doesn't
replace `-c`.

### A version without `==`

Line 179, `uv pip install numpy 2.0.0`, asks for two packages: `numpy` and
a package named `2.0.0`. uv normalises that name to `2-0-0`, finds no such
package on PyPI, and stops without installing either one. Line 182 adds the
pin correctly: `uv pip install "numpy==2.0.0"`. The quotes aren't required
for `==`, but they are for `<` and `>`, which bash otherwise treats as
redirections.

## Other things the log shows

- **The new environment started empty.** `uv pip show numpy` on line 177
  found nothing. A new uv venv doesn't copy packages from any other
  environment, not even pip.
- **Neither install downloaded anything.** Both installs report `Resolved`
  and `Installed` but no `Prepared` line, so uv took the files from its
  cache. 2.5.5 and 2.0.0 had both been downloaded before this session.
- **The prompt names the folder.** uv names a venv's prompt after the folder
  it was created in, so `(01)` and `(02)` show which environment is active.

## Does the log meet the exercise?

| Requirement | Met? | Evidence |
|---|---|---|
| Make a second environment in a new folder with `uv venv` | Yes | Lines 164-173: `exercises/02` had no `.venv`, then `uv venv` created one |
| Activate it | Yes | Lines 174-176; the prompt changes to `(02)` and `which python` points into `exercises/02/.venv` |
| Install an older numpy with a version pin | Yes | Line 182: `numpy==2.0.0`, older than the 2.5.5 in the first environment. The lesson's `1.26.4` is only an example |
| Run `python -c "import numpy; print(numpy.__version__)"` in each environment | Yes | Line 160 prints `2.5.5` in `(01)`; line 193 prints `2.0.0` in `(02)` |
| The two versions are different | Yes | 2.5.5 and 2.0.0 |
| Confirm the environments are isolated | Yes | Lines 197-202: `(01)` still has 2.5.5 after 2.0.0 went into `(02)` |

The log covers every step in the lesson's hint. The final check on lines
197-202 is what proves isolation. Installing numpy 2.0.0 into
`exercises/02/.venv` left `exercises/01/.venv` at 2.5.5. If the two
environments shared one site-packages, the second install would have
replaced 2.5.5. The different `Location` lines (13 and 189) show the two
separate site-packages folders.

## Differences from the lesson

- The first environment is a `.venv` in the `exercises/01` folder, not the
  repository root `.venv` that [exercise 1](../01/00-06-Exercises-01.md) checked.
- The pin is `numpy==2.0.0` rather than the lesson's example `numpy==1.26.4`.
- Besides `python -c`, each environment was also checked with `uv pip show`
  and `uv pip list`.
