# Search protocol

## Working title

**Learned Evaluation in Chess Engines**

The review studies how modern chess engines combine learned position evaluation with classical tree search or Monte Carlo Tree Search. The scope includes learned evaluators, policy-value networks, board representations, training data, and empirical engine evaluation.

## Review questions

1. Which learned evaluation approaches are used in chess engines?
2. How are chess positions represented for neural models?
3. How are learned evaluators integrated with alpha-beta search or MCTS?
4. Which datasets, training targets, and evaluation protocols are reported?
5. What trade-offs are reported between playing strength, inference efficiency, data requirements, and interpretability?

## Sources and access route

| Source | Route to try | Purpose |
|---|---|---|
| ScienceDirect | Direct at `sciencedirect.com`; use UVT access where required | Publisher search, article metadata, and full-text access |
| Web of Science | Direct at `webofscience.com` on the UVT network; otherwise e-nformation remote access | Citation-indexed literature and cited-reference chaining |
| Google Scholar / Scholar Labs | `scholar.google.com` and `scholar.google.com/scholar_labs/search` | Discovery and forward/backward citation checking; export only screened records |
| OpenAlex | `openalex.org` or the OpenAlex API | Open metadata, DOI matching, and reproducible broad search |
| Semantic Scholar | `semanticscholar.org` or its API | Related-paper discovery and citation graph |
| DBLP | `dblp.org` | Computer-science conference and proceedings metadata |

ScienceDirect and Web of Science may require institutional access. Export records through the supported interfaces rather than scraping. OpenAlex, Semantic Scholar, and DBLP are suitable for reproducible metadata collection and cross-checking.

## Search strings

Use title/abstract/keyword fields where the database supports them. Record the exact date, database, result count, and export format in a search log.

### Exact query used for the latest datasets

```text
(chess OR "computer chess" OR "chess engine")
AND
("neural network" OR "deep learning" OR "machine learning" OR NNUE OR AlphaZero OR Stockfish)
```

This exact query was used for the latest dataset exports. The keyword matrix
contains additional terms for conceptual classification and screening; those
terms were not added to this retrieval query.

### Supplementary architecture query

```text
(chess OR "chess engine*") AND (CNN OR convolutional OR residual OR "Squeeze-and-Excitation" OR NNUE OR "efficiently updatable")
```

### Supplementary landmark-method query

```text
(AlphaZero OR Stockfish OR "Leela Chess Zero" OR NNUE) AND chess
```

English-language and Computer Science subject/theme filters were applied at
each source website before downloading records. The saved files do not
preserve the exact source-specific query field syntax or the original hit
counts; see `data/search_log.csv` and verify the source search histories before
final reporting. The 2016--2025 period is the main analysis window; older
landmark papers may be retained as historical or theoretical background.

## Eligibility criteria

### Include

- English-language articles, peer-reviewed conference papers, and academic book chapters.
- Work published from 2016 through 2025 for the main evidence set.
- Work that studies chess engines, chess position evaluation, neural board representations, learned search, or an evaluation protocol for chess-playing agents.
- Landmark older work only when it defines a method needed to understand the field, such as minimax or alpha-beta pruning.

### Exclude

- Theses, dissertations, posters, slides, editorials, software pages, datasets, and patents.
- Non-English publications.
- Papers about games other than chess unless the chess method or result is explicitly analysed.
- Duplicate versions of the same work; retain the most authoritative published version.
- Pure chess-playing advice or chess pedagogy without an engine or computational method.

## Screening procedure

1. Export title, authors, year, venue, DOI, abstract, and database identifier from each source.
2. Merge exports by DOI; where DOI is absent, use normalized title plus first author and year.
3. Screen title and abstract against the criteria above.
4. Retrieve full text for potentially eligible records.
5. Record the reason for exclusion at full-text stage.
6. Rank included papers by direct relevance to learned evaluation, methodological detail, and influence on the field.
7. Keep no more than 50 records in the close-reading dataset.

## Data fields

The CSV files use: `record_id`, `title`, `authors`, `year`, `venue`, `publication_type`, `language`, `doi_or_url`, `source_database`, `search_query`, `screening_status`, `relevance`, and `notes`.

## Current dataset inventory

The current source-specific Bibliometrix objects contain the following
imported rows. These counts describe the saved objects, not source search-hit
counts:

| Source | Imported records |
|---|---:|
| OpenAlex | 770 |
| IEEE Xplore | 377 |
| ScienceDirect | 988 |
| Web of Science | 435 |
| **Total across source objects** | **2,570** |

The merged Bibliometrix object contains 2,310 records: 1,888 from
2016--2025, 420 earlier records, and two dated 2026. Duplicate decisions have
not been independently audited; do not present the difference between source
rows and merged rows as a verified duplicate count. The current object is
`data/databases/filteredForBibliometrix/mergedBibliometrixExport.RData`.

The current records are a candidate corpus, not a completed systematic
review. Verify query details against the raw exports, preserve raw exports,
and save record-level screening decisions before reporting final included
studies. No completed record-level screening file or refreshed close-reading
shortlist is claimed here.

The current merged object contains two records dated 2026. They are outside
the 2016--2025 evidence window and should be excluded from the primary
analysis, not removed from the preserved master object.

## Bibliometrix analysis

The current merged object is analyzed with Bibliometrix. The companion
`reports/bibliometrix_quality_analysis.tex` report records the selected analysis
options and reports annual production, keyword co-occurrence and thematic
analysis, thematic evolution, co-citation, and the three-fields relationship
among sources, authors, and keywords. These exploratory results should be
repeated after relevance screening and keyword normalization.

The reproducible script also creates `KW_COMBINED` and `KW_PROVENANCE` in
the analysis copy. The former combines terms from the available keyword text
fields; the latter records which original field supplied each term. Do not
describe `KW_COMBINED` as author keywords.

## Next actions after database searching

The four source objects are already assembled. Before expanding the search,
verify their exact query strings, dates, filters, and exports against the
source files. Any additional search in a specialist database should be logged
separately; do not combine retrieved-result counts with imported-object counts.

| Database | Search field and mapping |
|---|---|
| ScienceDirect | Advanced search across title, abstract, and keywords |
| Web of Science | `TS=(...)` |
| IEEE Xplore | Advanced search across title, abstract, and keywords |
| ACM Digital Library | Advanced search across title, abstract, and keywords |

For every database, save the raw export and add one row to the search log with
the exact query, date, filters, result count, and export format. Export at
least the title, authors, year, venue, DOI, abstract, author keywords, cited
references, affiliations, and country information when available.

Then apply this sequence:

1. **Merge** the current exports while preserving a `source_database` field.
2. **Normalize and deduplicate** by DOI. If DOI is missing, use normalized
   title plus first author and year. Keep the most authoritative published
   version and record the duplicate source.
3. **Apply the analysis window and document-type criteria**: analyze
   2016--2025 as the main window, and screen for eligible journal articles,
   peer-reviewed conference papers, and academic book chapters. English and
   Computer Science subject/theme filters were applied at each source before
   download; retain that fact in the search log and verify record metadata.
   Keep older landmark papers separately as background.
4. **Screen titles and abstracts** for direct relevance to learned chess
   evaluation, chess-engine search, board representation, or engine evaluation.
   Record an exclusion reason for every excluded record.
5. **Select the close-reading set**, up to 50 papers, using relevance,
   methodological detail, and influence. Regenerate the shortlist from the
   current merged object after screening; no completed shortlist is claimed.
6. **Recalculate all quantitative indicators** from the merged, deduplicated
   dataset: records by year, citations, mean citations, h-index, i10-index,
   authors, keywords, affiliations, countries, and document types.
7. **Report the screening flow**: records identified, duplicates removed,
   records screened, records excluded, full texts assessed, and studies
   included.

### Search-log fields to verify

For each current source export, record the exact search date, query, filters,
result count at retrieval, and export format from the saved source files or
database history. The imported-row counts above are not substitutes for those
search-log values. Do not invent missing counts; if a database is inaccessible,
report it as unavailable and explain the limitation.

Do not invent missing counts. If a database is inaccessible, report it as
unavailable and explain the resulting coverage limitation.
