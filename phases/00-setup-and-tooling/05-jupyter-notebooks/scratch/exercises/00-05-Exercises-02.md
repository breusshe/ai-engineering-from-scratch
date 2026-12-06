# Exercise 2: load a CSV, display it, plot it

The second exercise at the end of lesson 00-05 (Jupyter notebooks),
[`../../docs/en.md`](../../docs/en.md):

> Create a notebook with both markdown and code cells that loads a CSV,
> displays a dataframe, and plots a chart. Then run Kernel > Restart & Run All
> to verify it works top to bottom

The lesson's hint: use `pd.read_csv` for the data, show the DataFrame as the
last line of a cell, and plot with `df.plot()` or matplotlib. After
**Restart & Run All**, every cell must show a number in its execution
counter, and no cell may show an error.

## The data

The lesson doesn't supply a CSV, so I used `sample.csv` from the
`csv-sql-question-workbench` project in this repository,
`projects/csv-sql-question-workbench/solution/sample.csv`. It has six rows:

| region | product | units | lead_days |
|---|---|---|---|
| West | Guide | 12 | 2 |
| East | Guide | 7 | 4 |
| West | Workshop | 5 | 1 |
| South | Workshop | 9 | 3 |
| East | Guide | 3 | 2 |
| West | Guide | 4 | 5 |

The notebook only reads this file; it doesn't change it.

## My notebook: 00-05-Exercises-02.ipynb

`00-05-Exercises-02.ipynb`, in this folder, runs on the repository's `.venv`
(Python 3.12.16). It has a markdown title and two code cells:

| Cell | Contents | Result |
|---|---|---|
| 1 | Markdown: `# Exercise 02:  Import data and plot it` | Markdown has no output |
| 2 | `import pandas as pd`, `pd.read_csv(...)`, then `df` as the last line | The six rows as an HTML table |
| 3 | A pivot table of `units` in `pivot_table_units`, then `pivot_table_units.plot(kind='bar', ...);` | A 10 by 6 inch bar chart titled "Units by Region and Lead Days" |

The code cells ran in order from a fresh kernel, with execution counts 1 and
2, and no errors. That's what **Restart & Run All** checks for.

Cell 2 loads the CSV with a relative path:

```python
pd.read_csv("../../../../../projects/csv-sql-question-workbench/solution/sample.csv")
```

A relative path in a notebook starts from the notebook's own folder (see the
step 5 note, `../manual/05-display-rich-output-inline.md`). From
`exercises/`, five `../` reach the repository root, so the notebook and this
folder have to stay where they are for the path to work.

### The chart

Cell 3 builds the pivot table, then plots it:

```python
pivot_table_units = df.pivot_table(index='region', columns='lead_days', values='units', aggfunc='sum')
pivot_table_units.plot(kind='bar', legend='reverse', title='Units by Region and Lead Days', xlabel='Region', ylabel='Units', figsize=(10, 6));
```

The pivot table has one row per region and one column per lead time, and each cell holds
the total units for that region and lead time:

| region | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| East | | 3 | | 7 | |
| South | | | 9 | | |
| West | 5 | 12 | | | 4 |

The blank cells are `NaN`: no row in the CSV has that region and lead time.
`.plot(kind='bar')` draws one group of bars per region, with one bar per
lead time, and leaves out the `NaN` bars. The tallest bar is West with a
2-day lead time: 12 units.

The other plot options:

| Option | Effect |
|---|---|
| `title`, `xlabel`, `ylabel` | The chart title and the axis labels |
| `legend='reverse'` | Shows the legend of lead times in reverse order, 5 down to 1 |
| `figsize=(10, 6)` | Makes the chart 10 by 6 inches, larger than the default 6.4 by 4.8, so the groups of bars have room. The saved image is 842 by 573 pixels, because the inline display trims the empty margin. |

The bars use the default width, 0.5: each group of bars takes half the space
for one region, so there's a gap between regions.

The `;` at the end of the `.plot(...)` line hides the value `.plot()`
returns, the chart's axes. Without it, the cell would also show a line of
text such as `<Axes: title={'center': ...}>` above the chart, because a
notebook shows the value of a cell's last line (step 3). The chart itself
still appears.

## Differences from the lesson

- The lesson doesn't name a CSV; I used `sample.csv` from a project in this
  repository.
- The lesson's hint suggests `df.plot()` straight on the data. I plotted a
  pivot table of it instead, to compare units by region and lead time.
