# Exercise 4: install a package outside any environment

The fourth exercise at the end of lesson 00-06 (Python environments),
[`../../../docs/en.md`](../../../docs/en.md):

> Deliberately install a package globally (without activating a venv),
> notice where it goes, then uninstall it

The lesson's hint: deactivate every environment, run
`pip install --user <small package>`, then run `pip show <package>` and read
the `Location` line. Uninstall it with `pip uninstall <package>` and run
`pip show` again to confirm that it is gone.

On this machine (Ubuntu 24.04), the exercise can't be completed as written.
Every attempt at a global install either went into a virtual environment or
was refused. The log records those attempts.

## The log

[`04-install-package-against-system.out`](04-install-package-against-system.out)
is a copy of the terminal session.

Before saving the log, I removed my login name and machine name from it:

- Every prompt shows `login@machine` instead of my login and machine name.
- Paths start at `~` instead of my home folder.
- The `sudo` password prompt (line 39) reads `password for user`, and the
  `ll` listing (lines 237-239) shows `user user` as the file owner and group.

Lines 1-233 ran from `exercises/03`, not `exercises/04`. That is why the
first `uv pip` commands found exercise 3's `.venv`.

## What was done

### Attempts from `exercises/03` (lines 1-164)

| Log lines | Command | Result |
|---|---|---|
| 1-2 | `uv pip install numpy` | `Checked 1 package`: numpy was already in `exercises/03/.venv` |
| 3-21 | `uv pip install anthropic` | Installs anthropic and 15 dependencies into `exercises/03/.venv` |
| 22-27 | `uv pip show anthropic` | `Location:` is `exercises/03/.venv/...`, not a global folder |
| 28-30 | `uv pip uninstall anthropic` | Removes anthropic only; its 15 dependencies stay |
| 31-32 | `deactivate` | `deactivate: command not found`: no environment was active |
| 33-35 | `pip install --user anthropic` | `Command 'pip' not found`: Ubuntu's Python has no pip |
| 36-37 | `uv pip install --user anthropic` | `pip's --user is unsupported` |
| 38-122 | `sudo apt install python3-pip` | Installs pip 24.0 and 12 other Ubuntu packages, 43.6 MB |
| 123-143 | `pip install --user anthropic` | `error: externally-managed-environment` |
| 144-164 | `pip install --user numpy` | The same error |

### Cleaning up exercise 3 (lines 165-240)

| Log lines | Command | Result |
|---|---|---|
| 165-182 | `uv sync` | `Uninstalled 15 packages`: the dependencies line 28 left behind |
| 183 | `source .venv/bin/activate` | The prompt changes to `(exercise-03)` |
| 184-186 | `uv sync` | `Checked 1 package`: nothing to do |
| 187-233 | `uv add "torch>=2.3" "anthropic>=0.39"` | Puts torch and anthropic back in exercise 3; installs 44 packages |
| 234 | `cd ../04` | The prompt still shows `(exercise-03)` |
| 235-239 | `ll` | Only the log file is in `exercises/04`; no `.venv` |
| 240 | `deactivate` | The `(exercise-03)` prefix disappears from the prompt |

### Attempts with nothing active (lines 241-301)

| Log lines | Command | Result |
|---|---|---|
| 241-243 | `uv pip install numpy` in `exercises/04` | Uses `~/ai-engineering-from-scratch/.venv`, the repository's environment |
| 244 | `cd ~` | Moves out of the repository |
| 245-246 | `uv pip install numpy` | `No virtual environment found` |
| 247-266 | `uv pip install --system numpy` | Targets `/usr`; refused because it is externally managed |
| 267-268 | `uv pip install --user numpy` | `pip's --user is unsupported` |
| 269-270 | `python3 -m site --user-site` | `~/.local/lib/python3.12/site-packages` |
| 271-272 | `python3 -m site --user-site numpy` | The same path; the extra argument is ignored |
| 273-274 | `python3 show numpy` | A typo for `pip show`: `can't open file '~/show'` |
| 275-277 | `pip show numpy` | `Package(s) not found: numpy` |
| 278-298 | `pip install --user numpy` | `error: externally-managed-environment` |
| 299-301 | `pip show numpy` | Still `Package(s) not found: numpy` |

### Cleaning up the system (lines 302-352)

| Log lines | Command | Result |
|---|---|---|
| 302-317 | `sudo apt remove python3-pip` | Removes pip, 7 MB. apt lists 11 packages that are no longer needed |
| 318-339 | `sudo apt autoremove` | Removes those 11 packages, 34.3 MB |
| 340-352 | `sudo apt install --reinstall python3-charset-normalizer` | Reinstalls the same version, 3.3.2-1; the `pip show` warning's cause is unchanged |

## What I learned

### Ubuntu protects its own Python (PEP 668)

Ubuntu's Python 3.12.3 in `/usr` is marked as externally managed by the
file `/usr/lib/python3.12/EXTERNALLY-MANAGED`. While that file exists, pip
refuses to install packages into that Python. That includes
`pip install --user`, which would write to `~/.local`. A package there
would be imported ahead of the versions apt installed, and Ubuntu's own
Python tools rely on those.

The error message gives three ways forward:

- `apt install python3-xyz` for a package Ubuntu provides
- a virtual environment for anything else
- `pipx` for command-line applications

The only way past the check is `--break-system-packages`, which the message
says risks breaking the OS's Python. pip 24.0 checks the same file before
uninstalling, so `pip uninstall` would need the flag as well.

### uv refuses too, in different ways

| Command | What uv does |
|---|---|
| `uv pip install` with no active venv, inside the repository | Searches the current folder and each parent for a `.venv` and installs there (lines 1-2, 3-21 and 241-243) |
| `uv pip install` in `~` | Stops: `No virtual environment found` (lines 245-246). It doesn't fall back to the system Python |
| `uv pip install --system` | Targets `/usr`, reads the same `EXTERNALLY-MANAGED` file, and refuses (lines 247-266) |
| `uv pip install --user` | Not supported at all (lines 36-37 and 267-268) |

The parent-folder search is easy to miss. Running `uv pip install` anywhere
inside the repository, with nothing activated, installs into the shared
`.venv` at the repository root. Line 242 shows this:
`Using Python 3.12.16 environment at: ~/ai-engineering-from-scratch/.venv`.

### Where a `--user` install would go

`python3 -m site --user-site` prints the folder that `pip install --user`
writes to: `~/.local/lib/python3.12/site-packages` (line 270). Ubuntu's
`python3` searches it automatically, outside any virtual environment. The
folder doesn't exist on this machine, so nothing has ever been installed
there. `site` takes no package name, so `--user-site numpy` printed the same
folder (line 272).

### Ubuntu's Python has no pip

Lines 33-35 show that `pip` isn't installed with Ubuntu's Python. Installing
it took `sudo apt install python3-pip` (lines 38-122), which also brought in
setuptools, wheel, the Python development headers, and some JavaScript
libraries for documentation: 13 packages, 43.6 MB.

Nothing in the course uses the system pip, so I removed it again at the end
of the session:

1. `sudo apt remove python3-pip` (lines 302-317) removed only pip itself.
   apt doesn't remove the packages it brought in. It lists them as
   "automatically installed and are no longer required" and suggests
   `sudo apt autoremove`.
2. `sudo apt autoremove` (lines 318-339) removed 11 of them.

That is 12 of the 13 packages. `python3-setuptools` is still installed.
apt still marks it as automatically installed, but `python3-pkg-resources`,
which was already on the system, lists it as a suggested package. By
default, `autoremove` keeps any package that another installed package
suggests. Keeping setuptools is harmless, and Ubuntu's own Python packages
may use it.

So the session's only lasting change to the system is `python3-setuptools`.
`pip` is gone again: `pip --version` now gives `command not found`.

### `uv pip uninstall` leaves dependencies behind

`uv pip uninstall anthropic` (lines 28-30) removed only anthropic. Its 15
dependencies, such as `pydantic` and `httpx2`, stayed in exercise 3's
`.venv`. At that point exercise 3's `pyproject.toml` listed only numpy. The
next `uv sync` (lines 165-182) removed the 15 leftovers, because `uv sync`
makes the environment match `uv.lock` exactly. It installs what is missing
and removes what isn't listed. `uv pip` commands only do what they are told.

The later `uv add` (lines 187-233) restored exercise 3's torch and
anthropic and installed 44 packages in about a second. There is no
`Prepared` line, so all of them came from uv's cache.

### An activated environment follows the shell

After `cd ../04` (line 234), the prompt still started with `(exercise-03)`.
Activation belongs to the shell session, not to a folder, and it lasts until
`deactivate`. When no environment is active, `deactivate` doesn't exist
(lines 31-32), because `activate` is what defines it.

### The `charset_normalizer` warning

Both `pip show` runs printed:

```text
WARNING: Skipping /usr/lib/python3.12/dist-packages/charset_normalizer-3.3.2.dist-info due to invalid metadata entry 'name'
```

That folder belongs to Ubuntu's `python3-charset-normalizer` package. It
holds only an `INSTALLER` file. There is no `METADATA` file, which is where
pip reads a package's name, so pip skips the folder.

I reinstalled the package (lines 340-352) to restore the missing file, but
the folder still holds only `INSTALLER`. The file wasn't lost.
`dpkg -L python3-charset-normalizer` lists what the package installs:

- `/usr/lib/python3/dist-packages/charset_normalizer-3.3.2.dist-info/`,
  with a complete set of files, `METADATA` included
- `/usr/lib/python3.12/dist-packages/charset_normalizer-3.3.2.dist-info/`,
  with only `INSTALLER`

So the half-empty folder comes from Ubuntu's package itself, and reinstalling
puts it back exactly as it was. The warning would still appear. It's
harmless: charset_normalizer is found and works through the complete copy in
`/usr/lib/python3/dist-packages`, and the warning doesn't affect this
exercise.

## Does the log meet the exercise?

Not as the exercise is written. It does cover what the exercise can do on
Ubuntu 24.04:

| Step | Met? | Evidence |
|---|---|---|
| Deactivate every environment | Yes | Lines 31-32 (nothing active) and line 240 |
| `pip install --user <small package>` | Run, refused | Lines 123, 144 and 278: `externally-managed-environment` |
| `pip show <package>` and read `Location` | Partly | `pip show` ran (lines 275 and 299), but there was no `Location` because nothing was installed. `python3 -m site --user-site` shows where a `--user` install would go (line 270) |
| `pip uninstall <package>` | Not possible | Nothing was installed |
| `pip show` again to confirm it is gone | Yes, in effect | Line 299: numpy is still not found after the refused install |

The exercise is meant to show that a global install lands outside any
project and has to be cleaned up by hand. On this machine, pip and uv both
refuse before that can happen. The log records each refusal and the folder a
`--user` install would use. I'm counting the exercise as done in its blocked
form. Completing it as written would need
`pip install --user --break-system-packages`, which overrides the
protection this exercise is warning about.

## Differences from the lesson

- The install was refused, so there is no `Location` line from `pip show`
  and nothing to uninstall.
- The `--user` folder comes from `python3 -m site --user-site` instead.
- `pip` had to be installed first with `sudo apt install python3-pip`.
- The session also tried uv (`uv pip install`, `--system` and `--user`),
  which the lesson doesn't mention.
- pip was installed with apt for the exercise and removed again at the end,
  leaving only `python3-setuptools` behind.
- `python3-charset-normalizer` was reinstalled to try to fix the `pip show`
  warning. The reinstall changed nothing, because the package itself
  installs the incomplete folder.
- The first part of the session ran from `exercises/03` and changed that
  exercise's environment. `uv sync` and `uv add` later put it back.
