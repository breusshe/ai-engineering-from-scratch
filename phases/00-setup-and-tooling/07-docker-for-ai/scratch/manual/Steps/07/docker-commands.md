# Everyday Docker commands, run on this machine

Build It step 7 of lesson 00-07 (Docker for AI),
[`docs/en.md`](../../../../docs/en.md), lists six Docker commands for AI
work: list containers, list images, reclaim disk space, check the GPU, copy
a file out, and follow a log. I typed them into a script and ran it here.
As written, the script couldn't run on this machine, and one command could
have deleted about 10 GB without warning. This note records what changed
and why.

| File | What it does |
|---|---|
| [`docker-commands.sh`](docker-commands.sh) | The six commands, fitted to this machine |
| [`clean-output-file.out`](clean-output-file.out) | A copy of `output.out` with five runs, the Jupyter token scrubbed |

| Commit | Change |
|---|---|
| `fcb50c23` | The lesson's commands, as typed |
| `0032b1a3` | The script fitted to this machine |
| `ec009cf3` | `info_heading` called directly for the picked container |
| `bcaec6f4` | `info_heading` for the other two status lines |
| `f85cc8ac` | The scrubbed run log |
| `ef88a24f` | This note |

Several versions of the script, described below, were never committed, so
they aren't in the history.

## The lesson's commands

I typed them under the usual safety options, `set -euo pipefail`:

```bash
# List running containers
docker ps

# List all images and their sizes
docker images

# Remove unused images (reclaim disk space)
docker system prune -a

# Check GPU usage inside a running container
docker exec -it <container_id> nvidia-smi

# Copy a file from container to host
docker cp <container_id>:/workspace/results.csv ./results.csv

# View container logs
docker logs -f <container_id>
```

## What wouldn't work here

When I checked, no container was running, and the machine held three
images: `06-ai-dev` (3.31 GB), `ai-dev` (3.26 GB) and
`qdrant/qdrant:v1.12.5` (278 MB), plus 5.97 GB of build cache. Neither the
host nor any of the images has `nvidia-smi`.

| Command | Problem on this machine |
|---|---|
| All of them | No `as_docker`, so they fail until step 1's docker group is active in the session; no logging to `output.out` |
| `docker system prune -a` | Deletes every image no container uses. With the stack down, that is all three, plus the build cache. Docker asks y/N first, with no word about what that costs |
| `<container_id>` | Placeholder notation, not shell syntax. Bash reads `<container_id` as "take input from the file `container_id`" |
| `docker exec -it … nvidia-smi` | No container has `nvidia-smi`, and `-it` needs a terminal |
| `docker cp …:/workspace/results.csv` | Nothing writes `results.csv` |
| `docker logs -f` | `-f` follows the log and never ends on its own |

`set -e` makes the first failure the last thing the script does, so on this
machine it would have stopped long before the end.

## The script now

### Logging and as_docker

The script loads `_output.sh`, like the other step scripts, so everything,
stdout and stderr, also goes to `output.out` in this folder. Every `docker`
call goes through `as_docker`, which falls back to `sg docker -c` while the
docker group isn't active yet. The script also prints a `heading` before
each of the lesson's six sections, so the log shows where each one starts.

### Choosing a container

The lesson writes `<container_id>` three times. The script picks one
running container at random, once, and uses it for all three commands:

```bash
pick_container() {
  local container_id

  container_id="$(as_docker docker ps -q | shuf -n 1)"
  if [ -z "$container_id" ]; then
    info_heading "No running containers found. Start the step 6 stack first." >&2
    exit 1
  fi
  echo "$container_id"
  info_heading "Picked container: $container_id" >&2
}
```

`docker ps -q` lists running containers only, because `exec` can't use a
stopped one. `shuf -n 1` picks one line at random. Picking once, into
`container_id`, keeps all three commands on the same container; calling
the function in each place could pick a different one each time.

The function went through a few versions before it worked:

| Version | Problem |
|---|---|
| An extra `fi` | `bash -n` failed: `syntax error near unexpected token 'fi'` |
| Tested `$container_id` before setting it | Under `set -u`, "unbound variable"; the variable outside is set only after the function returns |
| `echo "container_id: $container_id"` | The label went into the variable: `[container_id: 3f2a9c1b7d4e]` with a stand-in |
| `echo "No running containers found."` | Went into the variable too, which was thrown away when `exit 1` ended the subshell, so the script stopped without a word |

The rule behind the last two: a function called inside `$(...)` returns
whatever it prints to stdout. The ID is the only thing that belongs there.
Messages for the reader go to stderr, `>&2`, which still reaches the screen
and, through `_output.sh`, the log.

The `exit 1` works as intended. It ends only the `$(...)` subshell, but the
assignment then fails, and `set -e` ends the script.

### Where the container is picked

The call first sat at the top. With no container running, the script then
stopped before `docker ps`, `docker images` and the prune question, though
none of them needs a container. It now sits after the prune block, so those
three always run, and the script stops only where a container is needed.
Picking after the prune is also safe: prune removes only stopped
containers, so the running one picked afterwards is still there.

### The prune question

`docker system prune -a` can't be undone, so the script says what it
deletes, shows the current sizes with `docker system df`, and asks:

```text
docker system prune -a deletes, with no way to get them back:
  - every stopped container, and anything written inside it
  - every network no container is using
  - every image no container is using, not only dangling ones;
    with the stack down, that is ai-dev, 06-ai-dev and qdrant,
    so each would have to be pulled or rebuilt (PyTorch included)
  - the whole build cache, so the next build starts from scratch
Volumes are kept. Even --volumes removes only anonymous ones, so a named
volume such as Qdrant's 06_qdrant_data survives either way.
What Docker could reclaim now:
```

- **The list matches Docker's own.** Answering `n` to Docker's prompt,
  which deletes nothing, showed the same four items: stopped containers,
  unused networks, unused images, and all build cache.
- **One line was corrected.** The first draft said `--volumes` would delete
  Qdrant's volume. `docker system prune --help` says `--volumes` prunes
  anonymous volumes only, so a named volume such as `06_qdrant_data`
  survives either way.
- **Only `y` or `Y` prunes.** Enter, `n`, `yes`, anything else, or no
  terminal to answer from (`|| answer=""`) skips it, and the script logs
  "Skipped docker system prune -a; nothing was deleted."
- **`-f` after a yes.** Docker would otherwise ask its own y/N question
  again.

### nvidia-smi

`nvidia-smi` is NVIDIA's GPU status tool. A container has it only when the
image includes it, or when the NVIDIA Container Toolkit from step 2 adds it
from a host with an NVIDIA driver, for a container started with `--gpus` or
the compose `deploy` block. Here, none of that applies, so the lesson's
command fails, and `set -e` would end the script there. A throwaway
container from `06-ai-dev` showed the error:

```text
exec: "nvidia-smi": executable file not found in $PATH
```

The script checks first, inside the picked container:

```bash
if as_docker docker exec "$container_id" sh -c 'command -v nvidia-smi' >/dev/null 2>&1; then
  info_heading "nvidia-smi found in container $container_id; showing its GPU usage"
  as_docker docker exec -it "$container_id" nvidia-smi
else
  info_heading "nvidia-smi not found in container $container_id, so GPU usage can't be shown (no NVIDIA GPU on the host, or the container wasn't started with one)"
fi
```

`command -v` says whether `nvidia-smi` is on the container's PATH without
running it. It runs inside the container on purpose: with the toolkit, a
container can have `nvidia-smi` while the host's own PATH doesn't, and the
other way round.

### -it

`-it` stays on the `nvidia-smi` line, as in the lesson. It is two options:
`-i` keeps the container's input open, and `-t` gives it a terminal, so
`nvidia-smi` draws its table the way it does in a shell. `-t` works only
when the script's own input is a terminal. Without one, Docker refuses.
With a throwaway container:

```console
$ docker run -it --rm --entrypoint true qdrant/qdrant:v1.12.5 </dev/null
cannot attach stdin to a TTY-enabled container because stdin is not a terminal
```

The same command with `-i` alone exited 0. So the `nvidia-smi` line would
fail in a script run without a terminal, such as one with its input
redirected. On this machine the line never runs, because the check above
finds no `nvidia-smi`. I left `-it` as the lesson has it.

### docker cp

`docker cp` copies a file or folder out of a container's filesystem; it
works on stopped containers too. The line is commented out, because
`/workspace/results.csv` has to exist in the container first, and nothing
in the lesson writes it. The comment says how to try it: write a
`results.csv` to `/workspace` in the `ai-dev` container, from Jupyter, for
example, then remove the `#`.

I checked the failure with a stopped container, `cp-check`, created from
`06-ai-dev` and never started:

```text
Error response from daemon: Could not find the file /workspace/results.csv in container cp-check
```

That check left something behind. The image declares `/models` and
`/workspace` as volumes, so `docker create` gave `cp-check` two anonymous
volumes, and a plain `docker rm cp-check` removed the container but kept
them, as in step 6. I removed them by ID; `docker rm -v` would have taken
them with the container.

In the step 6 stack, `/workspace` is this step's folder from the host,
mounted, so a file written there is on the host already. `docker cp`
matters for files a container keeps in its own filesystem. The picked
container might also be `qdrant`, which has no `/workspace`; its working
folder is `/qdrant`.

### docker logs -f

`-f` prints the log so far, then waits for new lines and never ends on its
own. It is the script's last command, and the script says how to stop it
first:

```text
 Following the logs of container 8ad381b57c07. Press Ctrl+C to stop; that also ends this script.
```

After Ctrl+C, the script exits with status 130, and `_output.sh` still
writes the rest of the log, because its `EXIT` trap runs on an interrupt
too.

## Testing it

Before the real runs, a copy in a temporary folder ran against a stand-in
`docker`, answering `n` to the prune question:

| Case | Exit | Result |
|---|---|---|
| No container running | 1 | `ps`, `images` and `system df` ran, then "No running containers found" |
| A container, no `nvidia-smi` | 0 | "not found" logged; `nvidia-smi` never run; log followed |
| A container with `nvidia-smi` | 0 | "found", then the GPU table; log followed |
| Prune answered `y` or `Y` | 0 | `docker system prune -a -f` ran |
| Prune answered `n`, Enter, `yes`, or no input | 0 | prune didn't run |

One early stand-in run stopped right after `docker ps`. The fault was in
the stand-in: its `ps` case ended with `[ "$RUNNING" = yes ] && echo …`,
which returns 1 when the test is false, so the fake `docker` itself
"failed" under `set -e`. A trailing `; true` fixed it.

## The runs in clean-output-file.out

`output.out` is ignored by git, so `clean-output-file.out` is a copy. One
thing needed scrubbing: Jupyter's access token. When the picked container
was `ai-dev`, `logs -f` printed Jupyter's startup lines, which include the
token in four URLs. Each value is now `token=<scrubbed>`, in 8 lines; the
other 236 lines are byte for byte as logged. The token works only while
that container runs, and it was only ever in the local `output.out`.

The file holds five runs from 2026-12-13:

| Run | Stack | Container picked | `nvidia-smi` | Log followed |
|---|---|---|---|---|
| 00:21:22 | down | none; the script stopped there | not reached | no |
| 00:22:25 | up | `9df0e6db4c22` (`qdrant`) | not found | Qdrant's startup |
| 00:26:10 | up | `9df0e6db4c22` (`qdrant`) | not found | Qdrant's startup |
| 00:29:21 | up | `8ad381b57c07` (`06-ai-dev`) | not found | Jupyter's startup |
| 00:37:45 | up | `8ad381b57c07` (`06-ai-dev`) | not found | Jupyter's startup |

Every run skipped the prune. What the runs show:

- **The stopping point is right.** At 00:21:22, with no container running,
  the script still listed containers and images, showed the prune warning
  and sizes, then stopped with "No running containers found. Start the step
  6 stack first."
- **What prune would cost depends on the stack.** `docker system df`
  showed:

  | Stack | Images in use | Reclaimable images | Build cache |
  |---|---|---|---|
  | down (00:21:22) | 0 of 3 | 2.939 GB (60%) | 5.97 GB, 1.355 GB reclaimable |
  | up (later runs) | 2 of 3 | 1.307 GB (26%) | 5.97 GB, 1.355 GB reclaimable |

  With the stack up, only step 4's `ai-dev` is unused. `docker images`
  marks the images in use with `U` in its `EXTRA` column, a column this
  version of Docker prints.
- **The random pick works.** Both containers were picked, twice each.
- **`logs -f` shows the whole log, not only new lines.** Each run printed
  the container's startup from the beginning, so the two `qdrant` runs, 4
  minutes apart, show the same lines.
- **The `heading` lines start at 00:29:21.** The first three runs came
  before they were added.
- **Two status lines changed shape.** At 00:21:22 and 00:22:25, "Skipped
  docker system prune -a" has no leading space, and "Picked container" is
  plain. Those lines then went through `echo $(info_heading "…")`, whose
  unquoted `$(...)` re-split the output and dropped `info_heading`'s
  leading space. From 00:26:10 they call `info_heading` directly.
- **The prune question is in the log.** `read -p` writes its prompt to
  stderr, which `_output.sh` logs. The answer typed isn't; "Skipped" on the
  same line shows it.

## What I learned

- **A lesson's placeholder isn't shell syntax.** `<container_id>` is a
  redirect from a file to bash.
- **A command that deletes should say what it deletes first.** `prune -a`
  would have taken every image and the build cache, with Docker's y/N as
  the only warning.
- **Check the documentation, not only the code.** `--help` showed that
  `--volumes` spares named volumes, which my first warning got wrong.
- **A function in `$(...)` returns its stdout.** Messages go to stderr, or
  they end up in the variable.
- **Do what doesn't depend on the missing piece first.** Moving the
  container pick down let three of the six sections run with the stack
  down.
- **Check for a tool before running it under `set -e`.** One missing
  program would otherwise end the whole script.
- **`-t` needs a terminal on both sides.** Docker refuses it when the
  script's own input isn't one.
- **A follow never ends on its own.** `logs -f` has to be last, with a note
  saying how to stop it.
- **Logs from other programs can carry secrets.** The script never prints
  Jupyter's token, but `logs -f` printed what Jupyter wrote.
- **`docker rm` keeps anonymous volumes.** A container from an image that
  declares `VOLUME` leaves them behind unless removed with `-v`.
- **A stand-in can fail for its own reasons.** `[ test ] && command` as a
  last line returns 1 when the test is false.

## Running it

From `07-docker-for-ai/scratch`, with the step 6 stack up:

```bash
bash manual/Steps/06/start-everything.sh
bash manual/Steps/07/docker-commands.sh
bash manual/Steps/06/stop-everything.sh -v
```

The script asks about the prune; Enter skips it. It ends by following one
container's log, so press Ctrl+C to stop. Without the stack, it lists
containers and images, asks about the prune, then stops where a container
is needed.

The third command stops the stack afterwards and, with `-v`, deletes
Qdrant's volume `06_qdrant_data` without asking. Leave out `-v` to be asked,
and to keep the volume.
