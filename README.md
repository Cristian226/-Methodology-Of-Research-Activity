# Learned Evaluation in Chess Engines

This project contains a reproducible Bibliometrix analysis, supporting
research documents, and a Quarto website about candidate literature on learned
chess-engine evaluation.

## Project layout

- `analysis/`: R analysis pipeline.
- `data/`: search log and protected database/VOSviewer source files.
- `docs/`: detailed reproduction notes and screening protocol.
- `outputs/`: generated figures, aggregate tables, and logs.
- `reports/`: LaTeX reports and paper drafts.
- `site/`: Quarto methods, results, and reproduction pages. The home page,
  `index.qmd`, and `_quarto.yml` stay at the project root.
- `site_outputs/`: rendered website, created by Quarto.
- `_freeze/`: cached results from executable Quarto chunks (`freeze: auto`).
- `.quarto/`: local Quarto project metadata and build cache.

See [`docs/reproduction.md`](docs/reproduction.md) for the full analysis
workflow and [`docs/search_protocol.md`](docs/search_protocol.md) for the
screening criteria.

## Reproduce the analysis

The analysis requires the authorized input at
`data/databases/filteredForBibliometrix/mergedBibliometrixExport.RData`.
Install the R packages listed in [`site/reproduction.qmd`](site/reproduction.qmd),
then run from this directory:

```powershell
Rscript .\analysis\bibliometrix_quality_analysis.R
```

The script writes figures to `outputs/figures/`, aggregate tables and
environment details to `outputs/tables/`, and an analysis-ready RData copy
under the protected `data/databases/` folder.

Render the Quarto site from the project root:

```powershell
quarto preview
```

This opens a local preview and refreshes it when you edit the site sources.
To build the static website for deployment, run:

```powershell
quarto render
```

The generated site is written to `site_outputs/`. Only this rendered website
is uploaded to GitHub Pages. `_freeze/` stores cached code-chunk results and
`.quarto/` stores local project metadata/cache; neither is website content.
The GitHub Actions workflow renders a fresh site from the committed aggregate
tables and figures, then deploys `site_outputs/`.

## Data access and publication

Source exports and record-level datasets are protected or licensed. They are
kept under `data/databases/`; do not commit or publish them. `.gitignore`
excludes protected data as well as generated site/cache directories. The
website reports aggregate findings only.
Check [`data/search_log.csv`](data/search_log.csv) and verify missing search
dates, counts, and source-specific query details from database histories
before final reporting.

The 2,310 merged records are a candidate corpus, not included studies.
Duplicate decisions and relevance screening have not been independently
audited. Bibliometric prominence does not establish eligibility or study
quality.
