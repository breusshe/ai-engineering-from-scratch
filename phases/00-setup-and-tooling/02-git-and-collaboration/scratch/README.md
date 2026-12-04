# Lesson 00-02 scratch files

My scripts for the Build It section of lesson 00-02 (Git and collaboration),
`../docs/en.md`. Each script in `manual/` started as an exact copy of one step's
code block. I then changed some of them so they can run against this
repository without pushing to `main` or using placeholder values.

## Files in manual/

| Script | Lesson step | Changed from the lesson? |
|---|---|---|
| `01-configure-git.sh` | Step 1: Configure git | Yes: my name and email |
| `02-the-daily-workflow.sh` | Step 2: The daily workflow | Yes: works on its own branch |
| `03-branching-for-experiments.sh` | Step 3: Branching for experiments | Yes: uses the branch from step 02 |
| `04-working-with-this-repo.sh` | Step 4: Working with this course repo | Yes: my fork's URL |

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
- An `echo` line stands in for the lesson's "make changes, commit" comment.

The `git checkout main` and `git merge experiment/new-optimizer` lines are the
lesson's.

### 04-working-with-this-repo.sh

The clone URL points at my fork instead of `YOUR-USERNAME`:

```diff
-git clone https://github.com/YOUR-USERNAME/ai-engineering-from-scratch.git
+git clone https://github.com/breusshe/ai-engineering-from-scratch.git
```

The rest is the lesson's code.

## Running them

Steps 01 to 03 run inside this repository, in order, from the repository root.
Step 04 makes a new clone, so run it from somewhere else.

```bash
cd ~/ai-engineering-from-scratch
S=phases/00-setup-and-tooling/02-git-and-collaboration/scratch/manual

./$S/01-configure-git.sh
./$S/02-the-daily-workflow.sh
./$S/03-branching-for-experiments.sh
git checkout my-progress        # step 03 leaves you on main
```

What each one leaves behind:

| Step | Effect |
|---|---|
| 01 | Your global git name and email are changed. |
| 02 | A new branch `experiment/new-optimizer`, locally and on GitHub, with one commit that adds an empty `file.py`. |
| 03 | Your local `main` has that commit merged in (a fast-forward). Nothing is pushed. You are left on `main`. |
| 04 | A second copy of the repository in an `ai-engineering-from-scratch` folder under wherever you ran it. |

## Known issues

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
- **Step 03's `echo` only prints to the screen.** It doesn't change a file or
  make a commit, so the experiment branch gets nothing new in step 03. The
  merge only brings in step 02's `file.py` commit. The printed line also ends
  with a stray `'`.
- **Step 04's push is rejected.** A fresh clone starts on `main`, so
  `git checkout -b my-progress` makes a new branch from `main` instead of using
  the `my-progress` already on GitHub. Pushing it fails as non-fast-forward,
  because the GitHub branch has commits the new one doesn't. Using
  `git checkout my-progress` (without `-b`) would track the existing branch.

## Undoing steps 02 and 03

```bash
git checkout my-progress
git branch -D experiment/new-optimizer
git push origin --delete experiment/new-optimizer
git checkout main && git reset --hard origin/main && git checkout my-progress
```

The last line moves your local `main` back to your fork's `main`, removing the
merge from step 03. `reset --hard` discards uncommitted changes, so run
`git status` first and make sure nothing is pending.
