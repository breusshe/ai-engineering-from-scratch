# Running ai-dev and Qdrant together with Docker Compose

Build It step 6 of lesson 00-07 (Docker for AI),
[`docs/en.md`](../../../../docs/en.md), runs two containers from one file:
`ai-dev`, the Jupyter image from step 4, and `qdrant`, a vector database. The
lesson says a real RAG application needs both: retrieval-augmented generation
looks up relevant text in a vector database and gives it to a language model
with the question. Step 6 only sets up that infrastructure.

The lesson's compose file didn't work on this machine as written, and the
lesson's Python test failed in Jupyter. This note records what changed and
why.

| File | What it does |
|---|---|
| [`docker-compose.yml`](docker-compose.yml) | The stack: `ai-dev` built from this folder, and `qdrant` |
| [`Dockerfile.cpu`](Dockerfile.cpu) | Step 4's CPU-only Dockerfile, plus `qdrant-client` |
| [`start-everything.sh`](start-everything.sh) | Starts the stack and waits until Qdrant answers |
| [`stop-everything.sh`](stop-everything.sh) | Stops the stack, and asks whether to delete its volumes |
| [`qdrant-test.ipynb`](qdrant-test.ipynb) | The Qdrant test with the temporary fix |
| [`qdrant-test-fixed.ipynb`](qdrant-test-fixed.ipynb) | The same test from the rebuilt image |
| [`clean-output-file.out`](clean-output-file.out) | A copy of `output.out` with 26 runs of the start script and 37 of the stop script |

| Commit | Change |
|---|---|
| `49e5b4c3` | The lesson's compose file, as typed |
| `5bd61f39` | The compose file fitted to a host without a GPU |
| `8dc24be4` | Step 4's test scripts give back root-owned files in `~/models` |
| `03e1ceb0` | `start-everything.sh` added |
| `f0489951` | `qdrant-client` 1.12.0 installed in this step's image |
| `ef57fdb3` | The two Qdrant notebooks added |
| `6135d6bd` | `CYAN_BOLD_UNDERLINE`, `CYAN_BOLD` and `question` in the shared `_colors.sh` |
| `342649a1` | The client pin changed to `~=1.12.0` |
| `3c37e8ec` | `stop-everything.sh` added |
| `d7c27d86` | This note and the first copy of the log |
| `607ff645` | A blank line in `stop-everything.sh` |
| `43b40516` | The stop script's prompt comment names `question` |
| `5699b1ea` | The start script points to `stop-everything.sh` |
| `87bfde82` | The stop script's runs added to this note and the log |
| `e5af6bec` | The stop script's `-v` option |
| `f400182e` | The start script mentions `stop-everything.sh -v` |
| `967f7183` | The `-v` option and the piped runs described in this note |
| `befd7d5a` | The log with the first `-v` runs |
| `22b65be0` | The stop script logs its options, quoted by `printf '%q '` |
| `f81d642a` | The log with the logged-option runs |
| `c20fc1d4` | The option logging and the runs since the first `-v` tests described in this note |

Several versions of the compose file and the start script, described below,
were never committed, so they aren't in the history.

## The compose file

### The lesson's version

I typed the lesson's file into this folder. It is identical to
[`code/docker-compose.yml`](../../../../code/docker-compose.yml):

```yaml
services:
  ai-dev:
    build:
      context: .
      dockerfile: Dockerfile
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: all
              capabilities: [gpu]
    volumes:
      - ../../../:/workspace
      - ~/models:/models
      - ~/datasets:/data
    ports:
      - "8888:8888"
    stdin_open: true
    tty: true
    command: jupyter notebook --ip=0.0.0.0 --port=8888 --no-browser --allow-root

  qdrant:
    image: qdrant/qdrant:v1.12.5
    ports:
      - "6333:6333"
      - "6334:6334"
    volumes:
      - qdrant_data:/qdrant/storage

volumes:
  qdrant_data:
```

### Paths follow the file, not the command

Compose resolves every relative path from the folder that holds the compose
file. The same text means something else in `Steps/06` than in `code/`.
`docker compose config` prints the resolved paths, so I used it after every
change instead of counting `../` by hand:

| Setting | From `code/` (lesson) | From `Steps/06` | Effect |
|---|---|---|---|
| `build.context: .` with `Dockerfile` | `code/`, which has a `Dockerfile` | `Steps/06`, which had none | The build fails |
| `../../../:/workspace` | `phases/` | `07-docker-for-ai/scratch/` | A different folder in Jupyter |
| Project name, from the folder | `code` | `06` | The image becomes `06-ai-dev`, the volume `06_qdrant_data` |

Even in `code/`, `../../../` is `phases/`, not the repository root, so the
lesson's own file probably doesn't mount what it means to.

On this machine the file had two problems that stopped it:

- **No Dockerfile.** `docker compose build --check` reported
  `failed to read dockerfile: open Dockerfile: no such file or directory`.
- **No GPU.** The `deploy` block asks for NVIDIA GPUs. The same request
  through `docker run --gpus all` fails with
  `failed to discover GPU vendor from CDI: no known GPU vendor found`. The
  lesson's "No GPU?" section says to remove the block.

`docker compose --dry-run up -d` printed "Built" and "Started" for
everything, and missed both problems. It neither reads the Dockerfile nor
asks for a GPU. Only the checks that touch the real thing found them.

### How it changed

| Part | Lesson | Then | Now |
|---|---|---|---|
| `deploy` (GPU) | NVIDIA, all GPUs | removed | removed |
| `build.context` | `.` | `../04` | `.` |
| `build.dockerfile` | `Dockerfile` | `Dockerfile.cpu` | `Dockerfile.cpu` |
| `/workspace` | `../../../` | five tries, below | `./` |

The `/workspace` mount went through five versions while I looked for the
right scope. Each was resolved with `docker compose config`:

| Path | Resolves to | What Jupyter shows |
|---|---|---|
| `../../../` (lesson) | `07-docker-for-ai/scratch/` | only `manual/` |
| `../../../../../../` | `phases/` | all twenty phases |
| `../../../../` | `07-docker-for-ai/` | the lesson's files |
| `../` | `Steps/` | every step folder |
| `./` | `Steps/06` | this step only |

The narrowing mattered because `ai-dev` runs as root (see
[Running as root](#running-as-root)). A root container can write, and
delete, anywhere it is mounted, so `./` keeps any root-owned file inside this
step's folder. Step 6 needs nothing more: the Qdrant test writes nothing to
`/workspace`.

`~/models` and `~/datasets` stayed as in the lesson. `~/datasets` didn't
exist, and Compose would have created it owned by root, so the start script
makes it first.

## How the Dockerfile is referenced

`build` has two parts. `context` is the folder sent to Docker for the build,
and `dockerfile` is the file's name inside that folder. Both are resolved
from the compose file's folder.

1. **The lesson's `context: .` and `Dockerfile`** found nothing in
   `Steps/06`.
2. **`context: ../04` and `Dockerfile.cpu`** used step 4's CPU-only file
   without copying it. `build --check` passed.
3. **`context: .` and `Dockerfile.cpu`** use a copy in this folder, made when
   step 6 needed its own package (see
   [The permanent fix](#the-permanent-fix)).

Some effects of `build` instead of `image: ai-dev`:

- **A second image.** The project name is `06`, so Compose tags its build
  `06-ai-dev` rather than reusing step 4's `ai-dev`. I accepted that. Docker
  still held the 3.26 GB build cache from step 4, so the layers that didn't
  change came from the cache.
- **`up -d` doesn't rebuild a changed Dockerfile.** Compose builds only an
  image that doesn't exist. After editing `Dockerfile.cpu`, the rebuild needs
  `docker compose up -d --build` or `docker compose build`.
- **`--check` can mislead.** `docker compose build --check` printed
  `Image 06-ai-dev Built`, but only linted the file; no image appeared.

## The Qdrant errors in Jupyter

The lesson tests the connection from inside the `ai-dev` container:

```python
from qdrant_client import QdrantClient

client = QdrantClient(host="qdrant", port=6333)
print(client.get_collections())
```

### The first error: no module

```text
ModuleNotFoundError: No module named 'qdrant_client'
```

None of the Dockerfiles installs the client: not the lesson's
`code/Dockerfile`, and not step 4's `Dockerfile.cpu` or `Dockerfile.cuda`.
Both images, `ai-dev` and `06-ai-dev`, gave the same error. The package is
`qdrant-client` to pip and `qdrant_client` to Python.

The connection itself worked. From the host, `curl localhost:6333/readyz`
answered `all shards are ready`. From inside `06-ai-dev-1`, the service name
`qdrant` resolved, and a request with `requests`, already in the image as a
dependency of `transformers`, returned
`{'result': {'collections': []}, 'status': 'ok', ...}`. That is the check
Exercise 2 asks for, made with Python instead of `curl`.

### The second error: versions too far apart

A plain `%pip install qdrant-client` fixed the import, and the call worked,
but with a warning:

```text
UserWarning: Qdrant client version 1.20.1 is incompatible with server version 1.12.5. Major versions should match and minor version difference must not exceed 1. Set check_compatibility=False to skip version check.
```

pip installed the newest client, 1.20.1, while the compose file pins the
server at `qdrant/qdrant:v1.12.5`. The client allows a minor version
difference of at most 1, and 20 − 12 is 8. A newer client can send requests
an older server doesn't understand. I didn't use `check_compatibility=False`,
because it hides the warning and keeps the mismatch, and I didn't upgrade the
server, because that changes the lesson's pinned version.

### The immediate fix

In a notebook cell:

```python
%pip install "qdrant-client~=1.12.0"
```

`~=1.12.0` takes the newest 1.12 release, 1.12.2 at the time. After it, the
kernel has to be restarted (Kernel → Restart Kernel). pip replaces the files,
but a running Python keeps the module it already imported, so without the
restart the import still uses 1.20.1.

[`qdrant-test.ipynb`](qdrant-test.ipynb) records this fix: the install, then
the call, which printed `collections=[]`.

This fix lives only in the running container. `docker compose down`, or
anything else that recreates `ai-dev`, loses it.

### The permanent fix

The image itself has to include the client:

1. **A copy of the Dockerfile for this step.** I copied
   `../04/Dockerfile.cpu` here, so step 4's file, and the `ai-dev` image its
   `build.sh` makes, stay as step 4's note describes them.
2. **The pinned client** goes at the end of the last `pip install`, so a
   rebuild redoes only that layer, not the 178 MB PyTorch download.
   `safetensors` needs a `\` now that it isn't the last line:

   ```dockerfile
       accelerate \
       safetensors \
       qdrant-client~=1.12.0
   ```

3. **The compose file** builds from this folder: `context: .` with
   `dockerfile: Dockerfile.cpu`.
4. **A rebuild**, from this folder: `docker compose up -d --build`. Compose
   replaces the `ai-dev` container and leaves Qdrant and its volume alone.
   The notebook's kernel has to be restarted afterwards, because it ran in
   the old container.

Before choosing 1.12.0, I checked that it exists for Python 3.8 and newer,
and that its requirements fit the image: `numpy>=1.26` (the image has
2.5.4), `urllib3<3` (2.8.0), `pydantic>=1.10.8` (2.14.4) and `httpx>=0.20`
(0.29.0).

The first version of the copy, in commit `f0489951`, used `==1.12.0`, which
freezes the exact version, so every rebuild gets the same client. I then
changed it to `~=1.12.0`, as in the immediate fix, so a rebuild takes 1.12
bug-fix releases but never 1.13. Both stay within one minor version of the
server.

[`qdrant-test-fixed.ipynb`](qdrant-test-fixed.ipynb) shows the result: the
same call, with no install step, printing `collections=[]`.

The copy's header comment says it is step 6's copy of step 4's file and why
step 4's file was left alone. A comment above the last `pip install` explains
the pin and why the package goes last.

## start-everything.sh

### The first version

```bash
cd phases/00-setup-and-tooling/07-docker-for-ai/code
docker compose up -d
```

These are the lesson's two commands, under the usual safety options. They
had two problems that would stop it here:

- **It used the lesson's compose file.** `docker compose` reads
  `docker-compose.yml` from the current folder, so the `cd` into `code/`
  chose the lesson's file, with its CUDA Dockerfile and GPU block, and never
  read this step's.
- **The `cd` works from the repository root only.** From `scratch/`, where
  the other step scripts are run, there is no `phases/...` below, so `cd`
  fails and `set -e` ends the script.

It also had no logging, no `sg` fallback, no Docker check, and didn't create
`~/datasets`.

### The script now

1. **Logging and `cd "$(dirname "$0")"`**, as in steps 4 and 5. The `cd` now
   picks this step's compose file on purpose, which a comment says.
2. **Checks** for Docker and for the Compose plugin from step 1.
   `docker compose version` doesn't contact the daemon, so it needs no `sg`.
3. **The folder guard**, as a function, `ensure_own_folder`, for both
   `~/models` and `~/datasets`. It logs `~/` names, not the full home path.
4. **`docker compose up -d`** and **`docker compose ps`**, through
   `as_docker`.
5. **A wait for Qdrant**, described next.
6. **How to get Jupyter's URL and how to stop the stack.** With `-d`,
   Jupyter's output, with its token, goes to the container's log
   (`docker compose logs ai-dev`), so the token never reaches `output.out`.

### Waiting for Qdrant

`up -d` returns once the containers have started, before Qdrant answers. My
first loop waited for the container:

```bash
while ! as_docker docker compose ps qdrant | grep -q "running"; do
  info_heading "Waiting for Qdrant to be ready..."
  sleep 1
done
```

It would never have ended. A test project showed that `docker compose ps`
prints `Up Less than a second` in its `STATUS` column, never "running"; the
word is only in the `State` field (`--format '{{.State}}'`). And a running
container still isn't a Qdrant that answers. The loop also had no limit.

The loop now asks Qdrant itself, at its `/readyz` address, which answers only
once Qdrant is ready:

```bash
max_tries=60
until curl -fsS --max-time 2 -o /dev/null http://localhost:6333/readyz 2>/dev/null; do
  tries=$((tries + 1))
  if [ "$tries" -ge "$max_tries" ]; then
    info_heading "Qdrant didn't answer within $max_tries seconds. See: docker compose logs qdrant"
    exit 1
  fi
  sleep 1
done
```

- `curl -f` fails until Qdrant answers with success.
- I first set 30 tries, then raised it to 60. The first edit changed the
  number in the check but not in the comment or the message, which still
  said 30, so the limit is now one variable, `max_tries`, used by all three.
- `--max-time 2` keeps one try that hangs from stretching the wait.
- There is one log line before the wait and one after, which gives the
  number of retries, instead of a line every second.

With stand-ins for `curl` and `sleep`, a Qdrant that answered on the first
try gave "after 0 retries", one on the 45th gave "after 44 retries", and one
that never answered gave the failure message after 60 tries, with exit 1.
`/readyz` itself was confirmed against the running stack:
`all shards are ready`.

### The folder guard and files inside the folder

Step 4's guard only checked the folder's own owner. A container running as
root leaves root-owned files inside a folder the user still owns, so the
guard missed them. It now uses `find` to look for anything, the folder
included, whose owner or group isn't the user's, and then runs
`sudo chown -R`. I changed it in both step 4 test scripts and in this
script's function.

A container made real root-owned files to test it, and a stand-in `sudo`
showed the command it would run:

| Case | Result |
|---|---|
| Everything the user's | Found, nothing changed |
| Folder the user's, one root-owned file inside | `chown -R 1000:1000 ~/models` |
| A root-owned subfolder the user can't enter | `chown -R 1000:1000 ~/models` |
| Folder owned by root | `chown -R 1000:1000 ~/models` |

`find` can't look inside the locked subfolder, but it doesn't need to: the
subfolder itself fails the owner test, and `chown -R`, run as root, fixes
everything beneath it.

## stop-everything.sh

`docker compose down` removes the containers and the network.
`docker compose down -v` also deletes the volumes, and with them everything
Qdrant has stored. The stop script asks before deleting them, unless it is
run with `-v`:

```bash
bash manual/Steps/06/stop-everything.sh       # asks
bash manual/Steps/06/stop-everything.sh -v    # deletes the volumes without asking
```

### How it is built

It follows `start-everything.sh`: the same safety options, logging,
`cd "$(dirname "$0")"` and `as_docker`. Then it does five things.

1. **Checks its options,** before Docker is touched (see
   [The -v option](#the--v-option)).
2. **Checks for Docker and the Compose plugin.**
3. **Shows what is there.** The project name comes from
   `docker compose config`, which prints `name: "06"`; `tr -d '"'` removes
   the quotes. `docker compose ps -a` lists the containers, stopped ones
   included. The volumes are found by the label Compose puts on every volume
   it creates, `com.docker.compose.project=06`, so no other project's volume
   is ever counted.
4. **Asks, unless `-v` was given.** `down_args` starts as an empty array,
   and only a `y` or `Y` answer sets it to `(-v)`:

   ```bash
   if [ "$ask" = yes ]; then
     read -r -p "$(question "Do you want to delete the volumes? (y/n):") " choice || choice=""
     if [[ "$choice" =~ ^[Yy]$ ]]; then
       down_args=(-v)
     fi
   else
     info_heading "-v given, so the volumes are deleted without asking"
   fi
   ```

   - Enter, `n`, `yes`, or anything else keeps the volumes, so a stray key
     can't delete them.
   - With no input to read (no terminal, or `</dev/null`), `read` fails, and
     `set -e` would end the script. `|| choice=""` turns that into an empty
     answer, which keeps the volumes.
   - `"${down_args[@]}"` with an empty array adds no argument at all, so one
     `docker compose down "${down_args[@]}"` line serves both answers.
5. **Stops the stack and confirms the result.** After `down`, it counts the containers left in
   the project and lists the volumes left, or `none`.

### The prompt's colour

The prompt went through four versions, and the log shows each one:

| Version | How the prompt was written | Looks like |
|---|---|---|
| 1 | `read -p "Do you want ..."` | plain text |
| 2 | `$(heading "...")` | bold, underlined cyan, between `***` |
| 3 | `$(question "...")`, with `question` using the underlined cyan | bold, underlined cyan |
| 4 | `$(question "...")`, with `question` using `CYAN_BOLD` | bold cyan |

`$(...)` drops the newline that `heading` and `question` end with, so the
answer is typed on the same line as the question. For version 4, the shared
[`_colors.sh`](../../../../../../../scratch/_colors.sh) got two named cyans,
`CYAN_BOLD_UNDERLINE` for `heading` and `CYAN_BOLD` for `question`, in place
of the single `CYAN`. The step scripts run with `set -u`, so a script that
still used a removed name would stop with "unbound variable" instead of
printing without colour. A search of the repository found no other users.

### Answering without a terminal

`read -p` prints its prompt only when its input is a terminal. With the
answer piped in, the question doesn't appear at all, but the answer is still
read. From `07-docker-for-ai/scratch`, either of these deletes the volumes:

```bash
echo y | bash manual/Steps/06/stop-everything.sh
bash manual/Steps/06/stop-everything.sh <<< y
```

A piped `-v` doesn't work: the answer is compared with `^[Yy]$`, so `-v` is
just a wrong answer, and the volumes are kept. `-v` belongs on the command
line, described next.

With no input at all, such as `</dev/null`, `read` fails, `|| choice=""`
makes the answer empty, and the volumes are kept.

### The -v option

An answer and an option reach the script by different routes. An answer
comes on stdin, where `read` takes it; an option is in `$1` from the start.
The first version of the script took no options, so `-v` could only be given
as a piped answer, which kept the volumes. The option was added after that:

```bash
down_args=()
ask=yes
if [ "$#" -eq 1 ] && [ "$1" = "-v" ]; then
  down_args=(-v)
  ask=no
  info_heading "Option passed: $1"
elif [ "$#" -gt 0 ]; then
  info_heading "Usage: $(basename "$0") [-v]  (-v deletes the volumes without asking). Nothing was stopped."
  info_heading "Option passed: $(printf '%q ' "$@")"
  exit 1
fi
```

- **`-v` alone** sets `down_args` and skips the question. The log then says
  `-v given, so the volumes are deleted without asking`, so the choice is
  recorded even though nothing was typed.
- **Anything else is refused,** with exit 1, before any `docker` command
  runs. A typo such as `--volumes` that was quietly ignored would fall back
  to asking, or to keeping the volumes, while the person who typed it
  believes they asked for a delete.
- **`$#` is checked before `$1`.** With no arguments, `$1` isn't set, and
  `set -u` would stop the script on it. `&&` makes sure `$1` is read only
  when there is one.
- **The checks run before the Docker checks,** so a bad option fails the
  same way whether or not Docker is there.
- **What was passed is logged,** with `Option passed:`. The first refused
  runs logged only the usage line, so the log couldn't say what had been
  typed. The refused branch took three tries:

  | Version | Line | `-v ""` logs as |
  |---|---|---|
  | 1 | `"Option passed: $*"` | `-v` |
  | 2 | `"Option passed: '%q '"` | `'%q '` |
  | 3 | `"Option passed: $(printf '%q ' "$@")"` | `-v ''` |

  `$*` joins the arguments with spaces, so it can't show an empty argument
  or a space inside one: `-v ""` and `"-v "` both print as `-v`. In version
  2, `%q` sat inside a double-quoted string, where it is just text; only
  `printf` reads it as a format, so `printf` has to run, inside `$(...)`.
  `"$@"` hands it each argument separately, and `%q` quotes each one the
  way it would have to be typed: `-v ''` for an empty argument, `-v\ ` for
  a trailing space. The `-v` branch keeps `$1`, because it runs only when
  the one argument is exactly `-v`.

### Testing it

A copy in a temporary folder ran against a stand-in `docker`, so the real
stack was never stopped:

| Case | Result |
|---|---|
| Answer `y` or `Y` | `down -v`; volumes left: none |
| Answer `n`, Enter, or `yes` | `down`; `06_qdrant_data` kept |
| No input (`</dev/null`) | volumes kept, exit 0 |
| A second run on a stopped stack | exit 0 |
| No Compose plugin | exit 1, nothing stopped |

After the option was added, the stand-in also logged every `docker` call:

| Command | Exit | Volume | `docker` calls |
|---|---|---|---|
| `-v`, stdin closed | 0 | deleted | 15 |
| `-v`, stdin `n` | 0 | deleted; nothing is read | 15 |
| No option, `n` | 0 | kept | 15 |
| No option, `y` | 0 | deleted | 15 |
| No option, no input | 0 | kept | 15 |
| `--volumes` | 1 | kept | 0 |
| `-v -v` | 1 | kept | 0 |
| `""` (an empty argument) | 1 | kept | 0 |

Against the real Docker, read-only, `docker compose config` gave
`name: "06"`, and the label filter found `06_qdrant_data`.

## Running as root

`ai-dev` runs as root because the image sets no user:
`docker image inspect -f '{{.Config.User}}' ai-dev` is empty. Building an
image needs root, to install packages, and no `USER` line follows. That's a
default, not a requirement.

This step shows the cost. Jupyter, running as root, wrote
`qdrant-test.ipynb`, `qdrant-test-fixed.ipynb` and `.ipynb_checkpoints/` as
root. When I deleted two `Untitled` notebooks in Jupyter, it moved them to a
`.Trash-0/` folder (`0` is root's user ID), which git and I couldn't open.
It held nothing needed, and I removed it.

### Running as the user instead

I tested `ai-dev` with `--user 1000:1000`, the user's IDs:

| Test | Result |
|---|---|
| `id` | `uid=1000 gid=1000`, so files written through mounts belong to the user |
| `$HOME` | `/`, and `touch $HOME/x` fails with "Permission denied" |
| `import torch` | Works, `2.6.0+cpu`; pip installed it in `/usr/local`, which anyone can read |
| Jupyter, default `HOME` | `Permission denied: '/.local'` and tracebacks |
| Jupyter, `HOME=/tmp` | `Jupyter Server 2.21.2 is running at:` |

So two settings on `ai-dev` would do it:

```yaml
    user: "1000:1000"
    environment:
      - HOME=/tmp
```

`user:` takes a name too, but only a name in the image's own `/etc/passwd`.
My login name failed with
`unable to find user <login>: no matching entries in passwd file`. The image
knows only the Debian system accounts, such as `root:0`, `daemon:1`,
`www-data:33` and `nobody:65534`. What counts for files is the number: the
kernel stores files by user and group ID, and the host shows UID 1000 as my
account whatever the container calls it.

To avoid writing `1000:1000` into the file, Compose can take the IDs from
variables that the start script exports. I tested this form:

```yaml
    user: "${HOST_UID:?run start-everything.sh}:${HOST_GID:?run start-everything.sh}"
```

```bash
export HOST_UID="$(id -u)" HOST_GID="$(id -g)"
```

With the variables set, `docker compose config` resolves it to
`user: 1000:1000`. Without them, Compose stops with
`required variable HOST_UID is missing a value: run start-everything.sh`
instead of quietly running as root. `${UID}` alone wouldn't work: bash sets
`UID` but doesn't export it, and doesn't set `GID` at all.

The other way is to create the user in the Dockerfile, with `useradd` and a
`USER` line. A name would then work in `user:`, and the image would have a
real home folder, but the image would be built for one user ID and would
hold the login name.

I decided not to make either change for this step, and to record the
reasoning here instead. Two cautions stay true either way. Inside the image,
`HOME=/tmp` keeps Jupyter's settings only as long as the container. And
being in the `docker` group is close to being root on the host, so `user:`
protects files from mistakes, not from someone who sets out to misuse it.

## Volumes

- **`qdrant_data` is a named volume,** the third kind of storage from the
  step 5 note. Docker keeps it under `/var/lib/docker/volumes`, and it
  survives `docker compose down`. `docker compose down -v` deletes it, and
  every vector in it.
- **`down` keeps anonymous volumes too.** A throwaway project I used for the
  `docker compose ps` test ran the `ai-dev` image without mounts, so Docker
  gave its `/workspace` and `/models` anonymous volumes, and `down` left both
  behind. I removed them by their IDs. This stack's `ai-dev` mounts both
  paths, so it makes none.

## The runs in clean-output-file.out

`output.out` is ignored by git, so `clean-output-file.out` is a copy. It
needed no scrubbing: the folder guard logs `~/models` and `~/datasets`, not
full paths, and `up -d` keeps Jupyter's token out of the script's output. It
holds 63 runs from 2026-12-12: 26 of `start-everything.sh` and 37 of
`stop-everything.sh`.

### The start runs

| Run | Network `06_default` | Volume `06_qdrant_data` | Qdrant ready |
|---|---|---|---|
| 20:24:53 | created | already there | after 0 retries |
| 20:46:08 | created | created | after 0 retries |
| 20:48:36 | created | created | after 0 retries |
| 20:53:00 | created | created | after 0 retries |
| 21:29:50 | created | already there | after 0 retries |
| 21:45:26 | created | already there | after 0 retries |
| 22:14:56 | created | created | after 0 retries |
| 22:29:43 | created | created | after 0 retries |
| 22:31:22 | created | already there | after 0 retries |
| 22:32:14 | created | created | after 0 retries |
| 22:32:24 | created | created | after 0 retries |
| 22:32:48 | created | created | after 0 retries |
| 22:43:17 | created | created | after 0 retries |
| 22:43:52 | created | created | after 0 retries |
| 22:45:53 | created | created | after 0 retries |
| 22:45:57 | already there | already there | after 0 retries |
| 22:57:53 | created | created | after 0 retries |
| 22:58:15 | created | created | after 0 retries |
| 22:58:35 | already there | already there | after 0 retries |
| 22:59:00 | already there | already there | after 0 retries |
| 23:00:06 | already there | already there | after 0 retries |
| 23:01:17 | created | created | after 0 retries |
| 23:01:35 | created | created | after 0 retries |
| 23:02:24 | created | created | after 0 retries |
| 23:07:59 | created | created | after 0 retries |
| 23:10:16 | already there | already there | after 0 retries |

Each run checked Docker 29.10.2 and Compose v5.8.1, found both folders owned
by the user with everything in them, and listed the containers. Every run
but the five that found the stack already up (22:45:57, 22:58:35, 22:59:00,
23:00:06 and 23:10:16) started both containers:

```text
NAME          IMAGE                   COMMAND                  SERVICE   CREATED        STATUS                  PORTS
06-ai-dev-1   06-ai-dev               "jupyter notebook --…"   ai-dev    1 second ago   Up Less than a second   0.0.0.0:8888->8888/tcp, [::]:8888->8888/tcp
06-qdrant-1   qdrant/qdrant:v1.12.5   "./entrypoint.sh"        qdrant    1 second ago   Up Less than a second   0.0.0.0:6333-6334->6333-6334/tcp, [::]:6333-6334->6333-6334/tcp
```

What the start runs show:

- **Qdrant answered on the first try every time,** so the 60-second wait
  never had to retry.
- **The volume was created again in the 20:46 to 20:53 runs,** so it had been
  deleted in between, which is what `docker compose down -v` does. It was
  empty, so nothing was lost; with indexed data, that would have meant
  embedding everything again.
- **The volume was already there at 21:29, 21:45:26 and 22:31:22,** so the
  stops before them used plain `down`.
- **From 22:14:56 on, every created volume follows a delete.** Each start
  that created it came after a stop that deleted it, at 22:02:06, 22:15:24,
  22:31:59, 22:32:19, 22:32:39, 22:32:55, 22:43:44, 22:44:01, 22:46:56,
  22:57:59, 23:00:23, 23:01:26, 23:02:15 and 23:02:32.
- **A second start leaves a running stack alone.** At 22:45:57, four seconds
  after the run before, the stack was already up. Compose printed only
  `Container 06-ai-dev-1 Running` and `Container 06-qdrant-1 Running`, and
  created, recreated and started nothing; the listing shows both containers
  up 4 seconds, from the earlier run. That checks the script's header claim
  that running it again is safe. The runs at 22:58:35, 22:59:00 and
  23:00:06 did the same, after stops that had refused their options; by
  23:00:06 the containers had been up about a minute. So did 23:10:16,
  after the refused stop at 23:08:10, with the containers up 2 minutes.
- **The last line changed at 22:14:56.** That run is the first after the
  closing message was changed to point to `stop-everything.sh` instead of
  `docker compose down`.
- **No run built an image.** The script calls plain `up -d`, so the rebuild
  with `qdrant-client` happened outside it, between the runs.

### The stop runs

| Run | Containers before | Volume before | Prompt version | Answer | Volume after |
|---|---|---|---|---|---|
| 21:45:03 | 2, up 15 minutes | `06_qdrant_data` | 1 | keep | `06_qdrant_data` |
| 21:45:30 | 2, up 4 seconds | `06_qdrant_data` | 1 | delete | none |
| 21:52:18 | none | none | 2 | delete | none |
| 21:56:18 | none | none | 3 | keep | none |
| 22:01:58 | none | none | 4 | keep | none |
| 22:02:06 | none | none | 4 | delete | none |
| 22:15:17 | 2, up 20 seconds | `06_qdrant_data` | 4 | keep | `06_qdrant_data` |
| 22:15:24 | none | `06_qdrant_data` | 4 | delete | none |
| 22:28:01 | none | none | not shown | keep | none |
| 22:29:48 | 2, up 4 seconds | `06_qdrant_data` | not shown | keep | `06_qdrant_data` |
| 22:31:32 | 2, up 9 seconds | `06_qdrant_data` | not shown | keep | `06_qdrant_data` |
| 22:31:59 | none | `06_qdrant_data` | not shown | delete | none |
| 22:32:19 | 2, up 4 seconds | `06_qdrant_data` | not shown | delete | none |
| 22:32:39 | 2, up 14 seconds | `06_qdrant_data` | not shown | delete | none |
| 22:32:55 | 2, up 6 seconds | `06_qdrant_data` | 4 | delete | none |
| 22:43:35 | not checked | not checked | refused | n/a | unchanged |
| 22:43:44 | 2, up 25 seconds | `06_qdrant_data` | skipped, `-v` | delete | none |
| 22:44:01 | 2, up 8 seconds | `06_qdrant_data` | 4 | delete | none |
| 22:46:42 | not checked | not checked | refused | n/a | unchanged |
| 22:46:56 | 2, up about a minute | `06_qdrant_data` | skipped, `-v` | delete | none |
| 22:57:59 | 2, up 6 seconds | `06_qdrant_data` | skipped, `-v` | delete | none |
| 22:58:20 | not checked | not checked | refused | n/a | unchanged |
| 22:58:38 | not checked | not checked | refused: `-b` | n/a | unchanged |
| 22:59:08 | not checked | not checked | refused: `-v`, as logged | n/a | unchanged |
| 23:00:10 | not checked | not checked | refused: `-v b` | n/a | unchanged |
| 23:00:18 | not checked | not checked | refused: `-v -b` | n/a | unchanged |
| 23:00:23 | 2, up 2 minutes | `06_qdrant_data` | skipped, `-v` | delete | none |
| 23:01:21 | not checked | not checked | refused: `-v -b` | n/a | unchanged |
| 23:01:26 | 2, up 9 seconds | `06_qdrant_data` | skipped, `-v` | delete | none |
| 23:01:41 | 2, up 5 seconds | `06_qdrant_data` | 4 | keep | `06_qdrant_data` |
| 23:02:06 | not checked | not checked | refused: `-y` | n/a | unchanged |
| 23:02:15 | none | `06_qdrant_data` | skipped, `-v` | delete | none |
| 23:02:32 | 2, up 8 seconds | `06_qdrant_data` | 4 | delete | none |
| 23:08:10 | not checked | not checked | refused: logged as `'%q '` | n/a | unchanged |
| 23:10:19 | not checked | not checked | refused: `-v -b` | n/a | unchanged |
| 23:10:28 | 2, up 2 minutes | `06_qdrant_data` | skipped, `-v` | delete | none |
| 23:10:44 | not checked | not checked | refused: `-v ''` | n/a | unchanged |

The prompt version is the one from [The prompt's colour](#the-prompts-colour),
and the log's colour codes tell them apart. "Not shown" marks a run whose
input wasn't a terminal (see
[Answering without a terminal](#answering-without-a-terminal)). "Refused"
and "skipped" are the two outcomes of [The -v option](#the--v-option).

What the stop runs show:

- **The two answers do what they say.** At 21:45:03, `down` removed both
  containers and the network and left `06_qdrant_data`. The start at
  21:45:26 found the volume still there and created only the network. At
  21:45:30, `down -v` printed `Volume 06_qdrant_data Removed`. That is step
  5's claim about named volumes, checked with Compose. The runs at 22:15
  repeated it with the final version of the script.
- **A kept volume can be deleted later.** At 22:15:24 the stack had no
  containers, only the volume kept seven seconds earlier. `down -v` printed
  only `Volume 06_qdrant_data Removed`. So the volume can be deleted after a
  plain `down`, without starting the stack first.
- **The typed answer isn't in the log.** What is typed goes into the script,
  not out of it, so `tee` never sees it. The answer column above comes from
  the line after the question, "keeping" or "deleting". The same reason puts
  that line on the question's line in the log:

  ```text
  Do you want to delete the volumes? (y/n):  Stopping the stack and keeping its volumes
  ```

- **The prompt is in the log when there is a terminal.** `read -p` writes
  its prompt to stderr, and `_output.sh` sends stderr through `tee` with
  stdout.
- **Stopping a stopped stack is harmless.** The runs from 21:52 to 22:02,
  and at 22:28:01, found no containers and no volumes. `down` and `down -v`
  printed nothing and the script ended normally. The script still asked the
  question with nothing to delete.
- **Piped answers work, and the log shows only their result.** The six runs
  from 22:28:01 to 22:32:39 had no question line, so their input wasn't a
  terminal. Three kept the volume, which is what an empty input, `n`, or
  `-v` does, and three deleted it, which only `y` or `Y` does. What was
  piped isn't recorded. The run at 22:32:55 was answered at the terminal
  again, and the question came back.
- **A bad option stops the script before anything else.** The runs at
  22:43:35 and 22:46:42 logged one line each, the usage line, with no
  Docker check before it:

  ```text
   Usage: stop-everything.sh [-v]  (-v deletes the volumes without asking). Nothing was stopped.
  ```

  Those two runs, and the one at 22:58:20, don't say what was typed. From
  22:58:38 on, an `Option passed:` line follows the usage line: `-b`, `-y`,
  `-v b` and `-v -b` were all refused, so a second argument after `-v` is
  refused too.
- **One `-v` was refused.** At 22:59:08 the log says `Option passed: -v`,
  yet the run was refused, which `-v` alone never is. Something else came
  with it that `$*` doesn't show, such as an empty argument (`-v ""`) or a
  space inside quotes (`"-v "`). Both print as `-v` followed by a space, and
  `info_heading` adds a space of its own, so the log can't tell them apart.
- **`printf '%q '` shows what `$*` hid.** At 23:08:10 the line logged the
  text `'%q '` instead of the options, the second version in
  [The -v option](#the--v-option). From 23:10:19 the third version is in
  place, and at 23:10:44 a refused run logged `Option passed: -v ''`: the
  same `-v` and empty argument that 22:59:08 showed only as `-v`.
- **`-v` deletes without asking, and says so.** At 22:43:44 and 22:46:56 the
  log has `-v given, so the volumes are deleted without asking` where the
  question would be, then `down -v` removed both containers, the network and
  the volume. Unlike a piped answer, the choice is in the log. The runs at
  22:57:59, 23:00:23, 23:01:26, 23:02:15 and 23:10:28 did the same. The last
  three, after `Option passed: -v` was added, log that line first. At 23:02:15 the stack
  had no containers, only the volume kept at 23:01:41, and `-v` removed it on
  its own.

## What I learned

- **Compose resolves paths from the file's folder.** Moving the lesson's
  file changed its build, its mount and its project name without changing a
  character. `docker compose config` shows the resolved paths.
- **A dry run can't see what it doesn't touch.** `--dry-run` reported success
  for a build with no Dockerfile and a GPU this machine lacks.
- **Mount only what's needed.** With a root container, the mount is the
  reach of every stray file and every mistake.
- **A lesson snippet may need a package the image doesn't have.** The
  lesson's test imports `qdrant_client`, which nothing installs.
- **Pin both ends of a client and its server.** The compose file pinned
  Qdrant 1.12.5, and an unpinned client drifted to 1.20.1.
- **A notebook fix lasts as long as the container.** `%pip install` is fine
  to try something; the Dockerfile is where a dependency belongs. After
  either, the kernel needs a restart.
- **Wait for the service, not the container.** A running container isn't a
  ready Qdrant, and `/readyz` asks the right question.
- **Formatted output is a poor thing to match.** `docker compose ps` prints
  "Up …", not "running", so the first wait loop could never end.
- **A number typed twice drifts.** The 30 left in the comment and message
  after the limit became 60 is why the script now has `max_tries`.
- **Root in a container is close to root on its mounts.** Notebooks,
  checkpoints and a trash folder all came out root-owned, and the fix,
  should I want it, is `user:` with a writable `HOME`.
- **A log shows what happened between runs.** Nothing in the start script
  deletes volumes, yet the log shows the volume created again three times.
- **Ask before anything that can't be undone, and default to the safe
  answer.** Only `y` deletes the volumes; anything else, or no answer at all,
  keeps them.
- **An option isn't an answer.** Options arrive in `$1` when the script
  starts; answers arrive on stdin when `read` asks. Piping `-v` sent it to
  the wrong place. An option a script doesn't know should stop it, not be
  ignored.
- **Log the exact input when it decides something.** `$*` made a refused
  `-v` look like an accepted one; `printf '%q '` shows every argument as it
  arrived.
- **A log records output, not input.** The stop runs' answers can only be
  read from what the script printed next.
- **A shared file reaches every script.** Renaming a colour in `_colors.sh`
  meant searching the repository first, and `set -u` makes a missed name
  fail loudly.

## Running the stack

From `07-docker-for-ai/scratch`:

```bash
bash manual/Steps/06/start-everything.sh
docker compose -f manual/Steps/06/docker-compose.yml logs ai-dev
docker compose -f manual/Steps/06/docker-compose.yml up -d --build
bash manual/Steps/06/stop-everything.sh
```

| Command | Use |
|---|---|
| `start-everything.sh` | Starts the stack and waits for Qdrant |
| `logs ai-dev` | Shows Jupyter's URL with its token |
| `up -d --build` | Rebuilds `ai-dev` after a change to `Dockerfile.cpu` |
| `stop-everything.sh` | Stops the stack; asks whether to delete `qdrant_data` |
| `stop-everything.sh -v` | Stops the stack and deletes `qdrant_data` without asking |

With `-f`, Compose treats the compose file's folder as the project folder,
so the relative paths and the project name `06` are the same as when the
commands run from `manual/Steps/06`. Both scripts `cd` to their own folder,
so they work from anywhere. Port 8888 can't be shared, so step 4's
`test-jupyter.sh` can't run while the stack is up.
