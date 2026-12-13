# Building and testing the ai-dev image on a machine without a GPU

Build It step 4 of lesson 00-07 (Docker for AI),
[`docs/en.md`](../../../../docs/en.md), builds an image named `ai-dev` from
the lesson's Dockerfile and runs two commands in it: a PyTorch check and a
Jupyter server. The lesson's Dockerfile and commands assume an NVIDIA GPU.
This machine has only an Intel GPU, so I kept the lesson's Dockerfile, added
a CPU-only one, and wrote scripts that pick what fits the machine.

| File | What it does |
|---|---|
| [`Dockerfile.cuda`](Dockerfile.cuda) | The lesson's Dockerfile, for a host with an NVIDIA GPU |
| [`Dockerfile.cpu`](Dockerfile.cpu) | A CPU-only variant with the same packages |
| [`build.sh`](build.sh) | Builds `ai-dev` from the Dockerfile that fits the host |
| [`test-pytorch-cuda.sh`](test-pytorch-cuda.sh) | Runs the lesson's PyTorch check in the container |
| [`test-jupyter.sh`](test-jupyter.sh) | Runs the lesson's Jupyter server in the container |
| [`clean-output-file.out`](clean-output-file.out) | A copy of `output.out` with the build and both test runs |

| Commit | Change |
|---|---|
| `7d0d010a` | `Dockerfile.cuda` added |
| `9d1e56c5` | `Dockerfile.cpu` added |
| `f87e1244` | `build.sh` added |
| `7d8e51bc` | `test-pytorch-cuda.sh` and `test-jupyter.sh` added |
| `ce07a19a` | The run log added |
| `1a38f6f4` | This note added |
| `22f69618` | This note updated with where the mounts live |

The first versions of `build.sh` and the two test scripts, shown below, were
changed before anything was committed, so they aren't in the history.

## The lesson's Dockerfile

I typed the Dockerfile from the lesson by hand and compared it with the
lesson's listing and with [`code/Dockerfile`](../../../../code/Dockerfile).
The first comparison found five lines without their trailing `\`: two in the
`get-pip.py` step and three in the PyTorch step. Without the `\`, a `RUN`
ends early and Docker reads the next line, such as `&& rm /tmp/get-pip.py`,
as a new instruction. Docker reads the whole file before it runs anything,
so the build would have stopped at once with an unknown-instruction error.
After I added them, the file was identical to `code/Dockerfile`, byte for
byte.

I then renamed it `Dockerfile.cuda`, to pair it with the CPU variant, and
added a header comment. Everything below the comment is still identical to
`code/Dockerfile`.

### What doesn't fit this machine

The Dockerfile builds here: building needs no GPU, and everything it
downloads still exists. I checked that the deadsnakes PPA still publishes
Python 3.12 for Ubuntu 22.04, that the pinned `get-pip.py` still matches its
sha256 hash, and that PyTorch publishes `torch-2.6.0+cu124` for Python 3.12
on x86_64. The problems are in what the image is for:

- **CUDA can't be used.** The container can use CUDA only with `--gpus all`
  on a host with an NVIDIA driver and the toolkit from step 2. Here,
  PyTorch would report `CUDA: False`, and the CUDA base image (about 4 GB,
  by the lesson's figure) and the cu124 wheels would be dead weight.
- **`--platform=linux/amd64` does nothing here.** It is there so that the
  build works on Apple Silicon. On an amd64 host, `docker build --check`
  warns about it with `FromPlatformFlagConstDisallowed`. It is a warning,
  not an error.

## The CPU-only Dockerfile

`Dockerfile.cpu` installs the same Python packages without CUDA:

| Lesson | CPU variant | Why |
|---|---|---|
| `nvidia/cuda:12.4.1-devel-ubuntu22.04`, with `--platform` | `python:3.12-slim` | The CPU-only image from step 3. The host is already amd64. |
| deadsnakes PPA, `update-alternatives`, `get-pip.py` | removed | The base image already has Python 3.12 and pip |
| `git`, `curl`, `build-essential` | kept | `build-essential` lets pip compile a package that has no wheel |
| `torch==2.6.0+cu124` and its partners, from the cu124 index | the `+cpu` builds of the same versions, from the cpu index | No CUDA libraries are downloaded |

It still installs PyTorch. The `+cpu` builds have the same code and API as
the `+cu124` builds, so code written for the lesson runs unchanged.
`transformers` and `accelerate` need `torch>=2.6`, which 2.6.0 meets, so pip
doesn't replace it. The `+cpu` wheels exist for x86_64 only, which the
file's comments say.

`docker build --check` reports no warnings for it.

## build.sh

### The first version

```bash
#!/bin/bash
set -euo pipefail
. "$(dirname "$0")/../../../../../../../scratch/_output.sh"
cd "$(dirname "$0")"

docker build -t ai-dev -f phases/00-setup-and-tooling/07-docker-for-ai/code/Dockerfile .
```

The logging line and the `cd` were right. The build line wasn't:

- **The Dockerfile path.** The lesson runs the command from the repository
  root. After the `cd`, the script is in `Steps/04`, so Docker looked for
  `Steps/04/phases/...`. A `docker build --check` from that folder failed:

  ```text
  ERROR: failed to build: resolve : lstat phases: no such file or directory
  ```

- **The file.** Even with the path fixed, it would have built the lesson's
  file, not one of the two in this folder.
- **The docker group.** It called `docker` directly. Until the user logs in
  again after step 1, the `docker` group isn't active, and the command fails
  with "permission denied".
- **No Docker check.** Without Docker, it failed with "command not found"
  and no explanation.

### The script now

1. **Docker check.** It stops with exit 1 and points to step 1 if Docker
   isn't installed.
2. **`as_docker`.** The same function as in step 2. It runs a command
   directly when Docker answers, and through `sg docker -c` when it doesn't.
3. **The Dockerfile.** If `nvidia-smi` works, it builds from
   `Dockerfile.cuda`; otherwise from `Dockerfile.cpu`. The log says which and
   why. Both builds are tagged `ai-dev`, so the lesson's later commands work
   as written. The tag alone doesn't show which build it is.
4. **The build** runs from this folder with a bare `-f <file>`. Neither
   Dockerfile copies files into the image, so the build context doesn't
   matter.

Running it again is safe: Docker reuses cached layers and moves the tag.

## The test scripts

### The first versions

`test-pytorch-cuda.sh` ran the lesson's PyTorch check:

```bash
docker run --rm -it --gpus all \
    -v $(pwd):/workspace \
    -v ~/models:/models \
    ai-dev python -c "import torch; print(f'PyTorch {torch.__version__}, CUDA: {torch.cuda.is_available()}')"
```

`test-jupyter.sh` ran the lesson's Jupyter command the same way, with
`-p 8888:8888`. Both had the same safety options, logging and `as_docker`
function as `build.sh`, but neither called `as_docker`.

I ran each part against the `ai-dev` image to see what would happen:

| Test | Result |
|---|---|
| `--gpus all` | `docker: Error response from daemon: failed to discover GPU vendor from CDI: no known GPU vendor found`. The container never starts. |
| The PyTorch check, without `--gpus` | `PyTorch 2.6.0+cpu, CUDA: False` |
| The Jupyter command, without `--gpus` | Notebook 7.6.6 started and served `/workspace` |
| `id` in the container | `uid=0(root)` |

So the commands inside the container worked, and these were the problems:

- **`--gpus all`** stopped both scripts on this machine.
- **The docker group.** `docker` was called directly, so `sg` was never
  used.
- **Root-owned files.** `~/models` didn't exist, and Docker creates a
  missing mount folder as root. The container runs as root, so whatever it
  writes through a mount belongs to root on the host.
- **Unquoted `$(pwd)`.** It worked only because the path has no spaces.
- **No checks.** Without the `ai-dev` image, `docker run` tries to download
  `ai-dev` from Docker Hub and fails with "pull access denied".
- **The Jupyter token.** Jupyter prints its access URL with a token, and
  `_output.sh` copies everything printed to `output.out`.
- **`-it`** needs a terminal on stdin, so the scripts can't run without one.
  I accepted that, since I run them from a terminal.
- **Port 8888** is published on every network interface. I accepted that
  too.

### The scripts now

Both scripts share these steps:

1. **Checks before anything runs.** They stop with exit 1 if Docker isn't
   installed or the `ai-dev` image doesn't exist, and say what to run first.
2. **`--gpus all` only when it works.** The flag is used only when
   `nvidia-smi` works on the host and a throwaway container started with
   `--gpus all` runs. The second check catches a host with the driver but
   not the step 2 toolkit, which fails the same way. On this machine the
   flag is left out.
3. **The models folder.**

   | `~/models` | What the script does |
   |---|---|
   | Missing | Makes it, owned by the user |
   | Owned by the user | Says so |
   | Owned by someone else, such as root | Gives it back with `sudo chown`, which asks for a password |
   | Not a folder | Stops with exit 1 |

   Only the folder changes owner. Files the container writes into it still
   belong to root.
4. **Quoted mounts.** `"$(pwd)"` and `"$models"` work with spaces.
5. **`as_docker`** runs every Docker command.

`test-jupyter.sh` also keeps the token out of the log. Jupyter's output goes
through a `scrub_token` function. In each line with `token=<hex>`, the token
is replaced with `token=<scrubbed>` before the line reaches `output.out`. The
line with the real token is written straight to the terminal (`/dev/tty`),
which `output.out` never sees, so the URL can still be opened. The screen
shows both lines.

## How the scripts were tested

All five files passed their checks: `bash -n` for the scripts and
`docker build --check` for both Dockerfiles. Then:

- **Stand-ins** for `docker`, `sg`, `nvidia-smi` and `sudo`, with copies of
  the scripts:

  | Case | `build.sh` | Test scripts |
  |---|---|---|
  | No GPU | `Dockerfile.cpu`, exit 0 | flag left out, exit 0 |
  | Driver but no toolkit | (not checked) | flag left out, with a hint about step 2, exit 0 |
  | Driver and toolkit | `Dockerfile.cuda`, exit 0 | `--gpus all` passed, exit 0 |
  | `docker` group not active | runs through `sg`, exit 0 | runs through `sg`, exit 0 |
  | No `ai-dev` image | (not checked) | message, exit 1 |
  | Docker not installed | message, exit 1 | message, exit 1 |

- **A dry run of `build.sh`** with the real tools and logging, with the
  build changed to `docker build --check`. It picked `Dockerfile.cpu`, went
  through `sg` because my shell lacked the group, and exited 0.
- **Real runs of the test scripts** from copies in a folder whose name has
  a space, with `script` providing a terminal for `-it`. Both mounts worked,
  the new models folder belonged to the user, and the Jupyter log had no
  real token while the screen capture had all of them.
- **The models folder** cases were tested on their own. A container made a
  real root-owned folder, and a stand-in `sudo` showed the command
  `chown 1000:1000 ~/models`. The real `chown` didn't run.

## The runs in clean-output-file.out

`output.out` is ignored by git, so `clean-output-file.out` is a copy of it.
I checked it before committing: every Jupyter token reads `<scrubbed>`, and
it holds no login name, machine name, home path, private IP address or
`sudo` prompt. It holds three runs, all from 2026-12-12.

### build (13:53:58)

The script found no working NVIDIA driver and built from `Dockerfile.cpu`.
The image was created at 13:57:11, about 3 minutes after the run started,
and is 3.26 GB. The largest layers, from `docker history ai-dev`:

| Layer | Size | Build time |
|---|---|---|
| `git`, `curl`, `build-essential` | 393 MB | 38.1 s |
| pip, setuptools, wheel upgrade | 27.1 MB | 5.6 s |
| PyTorch, CPU builds (the torch wheel itself is 178.6 MB) | 963 MB | 51.6 s |
| numpy, pandas, Jupyter, transformers and the rest | 1.01 GB | 89.6 s |

Writing the finished image took another 64.2 s.

### test-pytorch-cuda (14:26:06)

```text
 Docker found: Docker version 29.10.2, build 57d3ebd
 Image found: ai-dev
 No working NVIDIA driver (nvidia-smi failed), so --gpus all is left out
 Made the models folder: ~/models
PyTorch 2.6.0+cpu, CUDA: False
```

The script made `~/models`, left out `--gpus all`, and the container
reported the CPU build of PyTorch with no CUDA, which is right for this
machine.

### test-jupyter (14:26:26)

The script found `~/models`, now owned by the user, and started Jupyter.
Every URL in the log reads `token=<scrubbed>`. Jupyter's own timestamps are
in UTC (21:26), 7 hours ahead of the host's time zone, because the container
has no time zone set.

Stopping it took three Control-Cs. The first one asked "Shut down this
Jupyter server (y/[n])?", and with no answer for 5 seconds, Jupyter carried
on. The second brought the question back, and the third, right after it,
shut the server down. That is Jupyter's "Control-C twice" rule: the second
press must come within 5 seconds of the first.

## Where the mounts live on this machine

Both `-v` options in the test scripts are bind mounts: each shows a folder
that is already on the host to the container. Docker makes no storage of its
own for them, so the "volumes" are ordinary folders:

| In the container | On the host | After the runs above |
|---|---|---|
| `/workspace` | `07-docker-for-ai/scratch/manual/Steps/04`, this folder | Only the step 4 files, all owned by the user |
| `/models` | `~/models` | Empty, owned by the user |

- **`/workspace`** comes from `-v "$(pwd)":/workspace`. Each test script
  runs `cd "$(dirname "$0")"` first, so `$(pwd)` is the script's own folder.
  The container sees this folder's files, and anything it writes to
  `/workspace` appears here at once. It wrote nothing: I opened no notebook
  in Jupyter, so no `.ipynb_checkpoints` folder was made, and nothing here
  belongs to root.
- **`/models`** comes from `-v "$models":/models`, with
  `models="$HOME/models"`. `test-pytorch-cuda.sh` made it at 14:26, and no
  model has been downloaded into it.

A bind mount isn't a copy. The container reads and writes the same files on
the host's disk, so deleting a file in `/workspace` from inside the
container deletes it here.

### No Docker-managed volumes

`docker volume ls` lists nothing. Both Dockerfiles declare
`VOLUME ["/workspace", "/models"]`, and a run without `-v` for those paths
gets an anonymous volume for each, which Docker stores under
`/var/lib/docker/volumes`. That happened in the checks I ran by hand without
mounts, such as `id` and `jupyter notebook --version`, but `--rm` deletes a
container's anonymous volumes when it exits. The test scripts mount both paths, which
replaces the anonymous volumes. So the `VOLUME` line keeps nothing on its
own; only the `-v` options do.

A named volume, written `-v models:/models` without a slash, would be
different: Docker would keep it under `/var/lib/docker/volumes/models/_data`,
list it in `docker volume ls`, and keep it after `--rm`.

### Where the image is

The image isn't in either folder. `docker info` reports Docker's storage as
`/var/lib/docker`, which only root can read. The 3.26 GB `ai-dev` image, with
its Python, PyTorch and Jupyter layers, is kept there and managed with
`docker image ls` and `docker image rm`.

## What I learned

- **A hand-typed Dockerfile needs a diff.** Five missing `\` looked fine by
  eye, and each one would have broken the build.
- **A relative path depends on where the command runs.** The lesson's
  `-f phases/...` works from the repository root only, and the script's `cd`
  moved it somewhere else.
- **The CUDA image is for GPU hosts.** On a host without a GPU, the same
  packages on `python:3.12-slim` with CPU-only PyTorch give the same result.
- **Test for the GPU the way Docker will use it.** A working `nvidia-smi`
  isn't enough; Docker also needs the toolkit. Trying `--gpus all` with a
  container that only runs `true` checks both.
- **A root container makes root files on the host.** Docker creates a
  missing mount folder as root, and the container writes as root, so the
  scripts make `~/models` themselves and give it back if root owns it.
- **The mounts are my own folders.** A bind mount shows a host folder to the
  container, so the data stays in `Steps/04` and `~/models` after every
  container is gone. The `VOLUME` line in the Dockerfile keeps nothing by
  itself, and the image lives apart from both, in `/var/lib/docker`.
- **Logs can hold secrets.** Everything printed goes to `output.out`, so the
  Jupyter token is replaced before it gets there and shown on the terminal
  only.

## Running the scripts

From `07-docker-for-ai/scratch`:

```bash
bash manual/Steps/04/build.sh
bash manual/Steps/04/test-pytorch-cuda.sh
bash manual/Steps/04/test-jupyter.sh
```

`build.sh` needs Docker from step 1. The test scripts need the `ai-dev`
image from `build.sh` and a terminal. Open Jupyter with the URL that has the
real token, from the terminal, not from the log. Stop it with Control-C
twice within 5 seconds.
