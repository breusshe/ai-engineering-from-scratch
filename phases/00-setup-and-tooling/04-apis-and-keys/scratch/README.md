# Lesson 00-04 scratch files

This README covers two parts of this folder for lesson 00-04 (APIs and keys),
`../docs/en.md`:

- **`manual/`**: one file for each Build It step. The code files are exact
  copies of the lesson's code blocks. Step 01 has no code, so its file is a
  note.
- **The install scripts** in this folder, which set up what steps 02 to 04
  need (see [Install scripts](#install-scripts)).

## Files in manual/

| File | Lesson step | Runs? |
|---|---|---|
| `01-store-api-keys-safely.txt` | Step 1: Store API keys safely | Nothing to run: a note |
| `02-first-api-call-python.py` | Step 2: First API call (Python) | Yes, but only because of the `ant` sign-in (see below) |
| `03-first-api-call-typescript.ts` | Step 3: First API call (TypeScript) | No: the TypeScript SDK isn't installed |
| `04-raw-http-no-sdk.py` | Step 4: Raw HTTP (no SDK) | No: the key isn't in the environment |
| `output.out` | | Output of the run after the install scripts (see below). Not committed. |

## What each step does

### 01-store-api-keys-safely.txt

Step 1 of the lesson has no code to run. It shows two ways to give programs
an API key without writing the key into the code: `export` it in the shell,
or put it in a `.env` file that git ignores. My note records that I used a
`.env` file in the repository root.

### 02-first-api-call-python.py

Sends one question ("What is a neural network in one sentence?") to Claude
with the official Python SDK, `anthropic`, and prints the answer.

- `anthropic.Anthropic()` creates a client. With no arguments, it looks for
  credentials on its own: the `ANTHROPIC_API_KEY` environment variable, or a
  sign-in saved by the `ant` CLI.
- The model comes from the `LLM_MODEL` environment variable, or
  `claude-sonnet-5` if it isn't set.
- `max_tokens=256` caps the length of the answer.
- `response.content[0].text` is the text of the first block of the answer.

### 03-first-api-call-typescript.ts

The same request with the official TypeScript SDK, `@anthropic-ai/sdk`.
`process.env.LLM_MODEL ?? "claude-sonnet-5"` is TypeScript's way of saying
"use `LLM_MODEL`, or this default".

### 04-raw-http-no-sdk.py

The same request again, with no SDK at all. It builds the HTTP request by
hand with Python's standard library (`urllib.request` and `json`):

- It posts to `https://api.anthropic.com/v1/messages`.
- The key goes in an `x-api-key` header, and the API version in an
  `anthropic-version` header.
- The body is the same JSON the SDKs send: model, `max_tokens` and the
  message.
- It reads the reply as JSON and prints `content[0]["text"]`.

This is what the SDKs do for you, so it's useful to know when debugging.

## How I ran them

From the repository root, with the repository's `.venv` for Python, and plain
`node` for TypeScript (Node 22 can run `.ts` files directly; `tsx` isn't
installed):

```bash
M=phases/00-setup-and-tooling/04-apis-and-keys/scratch/manual
.venv/bin/python $M/02-first-api-call-python.py
node $M/03-first-api-call-typescript.ts
.venv/bin/python $M/04-raw-http-no-sdk.py
```

### Before the install scripts

These are the results from before I ran the
[install scripts](#install-scripts):

| Step | Result |
|---|---|
| 02 | Printed a one-sentence answer. Exit 0. |
| 03 | `ERR_MODULE_NOT_FOUND: Cannot find package '@anthropic-ai/sdk'`. Exit 1. |
| 04 | `KeyError: 'ANTHROPIC_API_KEY'`. Exit 1. |

### After the install scripts

I ran the same three commands again after running both install scripts.
`manual/output.out` holds this run: each command, everything it printed and
its exit code. No keys appear in it. Like every `output.out` in a lesson, it
stays on my machine: `.gitignore` keeps it out of git.

| Step | Result |
|---|---|
| 02 | Printed a one-sentence answer. Exit 0. |
| 03 | `ERR_MODULE_NOT_FOUND: Cannot find package '@anthropic-ai/sdk'`. Exit 1. |
| 04 | `KeyError: 'ANTHROPIC_API_KEY'`. Exit 1. |

The results didn't change, for two reasons:

- The install scripts only set up the Python side: the `ant` CLI and the
  `anthropic` and `python-dotenv` packages. All three were already
  installed, so nothing new was added. Neither script installs the
  TypeScript SDK that step 03 needs.
- Installing `python-dotenv` doesn't load `.env`. The scripts still have to
  call `load_dotenv()`, and none of them do, so step 04 still finds no key.

## Bugs and problems found

- **None of the scripts read `.env`.** A `.env` file is only a text file;
  nothing loads it unless the code asks. The lesson suggests the file but
  never loads it, so the key in my `.env` never reaches the scripts.
  Loading it with python-dotenv's `load_dotenv()` before the key is needed
  fixes this for the Python scripts.
- **Step 02 works for a different reason than it looks.** No key was in the
  environment. The client found the sign-in saved by `ant auth login`
  (`ant auth status` shows an OAuth sign-in to my Console organization), and
  used that. If that sign-in expires or I sign out, step 02 fails with an
  authentication error until the key is loaded from `.env`.
- **Step 03 can't find the TypeScript SDK.** `@anthropic-ai/sdk` isn't
  installed anywhere in the repository, and the repository's `package.json`
  is for the website's build tools, not lesson code. The script needs the
  package installed before it can run, and then credentials too, because it
  doesn't read `.env` either. I haven't tested whether the TypeScript SDK
  also finds the `ant` sign-in.
- **Step 04 stops before sending anything.** `os.environ["ANTHROPIC_API_KEY"]`
  raises `KeyError` when the variable isn't set. Unlike the SDK, this code
  can't fall back to the `ant` sign-in: it only knows how to send a key.

## Install scripts

Two scripts in this folder set up what the lesson needs before steps 02 to 04
run. Both load the shared helper `scratch/_output.sh` from the repository
root, so everything they print goes to the screen and to `output.out` in this
folder, under a header line with the date, time and script name.

| File | What it installs | Where |
|---|---|---|
| `install-anthropic-ant.sh` | The `ant` CLI, version 2.16.0 | `/usr/local/bin/ant` (needs `sudo`) |
| `install-extra-requirements.sh` | The packages in `requirements.txt`: `anthropic` and `python-dotenv` | The repository's `.venv` |

### install-anthropic-ant.sh

1. Works out the operating system with `uname -s` (`linux`) and the processor
   with `uname -m`. A `case` statement turns `x86_64` into `amd64` and
   `aarch64` into `arm64`, the names used in the release file names.
2. Downloads `ant_2.16.0_linux_amd64.tar.gz` from the `anthropics/anthropic-cli`
   releases on GitHub with `curl`, and unpacks only the `ant` program into
   `/usr/local/bin` with `sudo tar`. `sudo` asks for your password.
3. Checks the result three ways: `command -v ant` (the path the shell finds),
   `ant --version` (the program runs), and `ls -l /usr/local/bin/ant` (the
   file itself).

It isn't executable. Run it with `bash` from this folder:

```bash
cd phases/00-setup-and-tooling/04-apis-and-keys/scratch
bash install-anthropic-ant.sh
```

### install-extra-requirements.sh

1. Installs the `requirements.txt` next to the script into `.venv` with
   `uv pip install -r`. That only adds or updates the listed packages; it
   never removes packages that the root `requirements.txt` installed.
2. Shows each package with `uv pip show`, with blank lines between them, to
   confirm the install.

It isn't executable. Run it with `bash` from this folder:

```bash
cd phases/00-setup-and-tooling/04-apis-and-keys/scratch
bash install-extra-requirements.sh
```

### What output.out shows

The last run of each script, from the `output.out` in this folder (kept out
of git by `.gitignore`, like the one in `manual/`):

| Script | Result |
|---|---|
| `install-anthropic-ant.sh` | Found `amd64`; `ant` is at `/usr/local/bin/ant` and reports version 2.16.0. |
| `install-extra-requirements.sh` | `Checked 2 packages`: both were already installed, so nothing changed. `anthropic` 2.17.0 and `python-dotenv` 1.2.4. |

### Known issues in the install scripts

- **`install-extra-requirements.sh` must be run from inside the repository.**
  It finds `requirements.txt` next to itself, wherever you run it from. But
  `uv` finds `.venv` by looking in the folder you're in and the folders
  above it. Run from outside the repository, such as `/tmp`, it stops with
  `No virtual environment found`.
- **Only two processor types are handled.** Any other `uname -m` value leaves
  `ARCH` unset, so the script stops with `ARCH: unbound variable` (from
  `set -u`) before it tries the download. That includes Apple Silicon Macs,
  where macOS reports `arm64` rather than `aarch64`.
- **A failed download shows `tar` errors after `curl`'s.** Both scripts use
  `set -euo pipefail`, so they stop at the first failed command,
  including any command in a pipeline, and its error message is saved to
  `output.out`. When the download in `curl ... | sudo tar ...` fails, `tar`
  fails too on the empty input, so the log shows `curl`'s error followed by
  `gzip: stdin: unexpected end of file` and two `tar` lines. The exit code
  is `tar`'s (2), because `pipefail` reports the last command in the
  pipeline that failed.
- **The date and owner in `ls -l` come from the download.** `tar` keeps the
  file's date and owner from the archive. So the file shows Dec 3 even after
  today's reinstall, and the owner shows as `1001`, a user ID that doesn't
  exist on this machine. Neither affects running `ant`.
