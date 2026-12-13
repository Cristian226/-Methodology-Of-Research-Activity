# Reproducing the bibliometric analysis

This note explains how to rerun `bibliometrix_quality_analysis.R`, what each
stage does, and which outputs are created. The analysis is reproducible when
run against the same authorized merged Bibliometrix input and compatible R
packages. Biblioshiny and VOSviewer are not required to regenerate the
reported figures.

## 1. Prerequisites and tested versions

The analysis was run with R 4.6.2 and:

| R package | Tested version |
|---|---:|
| bibliometrix | 5.5.0 |
| ggplot2 | 4.0.4 |
| igraph | 2.3.4 |
| plotly | 4.12.1 |

Install the packages in R:

```r
install.packages(c("bibliometrix", "ggplot2", "igraph", "plotly", "knitr"))
```

`knitr` is used by the Quarto site to format tables. The analysis script
checks its required packages and stops with an explicit error if one is
missing. Quarto CLI is additionally required only to render the website.

## 2. Provide the authorized input

Place the merged Bibliometrix export here:

```text
data/databases/filteredForBibliometrix/mergedBibliometrixExport.RData
```

It must load an object named `M` with bibliographic records. The current
pipeline also uses `DB_Original` to restore database provenance and `CR_raw`
to restore cited references. Source exports and record-level datasets are
protected/licensed and intentionally excluded from version control. Obtain
them through authorized access and do not upload them to a public repository.

## 3. Run the pipeline

From PowerShell at the project root:

```powershell
Rscript .\analysis\bibliometrix_quality_analysis.R
```

The script locates the project root from its own path, so it may also be run
using an absolute script path from another working directory.

## 4. Processing stages

1. **Load and validate.** Load the merged input in an isolated R environment,
   check required packages and input file, and record the original merged
   row count.
2. **Restore provenance and references.** Use `DB_Original` where present to
   restore source labels in `DB`; restore `CR` from `CR_raw`. These changes
   are made in an analysis copy, not the input master.
3. **Select the analysis window.** Convert publication years to numeric and
   retain 2016--2025. Write candidate-corpus counts for the full merged
   object, in-window, pre-window, post-window, and missing-year records.
4. **Normalize author keywords.** Split semicolon- or pipe-delimited terms,
   normalize case and whitespace, and apply the documented small thesaurus
   for neural networks, MCTS, alpha-beta pruning, and chess engine.
5. **Combine keyword text with provenance.** Create `KW_COMBINED` from
   available `DE`, `ID`, and OpenAlex `Keyword` text. Add only terms not
   already found in those fields from `KW_Merged`. Create `KW_PROVENANCE`
   entries such as `DE::CHESS` and `ID::CHESS`. Do not include
   `Keyword IDs`, which are identifiers. The combined field is not an
   author-keyword field.
6. **Save the analysis copy and aggregate tables.** Save the filtered `M`
   object with new fields and write aggregate CSVs for corpus flow, annual
   production, metadata coverage, source-specific keyword coverage, and
   combined-keyword frequencies. The detailed row-level data stay in the
   ignored `data/databases/` folder.
7. **Generate figures and bibliometric analyses.** Produce annual-production
   and metadata-completeness charts, author-keyword network and thematic
   analyses, a combined-term frequency chart, a year-author-keyword
   three-field plot, and reference co-citation results. PDF versions support
   LaTeX; PNG versions are used by Quarto.
8. **Record environment and check output invariants.** Write `sessionInfo()`
   and package versions. Verify for every record that the set of combined
   terms agrees with the terms represented in `KW_PROVENANCE`.

## 5. Generated outputs

| Path | Contents |
|---|---|
| `data/databases/filteredForBibliometrix/analysisReady_2016_2025.RData` | Filtered analysis object; includes `KW_COMBINED` and `KW_PROVENANCE` |
| `outputs/tables/corpus_flow.csv` | Candidate-corpus preprocessing counts; not a completed PRISMA flow |
| `outputs/tables/annual_production.csv` | Records by year |
| `outputs/tables/metadata_completeness.csv` | Present-record counts and coverage fractions for selected fields |
| `outputs/tables/keyword_coverage_by_source.csv` | Original and combined keyword-field coverage by source |
| `outputs/tables/combined_keyword_frequency.csv` | Aggregate term frequency and number of represented sources |
| `outputs/tables/environment.csv`, `outputs/tables/session_info.txt` | Runtime and package information |
| `outputs/figures/*.pdf`, `outputs/figures/*.png` | Paper and website figures |

The raw master input is not overwritten. The counts in `corpus_flow.csv`
describe the current preprocessing only; duplicate removal and study
screening have not been independently audited or completed.

## 6. Render the Quarto website

After installing Quarto CLI, run:

```powershell
quarto preview
```

This starts a local preview and watches for changes. To build the static site
for deployment, run:

```powershell
quarto render
```

The website home page is `index.qmd`; the other Quarto pages are in `site/`.
The rendered site is written to `site_outputs/`. For deployment, connect this
directory to a GitHub repository, review the ignored data paths, enable
GitHub Pages with the **GitHub Actions** source, and push to `main`. The
included workflow renders and deploys the site.

`_freeze/` caches executable-chunk results for Quarto's `freeze: auto`
setting, while `.quarto/` stores local project metadata and build caches.
Neither directory is website content; GitHub Actions renders the pages and
uploads only `site_outputs/`.

## 7. Search and PRISMA reporting limits

The documented Boolean query and the user's confirmation of English-language
and Computer Science subject/theme filters are recorded in
`site/methods.qmd` and `data/search_log.csv`. The saved project does not preserve exact
source-specific query syntax, search-history dates, or original result-hit
counts. Imported object sizes are provided as reference values but must not
be mislabeled as database hit counts.

The merged output has 2,310 records from source objects containing 2,570
imported rows. Do not report the difference as a verified duplicate count.
No record-level title/abstract or full-text screening log exists yet, so the
PRISMA screening and inclusion stages cannot be completed from the current
files. Retrieve and record those facts before writing final PRISMA totals.
