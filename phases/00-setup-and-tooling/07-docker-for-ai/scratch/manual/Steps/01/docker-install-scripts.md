# Installing Docker: from the first script to the current two

Build It steps 1 and 2 of lesson 00-07 (Docker for AI),
[`docs/en.md`](../../../../docs/en.md), install Docker Engine and the NVIDIA
Container Toolkit. This machine has no NVIDIA GPU, so step 2 doesn't apply,
and the lesson's "No GPU?" section covers that case.

This note compares the first version of the install script with the two
scripts committed in `db910f9a`, and records what changed and why:

| File | What it does |
|---|---|
| [`install-and-configure-docker.sh`](install-and-configure-docker.sh) | Adds Docker's apt repository and installs Docker Engine |
| [`verify-docker.sh`](verify-docker.sh) | Checks the install, sets up the `docker` group, runs `hello-world`, and enables the services at boot |

Before running them, I checked both scripts with `bash -n` and tested their
checks with `sudo` replaced by a stand-in that only prints what it would run.
I then ran each script several times, including after removing a Docker
package on purpose. [The runs in output.out](#the-runs-in-outputout)
summarises the results.

All of this is Build It step 1, so the scripts, the logs and this note live
in `scratch/manual/Steps/01/`. They started in `scratch/manual/`. After the
move, the line that loads `_output.sh` climbs seven folders to the repository
root instead of five.

## Where the commands come from

The lesson's step 1 installs Docker with `curl -fsSL https://get.docker.com | sh`.
I used Docker's apt repository instead, following
[Install Docker Engine on Ubuntu](https://docs.docker.com/engine/install/ubuntu/)
and [Linux post-installation steps](https://docs.docker.com/engine/install/linux-postinstall/).
Docker describes the convenience script as being for testing and
development. It installs without asking, always installs the newest release,
and isn't meant for upgrades.

This machine runs Linux Mint 22.3, not Ubuntu. Docker says Ubuntu
derivatives such as Mint are "not officially supported (though it may
work)". The documented repository file works here unchanged, because it
takes its release name from `${UBUNTU_CODENAME:-$VERSION_CODENAME}`.
Mint 22.3 sets `UBUNTU_CODENAME=noble` (Ubuntu 24.04), so the file gets
`Suites: noble`. Mint's own `VERSION_CODENAME`, `zena`, isn't a release
Docker publishes.

## The first version

The first version was one script that copied the documented commands in
order. It sat in `scratch/manual/`, so its `_output.sh` path has five `../`:

```bash
#!/bin/bash
set -ueo pipefail

# Logging setup for analysis.
. "$(dirname "$0")/../../../../../scratch/_output.sh"
cd "$(dirname "$0")"

# Add Docker's signing key
sudo apt update
sudo apt install ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

# Add Docker repository to APT sources
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
sudo apt update

# Install Docker
sudo apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Verify Docker installation
docker --version
docker-compose --version
#sudo docker run hello-world # test Docker installation done later.  Here for historical reference.
sudo systemctl status docker      # if it isn't running: sudo systemctl start docker

# Add current user to the docker group to avoid using sudo
sudo groupadd docker              # the group may already exist
sudo usermod -aG docker $USER
newgrp docker                     # or log out and back in
docker run hello-world

# Ensure the current user has ownership and permissions for the Docker configuration directory
sudo chown "$USER":"$USER" /home/"$USER"/.docker -R
sudo chmod g+rwx "$HOME/.docker" -R

# Ubuntu services should do this.  Placing here for historical reference.
#sudo systemctl enable docker.service
#sudo systemctl enable containerd.service
```

The install half was right. The verify half would have stopped at the first
of several problems, because `set -e` ends the script when a command fails.

## What changed

### 1. The script was split in two

The install and the checks became separate scripts. The install has to
finish before the checks make sense, and splitting them means either one
can be run again on its own. Both load `_output.sh`, so both add to the
same ignored `manual/Steps/01/output.out`, one run after the other.

### 2. Commands that would have failed

| First version | Problem | Current version |
|---|---|---|
| `docker-compose --version` | The `docker-compose-plugin` package provides `docker compose`, with a space. There is no `docker-compose` command | `docker compose version`. `docker compose --version` was tried first, but it prints help instead of a version; see [section 7](#7-printing-the-compose-version) |
| `sudo groupadd docker` | The `docker-ce` package creates the `docker` group when it installs, so `groupadd` fails with "group 'docker' already exists" | Created only if `getent group docker` finds no group |
| `newgrp docker` | Starts a new interactive shell and waits for `exit`. When it returns, the script carries on in its original shell, which still isn't in the group | Commented out |
| `docker run hello-world` | The script's shell isn't in the `docker` group yet, so Docker refuses with `permission denied` on `/var/run/docker.sock` | `sg docker -c "docker run --rm hello-world"`: `sg` runs one command with the new group |
| `chown` and `chmod` on `~/.docker` | The folder doesn't exist on this machine. Docker's page gives these two lines only as a fix for when `docker` was run with `sudo` before joining the group | Run only if the folder exists |
| `sudo systemctl status docker` | Exits with status 3 if Docker isn't running, which would stop the script | Commented out |

`newgrp` and `docker run hello-world` stay in the file as comments, for
reference.

### 3. Every step can be run again

Each step now checks whether its work is already done. If it is, the script
prints a yellow message and moves on:

| Step | Check |
|---|---|
| Signing key | Does `/etc/apt/keyrings/docker.asc` exist? |
| Repository file | Does `/etc/apt/sources.list.d/docker.sources` exist with exactly the right contents? If it's missing or different, it's rewritten |
| `docker` group | Does `getent group docker` find it? |
| Group membership | Is `$USER` listed in the group in `/etc/group`? |
| `hello-world` | `--rm` deletes the container when it exits, so repeated runs don't leave stopped containers behind |

The membership check reads `/etc/group` rather than the current session's
groups (`id -nG`). So after the first run it reports that you are in the
group, even before you log out and back in.

When everything is already in place, `install-and-configure-docker.sh` runs
no `sudo` command and asks for no password.

### 4. Package installs repair missing dependencies

`dpkg -s` only says whether a package is installed. It says nothing about
the packages that package depends on. The current script checks the whole
dependency tree with one function, `ensure_packages`, used for both
`ca-certificates curl` and the five Docker packages:

```bash
ensure_packages() {
  local plan
  if plan="$(apt-get -s -f install --no-upgrade "$@" 2>/dev/null)"; then
    if ! grep -q '^Inst ' <<<"$plan"; then
      info_heading "Already installed, with all dependencies: $*"
      return
    fi
    info_heading "Missing packages or dependencies for: $*"
    grep '^Inst ' <<<"$plan" | cut -d' ' -f2
  else
    info_heading "apt can't plan the install yet (package lists may be out of date): $*"
  fi
  sudo apt update
  sudo apt install -f --no-upgrade "$@"
}
```

- `apt-get -s` simulates the install. It runs without `sudo` and changes
  nothing. Each `Inst` line in its plan is a package or dependency it would
  install.
- `-f` (`--fix-broken`) makes the plan include a dependency that was removed
  after its package was installed.
- `--no-upgrade` keeps installed packages at their version. A rerun repairs
  the install; it doesn't upgrade Docker.
- On the first run, apt doesn't know `docker-ce` yet, because Docker's
  package lists haven't been downloaded. The simulation exits with status
  100, so the function runs `apt update` and then installs.

`apt update` now runs right before an install, not right after the
repository file is written. So if an earlier run stopped after writing the
file, the next run still refreshes the package lists before installing.

Tested on this machine, with `sudo` replaced by a stand-in:

| Case | Example | Result |
|---|---|---|
| Installed, dependencies complete | `ca-certificates curl` | "Already installed, with all dependencies", with no `sudo` |
| Not installed, with dependencies | `python3-pip` | Lists 12 packages: the 13 apt installed in lesson 00-06, minus `python3-setuptools`, which is still installed |
| Not yet known to apt | `docker-ce` | "apt can't plan the install yet", then `apt update` and `apt install` |

### 5. Boot-time services are checked, not assumed

The first version left `systemctl enable` commented out, because Ubuntu
enables both services when Docker is installed. The current version checks
instead of assuming:

```bash
for service in docker.service containerd.service; do
  if systemctl is-enabled --quiet "$service"; then
    info_heading "$service is already enabled"
  else
    sudo systemctl enable "$service"
  fi
done
```

`systemctl is-enabled --quiet` returns 0 for an enabled service (tested with
`cron.service`) and 4 for one that doesn't exist. It doesn't need `sudo`.

### 6. The colours moved to a shared file

Both scripts first defined their own `YELLOW`, `NC` and an `info` function
for the yellow status messages. Lesson 00-06's `option1.sh` defined the same
colours plus `CYAN`, `heading` and `info_heading`. All of that now lives in
[`scratch/_colors.sh`](../../../../../../../scratch/_colors.sh) at the repository
root, which `_output.sh` loads, so the scripts don't define any colours
themselves. The status messages now use `info_heading`, which prints the
same yellow text with a space on each side.

The first eight runs below happened before this change, so their yellow
lines have no spaces around the text. The last two ran after it.

### 7. Printing the Compose version

The verify script first used `docker compose --version`. With Compose 5.8.1
that prints Compose's full help text, 58 lines, and exits with status 0. So
`set -e` didn't catch it, and the version never appeared in the log. The
script now runs `docker compose version`, without the dashes, which prints
`Docker Compose version v5.8.1`. The run at 12:26:30 shows the fix.

## The runs in output.out

`manual/Steps/01/output.out` (ignored by git) holds ten runs, each under a
`=====` header line with its date, time and script name. All of them ran on
2026-12-11.

[`install-and-verify-docker-output.out`](install-and-verify-docker-output.out)
is a copy of `output.out` with personal details removed, so it is safe to
keep in the repository. The only personal detail in the log was my login
name, in the verify script's group check (lines 309, 455, 542 and 572). All
four lines now read `user is already in the docker group`. The log has no machine name,
home-folder paths, email addresses or keys. Every other line is unchanged, so
the line numbers match `output.out`.

The ten runs:

| Time | Script | What I was testing | Result |
|---|---|---|---|
| 11:34:15 | install | First run | Installed Docker |
| 11:35:24 | install | Run again | Every step already done; no `sudo` |
| 11:35:59 | install | After removing `docker-compose-plugin` | Reinstalled only that package |
| 11:36:45 | verify | First run | All checks passed; `hello-world` downloaded and ran |
| 11:39:04 | verify | Run again | All checks passed; nothing changed |
| 11:40:16 | verify | After removing `docker-compose-plugin` | Stopped at `docker compose`: `unknown command` |
| 11:40:29 | install | Repair | Reinstalled only `docker-compose-plugin` |
| 11:40:43 | verify | After the repair | All checks passed |
| 12:21:25 | verify | After moving the colours to `_colors.sh` | All checks passed; the yellow lines now have a space on each side |
| 12:26:30 | verify | After changing to `docker compose version` | All checks passed; the Compose version printed |

### The first install (11:34:15)

- `ca-certificates` and `curl` were already installed with all their
  dependencies, so that step ran no `sudo`.
- The signing key step printed nothing, because the key didn't exist yet
  and `curl -fsSL` downloads silently.
- `tee` echoed the repository file it wrote, with `Suites: noble` and
  `Architectures: amd64`.
- apt couldn't plan the Docker install yet, so the script ran `apt update`.
  That fetched Docker's `noble` package list (`download.docker.com ...
  noble/stable amd64 Packages`).
- apt installed 7 packages: the 5 requested plus 2 dependencies,
  `docker-ce-rootless-extras` and `pigz`. That was 94.3 MB to download and
  379 MB on disk.
- Setting up `containerd.io` and `docker-ce` created the symlinks that start
  `containerd.service`, `docker.service` and `docker.socket` at boot.

The installed versions:

| Package | Version |
|---|---|
| `docker-ce`, `docker-ce-cli`, `docker-ce-rootless-extras` | 29.10.2 |
| `containerd.io` | 2.4.3 |
| `docker-buildx-plugin` | 0.39.1 |
| `docker-compose-plugin` | 5.8.1 |

Both `apt` commands printed `WARNING: apt does not have a stable CLI
interface. Use with caution in scripts.`, because their output went through
`_output.sh`'s `tee` instead of straight to the terminal. It's harmless.

### Running the install again (11:35:24)

Every step reported that it was already done: the packages, the signing
key, the repository file, and the five Docker packages with all their
dependencies. The run took four lines, ran no `sudo`, and asked for no
password.

### Repairing a removed package (11:35:59 and 11:40:29)

Before each of these runs I removed `docker-compose-plugin`. Both times,
apt's plan named just that one package as missing, and the script ran
`apt update` and `apt install -f --no-upgrade` with all five packages. apt
skipped the four that were installed ("it is already installed and upgrade
is not set") and installed only `docker-compose-plugin`, 8.5 MB. This is the
dependency check from section 4 working as intended.

### The first verify (11:36:45)

- `docker --version` printed `Docker version 29.10.2, build 57d3ebd`.
- `docker compose --version` printed Compose's help text instead of a
  version. [Section 7](#7-printing-the-compose-version) covers the fix.
- The `docker` group already existed, because the `docker-ce` package
  creates it. My account wasn't in it yet, so `usermod` added me. That step
  prints nothing.
- `sg docker -c "docker run --rm hello-world"` downloaded the `hello-world`
  image and printed "Hello from Docker!". That proves the daemon runs and
  that the `docker` group works without `sudo`.
- `~/.docker` didn't exist, so the ownership fix was skipped.
- `docker.service` and `containerd.service` were already enabled; the
  install had created their symlinks.

### Running verify again (11:39:04 and 11:40:43)

Both runs reported that the group existed and that my account was already
in it. `hello-world` ran from the image downloaded in the first run, so
there were no download lines. Both services were already enabled.

After the runs, `docker ps -a` lists no containers, because `--rm` deleted
each `hello-world` container when it exited. `docker images` lists only
`hello-world:latest`, 21.8 kB.

### Verify with a package missing (11:40:16)

With `docker-compose-plugin` removed, `docker compose --version` failed:

```text
docker: unknown command: docker compose
```

`set -e` stopped the script there, before the group, `hello-world` and
service checks. The verify script can detect a missing package but doesn't
repair one. Running the install script repairs it.

### After the colour change (12:21:25)

The first run after the colours moved to `scratch/_colors.sh`. Every check
passed as before, and the yellow status lines now have a space on each side
(`info_heading`), showing that the shared colours loaded through
`_output.sh`. `docker compose --version` still printed the help text.

### After the Compose fix (12:26:30)

The second line of the run is now `Docker Compose version v5.8.1` instead of
58 lines of help, so the whole verify run is 28 lines. Every check passed:
the group existed, my account was in it, `hello-world` ran, and both
services were enabled.

After all ten runs, `docker ps -a` still lists no containers, and
`docker images` lists only `hello-world:latest`, 21.8 kB.

## Cleaning up by hand

After the scripted runs, I used Docker directly in a terminal to run
`hello-world` and then remove what it left behind. These are the commands,
in order, with what each one showed. The terminal session isn't saved in
the repository.

| Command | Result |
|---|---|
| `newgrp docker` | Started a new shell with the `docker` group, so `docker` worked without `sudo` |
| `docker run hello-world` | Printed "Hello from Docker!". Without `--rm`, the finished container stayed behind |
| `docker -rm hello-world` | `unknown shorthand flag: 'r' in -rm` |
| `docker -rm run hello-world` | The same error |
| `docker rmf hello-world` | `docker: unknown command: docker rmf` |
| `docker ps -a` | One container, `Exited (0)`, from image `hello-world`, named `infallible_bhaskara` |
| `docker rm hello-world` | `No such container: hello-world` |
| `docker rm 20baa8e0ba35` | Removed the container by its ID |
| `docker ps -a` | No containers |
| `docker system prune -a --volumes` | Asked for confirmation, then deleted the unused `hello-world` image: 32.84 kB reclaimed |
| `exit` | Left the `newgrp` shell |

What the mistakes showed:

- **Long options take two dashes.** `-rm` with one dash is read as the
  short flags `-r` and `-m`. The option is `--rm`.
- **An option goes after the command it belongs to.** `--rm` is an option of
  `docker run`, so it goes after `run`: `docker run --rm hello-world`, the
  form `verify-docker.sh` uses. Before `run`, `docker` reads it as one of its
  own options.
- **`docker rm` takes a container, `docker rmi` takes an image.** `hello-world`
  is the image's name. The container had its own name, which Docker made up
  because I didn't give one: an adjective and a scientist,
  `infallible_bhaskara`. Its name or its ID works with `docker rm`.
  `docker run --name hw hello-world` would have named it `hw`.
- **`docker rmi hello-world` removes just that image.** `docker system prune
  -a --volumes` removes every stopped container, unused network, unused
  image, anonymous volume and build cache, after asking first. Here the only
  thing left was the image, so both would have done the same.
- **`newgrp` works when typed, not in a script.** Typed in a terminal, it
  opens a shell with the group, and `exit` returns to the original shell,
  which still doesn't have the group until I log out and back in. In a script
  it stops and waits, which is why `verify-docker.sh` uses `sg` instead.

The `hello-world` image is gone now, so the next run of `verify-docker.sh`
will download it again. Its log will show the `Pulling from
library/hello-world` lines, like the first verify run.

## What I learned

- **Docker's docs and the lesson differ.** The lesson uses the convenience
  script. Docker's own instructions prefer the apt repository, which
  installs a known version and can be upgraded with `apt`.
- **Mint can use Ubuntu's instructions.** `UBUNTU_CODENAME` in
  `/etc/os-release` gives the Ubuntu release Mint is built on, and Docker's
  repository command already reads it.
- **Copying documented commands into a script isn't enough.** The post-install
  page lists steps for a person at a terminal. Some are conditional ("the group
  may already exist", fixes for a folder that may not be there), and some are
  interactive (`newgrp`). A script under `set -e` has to test for those
  conditions itself.
- **`newgrp` doesn't work in scripts.** It replaces the current shell with
  a new interactive one. `sg <group> -c "<command>"` runs a single command
  with the group instead.
- **The `docker` group is root access.** Docker's page warns that it
  "grants root-level privileges to the user", because a member can start a
  container that mounts `/`.
- **`apt-get -s` checks dependencies without root.** Simulating an install
  shows everything apt would add, which `dpkg -s` can't.
- **Making a script safe to rerun means checking before acting.** Each check
  needs to look at the real state (the file's contents, `/etc/group`, apt's
  plan), not just whether a command once ran.
- **`sudo` and `apt` prompts need a terminal.** Claude Code could check
  these scripts but not run them, because `sudo` needs a password and
  `apt install` asks for confirmation. I ran them in my own terminal.
- **Test the repair path, not just the happy path.** Removing a package on
  purpose showed that the install script reinstalls only what's missing,
  and that the verify script stops with a clear error rather than passing.
- **A command can succeed without doing what you asked.** `docker compose
  --version` exits with status 0, so `set -e` doesn't catch it. Only reading
  the log showed that it printed help instead of a version.
- **Containers outlive their command unless told otherwise.** A finished
  container stays until it's removed. `--rm` removes it on exit, and
  `docker ps -a` shows any that were left behind.

## Running the scripts

From `07-docker-for-ai/scratch`:

```bash
bash manual/Steps/01/install-and-configure-docker.sh
bash manual/Steps/01/verify-docker.sh
```

After they finish, log out and back in. Until then, only commands run
through `sg` get the new `docker` group.
