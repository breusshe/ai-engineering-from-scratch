# Installing the NVIDIA Container Toolkit: from the first script to an install and an undo

Build It step 2 of lesson 00-07 (Docker for AI),
[`docs/en.md`](../../../../docs/en.md), installs the NVIDIA Container
Toolkit, which lets Docker containers use the host's NVIDIA GPU. This machine
has only an Intel GPU (Alder Lake-N UHD Graphics), so the step doesn't apply
here, and the lesson's "No GPU?" section covers that case. I worked through it
anyway, as if it applied, to learn what it takes.

This note records how the first script was made, why it became two scripts,
and what each one does now:

| File | What it does |
|---|---|
| [`install-nvidia-container-toolkit.sh`](install-nvidia-container-toolkit.sh) | Checks for an NVIDIA driver and Docker, then adds NVIDIA's apt repository, installs the toolkit, registers it with Docker, and tests it with a container: `nvidia-smi` in a CUDA image on a host with a driver, or a line of Python in `python:3.12-slim` on one without |
| [`uninstall-nvidia-container-toolkit.sh`](uninstall-nvidia-container-toolkit.sh) | Undoes everything the install did and returns the machine to how it was before |

| Commit | Change |
|---|---|
| `d45b7729` | The first version: the lesson's commands, copied as written |
| `f2dbc2a6` | The install made safe to rerun, with checks and a backup of `daemon.json` |
| `1861234a` | The uninstall script added |
| `a065b28c` | A GPU test added to the end of the install |
| `ae10dcb3` | This note added |
| `10e43110` | The test image listed by the install and removed by the uninstall |
| `d907a571` | This note updated for the GPU test, the image cleanup and the newest runs |
| `36cf5b48` | This commit list brought up to date |
| `e13e229b` | The test image chosen to fit the host: CUDA with a driver, `python:3.12-slim` without |
| `6bad06c3` | This note updated for the host-specific test image |

## The first version

I made the first version by copying the lesson's step 2 commands into a
script, under the same safety options I use in every script. It was never
run.

```bash
#!/bin/bash

# Safety options. Any error message is saved to output.out.
#   -e          stop at the first command that fails, with its exit code
#   -u          stop on a variable that was never set (catches typos)
#   -o pipefail in a pipeline (cmd1 | cmd2), count a failure in any
#               command, not only the last one
set -euo pipefail

# Install the NVIDIA Container Toolkit for Docker.
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
    sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
    sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

Before changing it, I compared the lesson's commands with NVIDIA's current
[installation guide](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html)
and tested the repository URL on this machine.

## What was wrong with it

### The repository URL doesn't exist for Mint

The lesson builds the URL from `$ID$VERSION_ID` in `/etc/os-release`. On
Linux Mint 22.3 that gives `linuxmint22.3`, and NVIDIA has no list for it:

```text
404 https://nvidia.github.io/libnvidia-container/linuxmint22.3/libnvidia-container.list
200 https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list
```

NVIDIA's guide no longer builds a URL per distribution. It uses one
`stable/deb` list for every Debian-based distribution.

### A failed download wasn't caught

The list was fetched with `curl -s -L`, without `-f`. Without `-f`, curl
treats a 404 as a success and prints the error page, which is HTML. `sed` and
`tee` would have written that page into the apt sources file, and the script
would have gone on. The next `apt-get update` would then fail on the broken
file, and so would every later `apt` command until the file was removed.

This is the same lesson as step 1's `docker compose --version`: a command can
succeed without doing what was asked, and `set -e` can't catch that.

### Missing pieces

- **The NVIDIA driver.** The toolkit passes the host's driver into
  containers, so the driver must already work on the host. The lesson
  doesn't mention it; NVIDIA's guide lists it as a prerequisite.
- **Logging.** The comment says errors are saved to `output.out`, but the
  script never loaded `_output.sh`.
- **Prerequisite packages.** NVIDIA's guide installs `ca-certificates`,
  `curl` and `gnupg2` first. The script installed none of them.
- **Running it again.** On a second run, `gpg --dearmor -o` stops because the
  key file already exists, and `nvidia-ctk` and the Docker restart run every
  time.
- **A test.** The lesson ends step 2 by running `nvidia-smi` in a container,
  but the first version stopped after restarting Docker, so nothing showed
  that the toolkit worked.

## The install script now

The install follows the same pattern as step 1's install script.

1. **Logging.** It loads `_output.sh`, seven folders up at the repository
   root, so every run is added to `output.out` in this folder.
2. **Checks before any change.** It stops with exit 1 if `nvidia-smi` doesn't
   work on the host, or if Docker isn't installed, and says that nothing was
   changed. On this machine it stops at the first check.
3. **Prerequisites and their dependencies.** It uses step 1's
   `ensure_packages`, which plans the install with `apt-get -s` and installs
   only when a package or one of its dependencies is missing.
4. **The signing key** is written only if it isn't there yet.
5. **The repository file** is fetched from the `stable/deb` list with
   `curl -fsSL`, and written only if it differs from the current file.
6. **The toolkit** is installed with `ensure_packages`. On the first run apt
   doesn't know the package yet, so the function refreshes the package lists
   and installs it.
7. **Docker's configuration** is changed only if `/etc/docker/daemon.json`
   doesn't already list the `nvidia` runtime. Before `nvidia-ctk` changes the
   file, the script backs it up (see below). Docker reads the file only when
   it starts, so it is restarted after the change.
8. **A container test** runs a test image chosen for the host (see below).

### The container test

I added the lesson's test to the end of the script:

```bash
docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi
```

Run as is, it had two problems. On a machine without the image, `docker run`
downloads it without saying so, as a side effect of the test. And it ran
every time, even on a host where it couldn't work. So the test now picks an
image that fits the host and runs only when that image is present:

1. **The image depends on whether `nvidia-smi` works on the host.** Build It
   step 3 compares base images, and two of them fit here. The script names
   both, then sets `test_image` to one:

   ```bash
   cuda_image=nvidia/cuda:12.4.1-base-ubuntu22.04 # For systems with CUDA
   cpu_image=python:3.12-slim                     # For systems without CUDA
   ```

   | Host | Image | Command in the container | A pass shows |
   |---|---|---|---|
   | `nvidia-smi` works | `nvidia/cuda:12.4.1-base-ubuntu22.04` | `nvidia-smi`, with `--gpus all` | Docker can use the GPU |
   | `nvidia-smi` fails | `python:3.12-slim` | `python -c "print(...)"`, without `--gpus all` | Docker can run a container, nothing more |

   The CUDA image doesn't contain `nvidia-smi`; the toolkit mounts the host's
   copy into the container, so that test can only pass when the driver works.
   Without a GPU, `--gpus all` would fail, so the CPU test leaves it out, and
   its pass message says that GPU access wasn't tested. The script prints
   which image it chose.

   In practice the CPU branch doesn't run yet. The driver check at the top
   still exits 1 on a host without a working `nvidia-smi`, before anything is
   changed, so on this machine the script never reaches the test. I kept that
   check: letting the install go on without a driver would install the four
   toolkit packages on a machine that can't use them, which is the mistake
   the uninstall script exists to undo.
2. **The image must be present.** `docker image inspect` checks for it. If
   it's missing, the script downloads it once with an explicit `docker pull`
   and says so in the log. If the download fails, it says the test can't run
   and exits 1.
3. **The test runs with `--rm --pull=never`.** `--rm` removes the container
   when it exits, so no run leaves a stopped container behind. `--pull=never`
   stops `docker run` from downloading anything on its own. The image is kept,
   so a rerun doesn't download it again.
4. **The result goes in the log.** A pass says what the test showed: that
   Docker can use the GPU, or that it ran the CPU image without testing the
   GPU. A failure says so and exits 1, so a broken setup doesn't end looking
   like a success.

Each Docker command goes through a small function, `as_docker`. It runs the
command directly when Docker answers, and through `sg docker -c` when it
doesn't, which is the case until the user logs out and back in after step 1
adds them to the `docker` group. `verify-docker.sh` in step 1 uses `sg` the
same way.

### Tracking the test image

The uninstall should remove the test image only if the install downloaded
it, not if the image was on the machine before. The two scripts share that
fact through a list of image names. The images themselves never move.

- **The image stays in Docker's storage.** `docker pull` hands the image to
  the Docker daemon, which keeps it in its own storage. On this machine
  `docker info` reports that folder as `/var/lib/docker`. The scripts never
  read or copy those files; they only use Docker's commands:
  `docker image inspect` to check whether the image exists, `docker pull` to
  download it, and `docker image rm` to remove it.
- **Only the name goes in the backup folder.** In both scripts,
  `pulled_images` is a path, `/var/backups/nvidia-container-toolkit/pulled-images`.
  That file is plain text, with one image name per line. It holds whichever
  test image the install downloaded, for example:

  ```text
  nvidia/cuda:12.4.1-base-ubuntu22.04
  ```

  The uninstall doesn't need to know which image the install chose, since it
  removes whatever names are in the list.

- **The install writes the name only after it downloads the image.** If
  `docker image inspect` finds the image, nothing is written. If it doesn't,
  the script runs `docker pull`, and only if that succeeds does it append the
  name with `echo "$test_image" | sudo tee -a "$pulled_images"`. A failed
  download leaves no entry, so the uninstall never tries to remove an image
  that was never there.
- **The uninstall reads the names and asks Docker to remove each image.**
  For each name in the list, it runs `docker image rm`, or reports the image
  as already gone. Then it deletes the list. With no list, it leaves every
  image alone and says that the install downloaded none.

The list sits in the backup folder because that folder is the install's
record of what it changed. The `daemon.json` copy records what a file looked
like before the change. The list records that the install added something
that wasn't there. With both in one root-owned folder, the uninstall reads
one place, and deleting the folder clears the whole record. The difference is
that a backup is copied back into place, while a name in the list is used to
remove something. For that reason the uninstall never treats the list as a
backup (see step 1 of the uninstall below).

### gpg instead of gnupg2

NVIDIA's guide names `gnupg2`. On Ubuntu 24.04, which Mint 22.3 is built on,
`gnupg2` is an empty transitional package. It depends on
`gnupg (>= 2.4.4-2ubuntu17.7)`, and this machine has 17.6. When I tested the
first draft with `gnupg2`, apt planned to upgrade nine installed gnupg
packages, `gpg` and `gpgv` among them, even with `--no-upgrade`: a
dependency's version requirement wins over that option. The script only needs
the `gpg` command for `gpg --dearmor`, which comes from the `gpg` package, and
that was already installed. So the script checks for `gpg`.

### The backup of daemon.json

`nvidia-ctk runtime configure` adds an `nvidia` runtime to
`/etc/docker/daemon.json`, and creates the file if there isn't one. This
machine has none. So that the change can be undone exactly, the install backs
the file up first, under `/var/backups/nvidia-container-toolkit/`:

- The copy keeps the file's full path. `/etc/docker/daemon.json` is saved as
  `/var/backups/nvidia-container-toolkit/etc/docker/daemon.json`. Docker has
  more than one `daemon.json`: a rootless Docker reads one from the user's
  `~/.config/docker/`. Keeping the full path means two files with the same
  name never share a backup, and each backup shows where it came from.
- A file that doesn't exist yet gets an empty `daemon.json.absent` marker
  instead, which tells the uninstall to delete the file, not restore it.
- An existing backup is never replaced, so running the install again keeps
  the true original.

## Why there is an undo script

The driver check is there because the toolkit is useless without an NVIDIA
GPU. I was concerned that someone without one could still force the install:
by removing the check, by running the first version, or by typing the
commands by hand. The check is the only thing that looks for a GPU; the
commands themselves only add a repository, install packages and edit a file.
The likely result is a machine
with an extra apt repository and key, four packages that do nothing, and a
Docker configuration that names a runtime that can't work. Once they realise
the mistake, they need a clean way back, not a hunt through `/etc` for what
changed.

So the install became two scripts: one that makes the changes and one that
reverses them. `uninstall-nvidia-container-toolkit.sh` works in the reverse
order of the install, and each step checks first and acts only on what is
still there. It is safe to run more than once, or after an install that
stopped part way.

0. **The test image.** The container test is the last thing the install
   does, so removing its image comes first, whether it was the CUDA image or
   `python:3.12-slim`. The uninstall reads each image name from
   `pulled-images` (see [Tracking the test image](#tracking-the-test-image))
   and removes that image from Docker's storage with `docker image rm`, or
   reports it as already gone. Then the list is deleted. `docker image rm` fails while a container still uses the
   image, such as one left by a `docker run` without `--rm`. The script then
   says so, points to `docker ps -a`, and keeps the list, so running the
   uninstall again after removing that container finishes the job.
1. **Docker's configuration.**
   - It restores every backup under `/var/backups/nvidia-container-toolkit/`,
     however many there are. The original location is the backup's path with
     the backup folder taken off the front. A `.absent` marker means the file
     is deleted. A file that already matches its backup is left alone. Then
     the backup folder is deleted, so a later install backs up afresh.
   - `pulled-images` lives in the same folder but is never treated as a
     backup. If step 0 kept it, everything else in the folder is deleted and
     the list stays. A folder holding only the list doesn't count as having
     backups, so the fallback below still runs when it should.
   - Each changed file restarts the Docker that reads it. A system file
     restarts the system service with `sudo systemctl restart docker`. The
     current user's own rootless `daemon.json` runs
     `systemctl --user try-restart docker`, without `sudo`, because under
     `sudo` the `--user` option would point at root's services. `try-restart`
     restarts rootless Docker only if it is running, and the script first
     checks that the service exists, because `try-restart` exits with 5 for a
     missing one and `set -e` would stop the script there. For another user's
     rootless file, it prints the command that user must run.
   - **If there are no backups**, as after an install by the first version or
     by hand, it falls back to editing the file. It removes only the `nvidia`
     runtime, and `default-runtime` if that is `nvidia`, and deletes the file
     if nothing else is left. This covers the forced install described above.
2. **The packages.** It purges whichever of `nvidia-container-toolkit`,
   `nvidia-container-toolkit-base`, `libnvidia-container-tools` and
   `libnvidia-container1` are on disk, including any removed with their
   configuration left behind. Purging also deletes
   `/etc/nvidia-container-runtime/`.
3. **The repository file** is deleted, and `apt update` is run so apt forgets
   NVIDIA's packages.
4. **The signing key** is deleted.

It leaves `ca-certificates`, `curl` and `gpg` alone, because they were
installed before step 2 and step 1's Docker repository needs them. It also
leaves Docker and any NVIDIA driver alone.

Restoring puts back the whole original file, so any other change made to
`daemon.json` after the install is lost. The script's comments say so.

## How the scripts were tested

Both scripts passed `bash -n`. Because this machine has no GPU, the install
can't get past its first check here, so most of the testing used copies of
the scripts in a scratch folder:

- With a stand-in `nvidia-smi` and a stand-in `sudo` that only printed what
  it would run, the install made every change in the right order and exited 0.
- Against a scratch copy of the file system, with `apt`, `systemctl` and
  `nvidia-ctk` faked and the file commands run for real:
  - With no `daemon.json` before the install, the install wrote the `.absent`
    marker and the uninstall deleted the `daemon.json` that `nvidia-ctk` had
    created. Nothing was left behind.
  - With a `daemon.json` holding its own setting, the install backed it up, a
    second install kept that backup, and after the uninstall `cmp` showed the
    file was identical to the original.
  - Backups of `/etc/docker/daemon.json` and two rootless files from different
    home folders were each restored to their own folder, with the right
    restart or message for each.
  - Running the uninstall again found nothing to undo.
- A stand-in `dpkg-query` checked that the uninstall purges packages that are
  installed (`ii`) or left with their configuration (`rc`), and skips ones
  that aren't on disk.
- Stand-ins for `docker` and `sg` checked the container test. These ran
  before the test chose its image, so they cover the GPU test:

  | Case | Result |
  |---|---|
  | First run, image missing | Downloads the image, runs the test, exit 0 |
  | Rerun, everything in place | No download, runs the test, exit 0 |
  | Image can't be downloaded | Says the test can't run, exit 1 |
  | `nvidia-smi` fails in the container | "The GPU test failed", exit 1 |
  | `docker` group not active | Runs through `sg`, exit 0 |
- After the image choice was added, the test block alone ran again with
  stand-ins for `docker`, `sg`, `sudo` and `nvidia-smi`:

  | Case | Result |
  |---|---|
  | No GPU, first run | Picks `python:3.12-slim`, downloads and lists it, runs Python without `--gpus all`, exit 0 |
  | No GPU, rerun | No download, runs the test, exit 0 |
  | GPU | Picks the CUDA image, runs `nvidia-smi` with `--gpus all`, exit 0 |
  | No GPU, `docker` group not active | Runs through `sg`; the quoted Python argument arrives in one piece, exit 0 |
- A stand-in `docker` that kept track of whether the image existed checked
  that the image is removed only when the install downloaded it:

  | Case | Result |
  |---|---|
  | Image absent before the install | The install downloads and lists it; the uninstall removes it, and nothing is left |
  | Image already there before the install | The install doesn't list it; the uninstall leaves it |
  | Image in use when uninstalling | "Couldn't remove", `daemon.json` restored, only the list kept, exit 0 |
  | The same, run again once the image is free | The image and the list are removed, and nothing is left |

The real `apt purge`, the file removals, the container test (with either image) and the image removal
have not run on a real system. That would take an actual install, which needs an NVIDIA GPU.

## The runs in output.out

`output.out` in this folder is ignored by git. Each run of either script is
added to it. This section covers the two newest runs, from 2026-12-11, which
used the current versions of both scripts:

```text
===== 2026-12-11 17:10:12  install-nvidia-container-toolkit =====
 No working NVIDIA driver (nvidia-smi failed). Install the driver first; nothing was changed.

===== 2026-12-11 17:10:16  uninstall-nvidia-container-toolkit =====
 The install downloaded no test image
 No backups to restore in /var/backups/nvidia-container-toolkit
 Docker has no nvidia runtime configured
 No toolkit packages installed
 NVIDIA's repository isn't configured
 NVIDIA's signing key isn't present
```

### The install (17:10:12)

The install stopped at its first check, because `nvidia-smi` doesn't work on
a machine without an NVIDIA GPU, and exited 1. Nothing after the check ran:
no packages, no repository, no key, no change to `daemon.json`, no backup,
and no container test. Because the test never ran, the test image wasn't
downloaded, so nothing was added to a `pulled-images` list.

### The uninstall (17:10:16)

The uninstall worked through its steps in order and found nothing to undo:

| Line | Step | What it means |
|---|---|---|
| The install downloaded no test image | 0 | There is no `pulled-images` list, so every Docker image is left alone |
| No backups to restore | 1a | The install made no backup, so there is nothing to put back |
| Docker has no nvidia runtime configured | 1b | There is no `daemon.json` with an `nvidia` runtime to clean up |
| No toolkit packages installed | 2 | None of the four packages are on disk |
| NVIDIA's repository isn't configured | 3 | There is no list file to remove |
| NVIDIA's signing key isn't present | 4 | There is no key to remove |

It made no `sudo` calls, so it didn't ask for a password. Together, the two
runs show that on a machine without a GPU, the install leaves the system as
it found it, and the uninstall confirms there is nothing left behind.

The log holds no login name, machine name or home path.

## What I learned

- **Lesson commands go out of date.** The per-distribution URL was replaced
  by one `stable/deb` list, and the lesson still uses the old one. Checking
  the vendor's current guide before running anything caught it.
- **Mint isn't Ubuntu to every script.** Mint's `ID` and `VERSION_ID` name
  Mint, not the Ubuntu release it is built on, so any URL built from them can
  fail.
- **`curl` needs `-f` in a pipeline.** Without it, an HTTP error is a success,
  and the error page flows on into whatever comes next.
- **A package name in a guide isn't always the package you need.** `gnupg2`
  is a transitional package on Ubuntu 24.04, and its version requirement
  would have upgraded nine packages.
- **Check what can't be installed before changing anything.** The driver
  check means a machine without a GPU is never half set up.
- **Anything an install changes should be undoable.** Backing up a file
  before changing it, keyed by its full path, lets the undo put back exactly
  what was there, including "nothing".
- **`systemctl --user` runs as the user.** Under `sudo` it would manage
  root's services instead.
- **A test shouldn't change the system on its own.** `docker run` downloads a
  missing image without asking. Checking for the image and pulling it
  explicitly makes the download visible in the log, and `--pull=never` keeps
  the test from doing it again.
- **A test should fit the machine it runs on.** A GPU test can't pass
  without a GPU, so the install picks the CUDA image or the CPU-only Python
  image from step 3's list, and says which one it tested.
- **Undo only what you did.** The uninstall removes the test image only when
  the install's own list says the install downloaded it, so an image that was
  there before stays.

## Running the scripts

From `07-docker-for-ai/scratch`:

```bash
bash manual/Steps/02/install-nvidia-container-toolkit.sh
bash manual/Steps/02/uninstall-nvidia-container-toolkit.sh
```

The install needs a working NVIDIA driver and Docker from step 1. The
uninstall can be run at any time; on a machine without the toolkit, it
reports that there is nothing to undo.
