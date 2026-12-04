# Lesson 00-04 edited code files

My working copies for lesson 00-04 (APIs and keys). The lesson's own code in
`../../code/` matches the `main` branch. The files in this folder are the
versions I edited while working through the lesson.

## Files

| File | What it is |
|---|---|
| `first_api_call.py` | My edited copy of `code/first_api_call.py`. It loads `.env` before reading the API key. |
| `requirements.txt` | The packages the edited Python file needs: `python-dotenv` and `anthropic`. |

## first_api_call.ts: not edited

There's no edited copy of the TypeScript file; use `code/first_api_call.ts`.
It didn't need the `.env` change the Python file got, because it already has
its own small `.env` reader (`loadDotenv()` and `mergeEnv()`):

- It reads `.env` from the **current working directory** only, so run it from
  the folder that holds `.env`. My `.env` is at the repository root.
- Variables already set in the environment win over values in the file.
- With no key at all, it runs in mock mode and makes no network call. `MOCK=1`
  forces mock mode.

## first_api_call.py: one change

This is the only difference between `code/first_api_call.py` (the lesson file)
and the `first_api_call.py` in this folder. The `+` lines were added:

```diff
@@ -2,6 +2,9 @@
 import json
 import urllib.request
 
+from dotenv import load_dotenv
+load_dotenv()
+
 MODEL = os.environ.get("LLM_MODEL", "claude-sonnet-5")
```

`load_dotenv()` copies the values from `.env` into the environment before the
program reads them.

- **The lesson file reads only variables you have already exported.** Python
  never reads a `.env` file by itself. If `ANTHROPIC_API_KEY` isn't set in your
  shell, `os.environ.get("ANTHROPIC_API_KEY")` returns `None`, and the raw HTTP
  call prints "Set ANTHROPIC_API_KEY environment variable first". The SDK call
  then needs another credential, such as an `ant auth login` sign-in.
- **The edited file loads `.env` first.** Every later lookup then sees its
  values: `ANTHROPIC_API_KEY` for both calls, and `LLM_MODEL` if you set it in
  the file.
- **How it finds `.env`:** called with no arguments, `load_dotenv()` looks in
  the folder of the script that calls it, then in each parent folder up to `/`.
  So the edited file finds the `.env` at the repository root, even though it
  lives two folders down. (The TypeScript file looks only in the current
  folder.)
- **It doesn't override.** A variable that is already exported keeps its
  value. The file only fills in what's missing (`override=False` by default).
- **It adds a required package.** The import isn't inside a `try`, so without
  `python-dotenv` the script stops with `ModuleNotFoundError` before it does
  anything else. That's why `requirements.txt` sits next to it.

## Edits that were reverted

Two earlier edits were removed because they didn't change anything:

- **`os.getenv()` in place of `os.environ.get()`.** It was made in the same
  commit that added `load_dotenv()`, so it looked like part of the fix.
  `os.getenv()` is a one-line wrapper that calls `os.environ.get()`, so both
  always return the same value. The key was missing because nothing had loaded
  `.env`, and `load_dotenv()` is what fixed that.
- **Removing spaces after colons in the `messages` dictionaries.** Python
  ignores that spacing, and `json.dumps()` writes its own spacing for the
  request body, so the request sent to the API was identical. The commit that
  made it was named "Fixed syntax issue in json body", but both versions are
  valid Python.

## Running each version

From the repository root, with the `.venv` packages installed:

```bash
# Lesson version: needs the key exported in this shell first
export ANTHROPIC_API_KEY=sk-ant-...
python3 phases/00-setup-and-tooling/04-apis-and-keys/code/first_api_call.py

# Edited version: reads the key from .env at the repository root
python3 phases/00-setup-and-tooling/04-apis-and-keys/scratch/edited-code-files/first_api_call.py
```

To install the packages the edited version needs:

```bash
uv pip install -r phases/00-setup-and-tooling/04-apis-and-keys/scratch/edited-code-files/requirements.txt
```
