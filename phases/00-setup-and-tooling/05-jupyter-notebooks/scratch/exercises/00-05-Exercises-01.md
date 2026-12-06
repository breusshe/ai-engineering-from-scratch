# Exercise 1: list comprehension vs NumPy

The first exercise at the end of lesson 00-05 (Jupyter notebooks),
[`../../docs/en.md`](../../docs/en.md):

> Open JupyterLab, create a notebook, and use `%timeit` to compare list
> comprehension vs numpy for creating an array of 100,000 random numbers

The lesson's hint: put each version in its own cell that begins with
`%timeit`, and use the same 100,000 size in both, so that the two times
measure the same work.

## The two versions

| Version | Code | How it makes 100,000 random numbers |
|---|---|---|
| List comprehension | `[rd.random() for i in range(100_000)]` | Calls Python's `random.random()` once per number and adds each one to a Python list |
| NumPy | `np.random.random(100_000)` | Makes all 100,000 numbers in one call, in compiled code, and returns an array |

Both make numbers between 0 and 1, so the two cells do the same work.
`100_000` is 100,000 written with Python's digit separator, `_`. `%timeit`
runs each line many times and reports the average time per run (from
step 4).

## My notebook: 00-05-Exercises-01.ipynb

`00-05-Exercises-01.ipynb`, in this folder, has a markdown title and two code
cells. Each code cell starts with a comment naming the version it times:

| Cell | Contents | Result |
|---|---|---|
| 1 | Markdown: `# Exercise 01:  list comprehension vs numpy` | Markdown has no output |
| 2 | `# list comprehension`, `import random as rd`, then `%timeit [rd.random() for i in range(100_000)]` | `6.19 ms ± 281 μs per loop (mean ± std. dev. of 7 runs, 100 loops each)` |
| 3 | `# NumPy`, `import numpy as np`, then `%timeit np.random.random(100_000)` | `536 μs ± 11.9 μs per loop (mean ± std. dev. of 7 runs, 1,000 loops each)` |

The code cells ran in order, with execution counts 1 and 2.

## What the results show

NumPy was about 11.5 times faster: 536 μs against 6.19 ms for the same
100,000 numbers.

- The list comprehension makes one Python function call and one list
  append for every number. Each of those steps goes through the Python
  interpreter.
- NumPy runs the whole loop in compiled code and stores the numbers side by
  side in one block of memory, so there's almost no work per number.

`%timeit` also chose a different number of loops for each cell: 100 for the
slower list comprehension and 1,000 for NumPy. It picks enough loops to
take a measurable amount of time, so a faster line runs more times.

The `±` values are small next to the averages: 281 μs on 6.19 ms, and
11.9 μs on 536 μs. The times were steady from run to run, so the gap
between the two versions is a real difference, not noise.

## Differences from the lesson

The lesson doesn't say which random function to use. I used
`random.random()` for the list and `np.random.random()` for NumPy, which
both give numbers between 0 and 1.
