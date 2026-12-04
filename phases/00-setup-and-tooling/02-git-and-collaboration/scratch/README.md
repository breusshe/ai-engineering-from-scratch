# Lesson 00-02 scratch files

Scripts for the Build It section of lesson 00-02 (Git and collaboration),
`../docs/en.md`, in two folders:

- **`manual/`**: my scripts. Each started as an exact copy of one step's code
  block. I then changed them so they can run against this repository without
  pushing to `main` or using placeholder values.
- **`ai-scripted/`**: versions Claude wrote to run the same steps without the
  known issues in the manual scripts. `scratch/run-steps.sh` (in the `scratch/`
  folder at the repository root) runs these.

## Files in manual/

| Script | Lesson step | Changed from the lesson? |
|---|---|---|
| `01-configure-git.sh` | Step 1: Configure git | Yes: my name and email |
| `02-the-daily-workflow.sh` | Step 2: The daily workflow | Yes: works on its own branch |
| `03-branching-for-experiments.sh` | Step 3: Branching for experiments | Yes: uses the branch from step 02 |
| `04-working-with-this-repo.sh` | Step 4: Working with this course repo | Yes: my fork's URL, and uses my existing `my-progress` |

All four start with `#!/bin/bash` and are executable, so they can be run as
`./NN-name.sh`.

## What changed in each step

### 01-configure-git.sh

The lesson's placeholders are replaced with my details:

```diff
-git config --global user.name "Your Name"
-git config --global user.email "you@example.com"
+git config --global user.name "Brett Ussher"
+git config --global user.email "breusshe@gmail.com"
```

`--global` writes to `~/.gitconfig`, so this changes the name and email on
every commit in every repository on this machine.

### 02-the-daily-workflow.sh

The lesson's version adds a `file.py` that doesn't exist and pushes to `main`.
This version:

1. Creates and switches to a new branch, `experiment/new-optimizer`.
2. Creates an empty `file.py` with `touch`, so `git add file.py` has a file.
3. Runs the lesson's `git status`, `git add` and `git commit` unchanged.
4. Pushes `experiment/new-optimizer` instead of `main`, so the branch shows
   up on GitHub. The branch is kept, not deleted.
5. Switches back to the branch you started on (`git checkout -`).

### 03-branching-for-experiments.sh

- Its first line switches to the existing `experiment/new-optimizer`
  (`git checkout`) instead of creating it (`git checkout -b`), because step 02
  already created it.
- Three lines stand in for the lesson's "make changes, commit" comment:
  `echo ... >> file.py` appends a line to `file.py`, then `git add file.py` and
  `git commit -m "Update file.py with a sample change"` commit it.
- A final `git checkout my-progress` switches back to my working branch after
  the merge.

The `git checkout main` and `git merge experiment/new-optimizer` lines are the
lesson's.

### 04-working-with-this-repo.sh

The clone URL points at my fork instead of `YOUR-USERNAME`:

```diff
-git clone https://github.com/YOUR-USERNAME/ai-engineering-from-scratch.git
+git clone https://github.com/breusshe/ai-engineering-from-scratch.git
```

It switches to the `my-progress` branch already on my fork instead of making
a new one:

```diff
-git checkout -b my-progress
+git checkout my-progress
```

A fresh clone starts on `main`, so `checkout -b` would make a new branch from
`main`, and pushing it would be rejected as non-fast-forward: the branch on
GitHub has commits the new one doesn't. Without `-b`, git sets up the local
branch to track `origin/my-progress`, so the push succeeds ("Everything
up-to-date").

The rest is the lesson's code.

## Running the manual scripts

Steps 01 to 03 run inside this repository, in order, from the repository root.
Step 04 makes a new clone, so run it from somewhere else.

```bash
cd ~/ai-engineering-from-scratch
S=phases/00-setup-and-tooling/02-git-and-collaboration/scratch/manual

./$S/01-configure-git.sh
./$S/02-the-daily-workflow.sh
./$S/03-branching-for-experiments.sh
```

What each one leaves behind:

| Step | Effect |
|---|---|
| 01 | Your global git name and email are changed. |
| 02 | A new branch `experiment/new-optimizer`, locally and on GitHub, with one commit that adds an empty `file.py`. |
| 03 | A new commit on `experiment/new-optimizer`, merged into your local `main`. Nothing is pushed. You end up on `my-progress`. |
| 04 | A second copy of the repository in an `ai-engineering-from-scratch` folder under wherever you ran it. |

## Known issues in manual/

- **Step 03 merges all of `my-progress` into `main`.** Step 02 creates
  `experiment/new-optimizer` from the branch you're on, which is
  `my-progress`. So when step 03 merges it into `main`, your local `main` gets
  every `my-progress` commit, not just the practice commits.
- **Step 02 runs only once.** On a second run, `git checkout -b` fails because
  the branch already exists. The scripts don't stop on errors, so the rest of
  step 02 then runs on whatever branch you're on. To run it again, delete the
  branch first:

  ```bash
  git branch -D experiment/new-optimizer
  git push origin --delete experiment/new-optimizer
  ```

- **Step 02 creates `file.py` in the folder you run it from.** Run it from the
  repository root.
- **Step 03 needs step 02 to have run first,** because it no longer creates the
  branch.
- **Step 04 clones into the folder you run it from.** Run inside this
  repository, it puts a second copy of the repository inside your working
  folder. Run it from somewhere else, such as your home folder.

## Undoing steps 02 and 03

These commands work for either folder's scripts, since both use the same
branch and both merge into your local `main`.

```bash
git checkout my-progress
git branch -D experiment/new-optimizer
git push origin --delete experiment/new-optimizer
git checkout main && git reset --hard origin/main && git checkout my-progress
```

The last line moves your local `main` back to your fork's `main`, removing the
merge from step 03. `reset --hard` discards uncommitted changes, so run
`git status` first and make sure nothing is pending.

## ai-scripted/

The same four steps, written by Claude to keep the lesson's commands while
avoiding the known issues above. Run them with the step runner:

```bash
cd ~/ai-engineering-from-scratch
./scratch/run-steps.sh 00 02
```

It goes through the steps one at a time with a run, skip, view, back or quit
menu, and saves everything they print to `ai-scripted/output.out`. The
shared helper that saves the output, `scratch/_output.sh` at the repository
root, is described in `scratch/README.md` there.

| Script | What it does |
|---|---|
| `01-configure-git.sh` | Keeps the git name and email you already have, and asks only for one that's missing. Pass `"Name" email` to change them. Checks that the email looks like an address. |
| `02-the-daily-workflow.sh` | Creates `experiment/new-optimizer` from `main`, commits a small perceptron `file.py` to it, and pushes the branch. The branch is kept. |
| `03-branching-for-experiments.sh` | Adds a line to `file.py` on `experiment/new-optimizer`, commits it, and merges the branch into your local `main`. `main` isn't pushed. Prints the command to undo the merge. |
| `04-working-with-this-course-repo.sh` | Clones your fork into a temporary folder, switches to your existing `my-progress`, and pushes it. The temporary clone is deleted at the end. |

Before steps 02 and 03, commit or stash any changes to tracked files: both
refuse to start with uncommitted changes, because switching branches would
carry them along. Both always return to the branch you started on, even when
a command fails.

To run one step on its own, start it with `bash` (the scripts aren't
executable). For example, to set a new name and email:

```bash
bash phases/00-setup-and-tooling/02-git-and-collaboration/scratch/ai-scripted/01-configure-git.sh "Your Name" you@example.com
```

Step 04 can keep its clone if you give it a folder that doesn't exist yet:

```bash
bash phases/00-setup-and-tooling/02-git-and-collaboration/scratch/ai-scripted/04-working-with-this-course-repo.sh ~/course-clone
```

## How the two folders compare

| | `manual/` | `ai-scripted/` |
|---|---|---|
| Written by | Me, starting from the lesson's code | Claude |
| How to run | `./NN-name.sh`, one at a time | `./scratch/run-steps.sh 00 02`, or `bash NN-name.sh` |
| Failed command | Keeps going | Stops (`set -euo pipefail`) |
| Step 01: name and email | Always set to the values in the script | Kept if already set; asked for if missing; changed only when given |
| Practice branch starts from | The branch you're on (`my-progress`) | `main` |
| Step 02: `file.py` | Empty, created in the folder you run from | A small perceptron, at the repository root |
| Step 02 run again | `git checkout -b` fails, and `file.py` is committed to the branch you're on | Reuses the branch; skips the commit if nothing changed |
| Step 03: the change | Appends to `file.py` and commits | Appends to `file.py` and commits |
| Step 03 without step 02 | Fails: the branch doesn't exist | Creates the branch from `main` |
| Step 03 merge into `main` | Brings in all of `my-progress` | Brings in only the practice commits |
| Uncommitted changes | Carried along to the other branch | Refuses to start |
| Getting back to your branch | A last line: `git checkout -` (step 02) or `git checkout my-progress` (step 03) | A clean-up that runs on exit, even after a failure |
| Step 04: fork URL | Typed into the script | Read from this repository's `origin` |
| Step 04: clone location | A new folder under wherever you run it | A temporary folder that's deleted, or a folder you name |
| Step 04: `my-progress` | Switches to the existing branch; the push succeeds | Switches to the existing branch, or creates it if the fork has none; the push succeeds |
| Output | Screen only | Screen and `ai-scripted/output.out` |
| Permissions | Executable | Not executable; started with `bash` |
