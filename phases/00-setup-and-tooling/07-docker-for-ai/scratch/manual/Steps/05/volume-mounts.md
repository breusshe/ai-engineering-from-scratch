# Volume mounts: what step 5 asks for

Build It step 5 of lesson 00-07 (Docker for AI),
[`docs/en.md`](../../../../docs/en.md), is called "Volume mounts for data
and models". When I read it, I wasn't sure what it expected me to do. It
reads as an explanation, not a task, and this note records why.

| Commit | Change |
|---|---|
| `0c6ac14b` | [`check-volume-persistence.sh`](check-volume-persistence.sh) added, with the finished verdict |
| `2fcef1b8` | This note added |

The script's earlier versions, before and during the verdict, and the first
`volumes-setup.sh` were never committed, so they aren't in the history.

## What the lesson shows

The step has two listings and three sentences. The first listing:

```bash
# Mount your code
-v $(pwd):/workspace

# Mount a shared models directory
-v ~/models:/models

# Mount datasets
-v ~/datasets:/data
```

The second shows a training script loading a model from the mounted path:

```python
from transformers import AutoModel

model = AutoModel.from_pretrained("/models/llama-7b")
```

The text says that without mounts, model downloads vanish when the
container stops, and that with them, the container can be rebuilt as often
as needed without downloading again.

## Why there is nothing to run

The three `-v` lines aren't commands. Each one is an option to add to a
`docker run` command, like the ones in step 4. I first copied them into a
script, `volumes-setup.sh`, as I did with the commands in earlier steps.
Bash then reads `-v` as the name of a program. A script with the same
safety options and one such line stops at once:

```text
v.sh: line 3: -v: command not found
```

It exits with 127, the code for a command that wasn't found, and `set -e`
ends the script there. I deleted `volumes-setup.sh` before it was
committed.

The Python listing can't be run as is either. It loads a model from
`/models/llama-7b`, so a model must first be downloaded into `~/models/llama-7b`
on the host. The lesson gives its size as 14 GB, and Meta's Llama models
require accepting a licence on Hugging Face before the download. It shows
the pattern of loading from a mount, not a step to repeat.

## What the step is for

The step teaches three ideas:

1. **A container's own files are lost with it.** A file written inside a
   container, anywhere but a mount, is deleted when the container is
   removed. With `--rm`, that happens every time it exits.
2. **A mount keeps data on the host.** `-v host_path:container_path` shows a
   host folder inside the container. Files written there stay after the
   container is gone, and rebuilding the image doesn't touch them. For AI
   work, a model of several GB is then downloaded once, not once per
   container or per rebuild.
3. **One host folder for each kind of data:**

   | Option | Host folder | Holds |
   |---|---|---|
   | `-v $(pwd):/workspace` | the current folder | the code being worked on |
   | `-v ~/models:/models` | `~/models` | downloaded model weights |
   | `-v ~/datasets:/data` | `~/datasets` | datasets |

## What step 4 already did

The step 4 test scripts already use the first two mounts, and they handle
three things the lesson's listing leaves out:

- **Quoting.** They write `"$(pwd)"`, so a path with spaces works. The
  lesson's unquoted `$(pwd)` splits at a space.
- **A missing folder.** Docker creates a missing host folder as root. The
  scripts make `~/models` first, so it belongs to the user, and give it back
  if root owns it.
- **The GPU.** They leave out `--gpus all` on a host that can't use it.

Where those two mounts live on this machine, and why Docker kept no volumes
of its own, is in the step 4 note:
[Where the mounts live on this machine](../04/ai-dev-image-scripts.md#where-the-mounts-live-on-this-machine).

Only `-v ~/datasets:/data` is new in step 5. Nothing in this lesson uses a
dataset yet, so I didn't add it. A script that adds it would need the same
guard as `~/models`, so that `~/datasets` isn't created by Docker as root.

## Terms the lesson blurs

- **Bind mount.** `-v /host/path:/container/path`, with a path on the left,
  shows a host folder to the container. This is what the lesson's listing
  uses, though the step calls it a volume mount. The data is an ordinary
  folder, visible in a file manager.
- **Named volume.** `-v models:/models`, with a name and no slash, is
  storage that Docker manages under `/var/lib/docker/volumes`. It is listed
  by `docker volume ls`, outlives `--rm`, and is removed with
  `docker volume rm`. Only root can read it on the host.
- **Anonymous volume.** Both step 4 Dockerfiles declare
  `VOLUME ["/workspace", "/models"]`. A run that doesn't mount those paths
  gets an unnamed volume for each, and `--rm` deletes them when the
  container exits. So the `VOLUME` line keeps no data by itself; only `-v`
  does.

For models and datasets that should be easy to see and manage on the host,
bind mounts are the usual choice, which is why the lesson uses them.

## Checking the claim: check-volume-persistence.sh

The step's main claim can be shown without a model download.
[`check-volume-persistence.sh`](check-volume-persistence.sh) writes a file
to a mounted folder and one to an unmounted folder, removes the container,
and looks for both from a new one.

### What the script does

1. **Checks before anything runs.** It stops with exit 1 if Docker isn't
   installed or the `ai-dev` image from step 4 doesn't exist, as the step 4
   test scripts do. Docker commands go through the same `as_docker`
   function, which falls back to `sg docker` when the group isn't active.
2. **A new, empty host folder.** `mktemp -d` makes a folder such as
   `/tmp/volume-check.XXXXXX` for the mount. The test never touches
   `~/models` or `~/datasets`, and a file left by an earlier run can't make
   it pass. A `cleanup` function, which `_output.sh` calls when the script
   exits, even after an error, deletes that folder.
3. **A new marker each run.** The text written to both files is
   `run-<seconds since 1970>-<random number>`, so a match proves the file
   came from this run.
4. **Container 1** writes the marker to `/data/mounted.txt`, on the mount,
   and to `/tmp/unmounted.txt`, inside the container only. It exits, and
   `--rm` removes it.
5. **Container 2** is a new container from the same image, with the same
   mount. One run reads `/data/mounted.txt`, and another checks whether
   `/tmp/unmounted.txt` exists. Each of these is a new container too, so
   neither can see the first one's `/tmp`.
6. **The host's view.** The script reads the mounted file straight from the
   host folder, without Docker.
7. **The verdict.** The claim holds only if three checks pass:

   | Check | Proves |
   |---|---|
   | Container 2 read this run's marker from `/data/mounted.txt` | The mounted file outlived container 1 |
   | `/tmp/unmounted.txt` was gone | A file outside the mount didn't |
   | The host folder holds this run's marker | The data was on the host, not somewhere in Docker |

   Each check compares with the marker, not just whether a file exists, so
   a stale file can't pass. Each failed check adds its own reason, and all
   of them are printed before "Volume persistence check failed." and
   `exit 1`. A pass prints "Volume persistence check passed." and exits 0.

The containers run with `--user "$(id -u):$(id -g)"`, not as root. The file
they leave in the host folder then belongs to the user, and `cleanup` can
delete it without `sudo`. A root container would leave a root-owned
`mounted.txt` that `rm` couldn't remove.

### How the verdict came about

The first version stopped at a `TODO` comment where the verdict belonged,
and I wrote it. My version was one `if` that required all three matches:

```bash
if [[ "$mounted" == "$marker" && "$unmounted_left" == "no" && "$host_copy" == "$marker" ]]; then
```

It decided correctly in every case below, and three things were tidied
afterwards. The label `Verdict: $marker` read as if the marker were the
verdict, so it became `Checking against this run's marker: $marker`. The
single `if` couldn't say which part failed, so it became three checks that
each add a reason. And a `Summary:` line after the `if` never printed on a
failure, the one time it would help, while on a pass it repeated the three
lines above it, so it was removed.

### How the verdict was tested

Two real runs, from copies of the script, and the verdict on its own with
chosen values:

| Test | Printed | Exit |
|---|---|---|
| Real run, as written | passed | 0 |
| Real run, with `/data` as a `tmpfs` that dies with its container instead of the host folder | the container and host reasons, then failed | 1 |
| Verdict only: everything right | passed | 0 |
| Verdict only: the unmounted file survived | "/tmp/unmounted.txt outlived container 1", then failed | 1 |
| Verdict only: a stale file with another marker | the container and host reasons, then failed | 1 |
| Verdict only: the host's copy differs | the host reason, then failed | 1 |
| Verdict only: everything wrong | all three reasons, then failed | 1 |

The `tmpfs` run is the one that matters most. It changes the one thing the
claim depends on, a mount backed by the host, and the check fails as it
should. A test that has never been seen to fail could be one that can't.
No container, volume or temporary folder was left after any run.

### The runs in output.out

`output.out` is ignored by git. It holds four runs from 2026-12-12, one for
each stage of the verdict:

| Time | Version | Result |
|---|---|---|
| 18:11:38 | No verdict yet | Facts only; exit 0 whatever was found |
| 18:20:32 | My first verdict, with an extra "completed" line I removed later | passed |
| 18:21:36 | My verdict, with the `Verdict:` and `Summary:` lines | passed |
| 18:31:58 | The tidied verdict | passed |

All four found the same thing: the mounted file came back with that run's
marker, and the unmounted one was gone. The newest run, shown here without
its colour codes:

```text
===== 2026-12-12 18:31:58  check-volume-persistence =====
 Docker found: Docker version 29.10.2, build 57d3ebd
 Image found: ai-dev
 Host folder for the mount: /tmp/volume-check.e6eG2B
 Container 1 writes run-1797125518-1131 to /data/mounted.txt and /tmp/unmounted.txt
 Container 2 read from /data/mounted.txt: run-1797125518-1131
 Container 2 found /tmp/unmounted.txt: no
 The host read from /tmp/volume-check.e6eG2B/mounted.txt: run-1797125518-1131
 Checking against this run's marker: run-1797125518-1131
 Volume persistence check passed.
 End of volume persistence check.
```

| Line | What it means |
|---|---|
| Docker found, Image found | Both checks passed, so the test could run |
| Host folder for the mount | The temporary folder mounted at `/data`. `cleanup` deleted it when the script ended, so the path no longer exists. |
| Container 1 writes `run-1797125518-1131` | This run's marker, written to both files. The first number is the time from `date +%s`. |
| Container 2 read ... `run-1797125518-1131` | A new container read the same marker from the mount: the mounted file outlived container 1 |
| Container 2 found `/tmp/unmounted.txt`: no | The file outside the mount was gone with container 1 |
| The host read ... `run-1797125518-1131` | The same marker is in the host folder: the data was on the host |
| Checking against this run's marker | The verdict starts, comparing all three readings with the marker |
| Volume persistence check passed. | All three checks held, so the script exits 0 |

So step 5's claim holds on this machine: a file in a mount outlives the
container, and a file anywhere else doesn't.

## What I learned

- **Not every code block in a lesson is a command.** The `-v` lines are
  options, shown out of context. Copying them into a script gave a script
  that couldn't run.
- **Some steps explain instead of build.** Step 3 compared base images and
  step 5 explains mounts. Both inform the scripts of the steps around them.
- **A claim can be tested small.** Two containers and a text file show
  what a 14 GB model download would, in seconds, and a new random marker
  each run makes a stale file unable to fake the result.
- **A test should be seen to fail.** Swapping the host folder for a `tmpfs`
  made the check fail for the right reasons, which shows its pass means
  something. Listing every failed check, not only the first, shows the shape
  of a failure: an empty container read and an empty host folder together
  point at the mount.
- **The lesson's listing isn't safe as written.** Unquoted `$(pwd)` and a
  missing `~/models` or `~/datasets` folder both cause problems on Linux,
  which the step 4 scripts already avoid.
