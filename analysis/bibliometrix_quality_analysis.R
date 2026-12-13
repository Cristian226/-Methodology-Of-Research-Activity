library(bibliometrix)
library(ggplot2)
library(igraph)
library(grid)

script_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
if (length(script_arg) != 1L) {
  stop("Run this file with Rscript so its project directory can be determined.")
}
root <- dirname(dirname(normalizePath(sub("^--file=", "", script_arg[[1]]))))
input <- file.path(
  root,
  "data/databases/filteredForBibliometrix/mergedBibliometrixExport.RData"
)
output <- file.path(root, "outputs/figures")
results_dir <- file.path(root, "outputs/tables")
dir.create(output, recursive = TRUE, showWarnings = FALSE)
dir.create(results_dir, recursive = TRUE, showWarnings = FALSE)

required_packages <- c("bibliometrix", "ggplot2", "igraph", "plotly")
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages) > 0) {
  stop(
    "Install required R packages before running this analysis: ",
    paste(missing_packages, collapse = ", ")
  )
}
if (!file.exists(input)) {
  stop(
    "Protected input file not found: ", input,
    "\nObtain the authorized merged Bibliometrix export and place it at this path."
  )
}

e <- new.env()
load(input, envir = e)
M <- e$M
merged_object_rows <- nrow(M)

# Preserve original database provenance and restore references retained in CR_raw.
M$DB <- ifelse(
  is.na(M$DB_Original) | !nzchar(M$DB_Original),
  M$DB,
  M$DB_Original
)
M$CR <- as.character(M$CR_raw)
M$CR[is.na(M$CR) | M$CR == "NA" | !nzchar(trimws(M$CR))] <- NA_character_
M$PY <- as.numeric(M$PY)
all_years <- M$PY

M <- M[
  !is.na(M$PY) & M$PY >= 2016 & M$PY <= 2025,
]
if (nrow(M) == 0L) {
  stop("No records fall in the configured 2016-2025 analysis window.")
}
corpus_flow <- data.frame(
  Stage = c(
    "Rows in merged source object",
    "Records in 2016-2025 window",
    "Records before 2016",
    "Records after 2025",
    "Records with missing publication year"
  ),
  Records = c(
    merged_object_rows,
    nrow(M),
    sum(!is.na(all_years) & all_years < 2016),
    sum(!is.na(all_years) & all_years > 2025),
    sum(is.na(all_years))
  )
)
write.csv(
  corpus_flow,
  file.path(results_dir, "corpus_flow.csv"),
  row.names = FALSE
)

normalize_keyword_terms <- function(value) {
  value <- as.character(value)
  if (
    is.na(value) ||
      !nzchar(trimws(value)) ||
      toupper(trimws(value)) == "NA"
  ) {
    return(character())
  }

  terms <- toupper(trimws(
    strsplit(value, "[;|]", perl = TRUE)[[1]]
  ))
  terms <- gsub("\\s+", " ", terms)
  terms <- terms[nzchar(terms) & terms != "NA"]
  terms[terms == "NEURAL NETWORK"] <- "NEURAL NETWORKS"
  terms[terms == "CONVOLUTIONAL NEURAL NETWORK"] <-
    "CONVOLUTIONAL NEURAL NETWORKS"
  terms[terms %in% c("MCTS", "MONTE CARLO TREE")] <-
    "MONTE CARLO TREE SEARCH"
  terms[terms == "ALPHA BETA PRUNING"] <- "ALPHA-BETA PRUNING"
  terms[terms == "CHESS ENGINES"] <- "CHESS ENGINE"
  terms <- unique(terms[nzchar(terms)])

  terms
}

normalize_keywords <- function(value) {
  terms <- normalize_keyword_terms(value)
  if (length(terms) == 0) {
    return(NA_character_)
  }
  paste(terms, collapse = "; ")
}

M$DE <- vapply(as.character(M$DE), normalize_keywords, character(1))

keyword_fields <- intersect(c("DE", "ID", "Keyword"), names(M))
combined_keywords <- lapply(seq_len(nrow(M)), function(i) {
  terms_by_field <- lapply(
    keyword_fields,
    function(field) normalize_keyword_terms(M[[field]][i])
  )
  names(terms_by_field) <- keyword_fields

  if ("KW_Merged" %in% names(M)) {
    # KW_Merged can repeat DE and ID, so retain only terms not found there.
    merged_terms <- normalize_keyword_terms(M$KW_Merged[i])
    existing_terms <- unique(unlist(terms_by_field, use.names = FALSE))
    merged_only_terms <- setdiff(merged_terms, existing_terms)
    if (length(merged_only_terms) > 0) {
      terms_by_field$KW_Merged <- merged_only_terms
    }
  }

  all_terms <- unique(unlist(terms_by_field, use.names = FALSE))
  provenance <- unlist(
    Map(
      function(field, terms) {
        if (length(terms) == 0) {
          return(character())
        }
        paste0(field, "::", terms)
      },
      names(terms_by_field),
      terms_by_field
    ),
    use.names = FALSE
  )

  list(
    combined = if (length(all_terms) > 0) {
      paste(all_terms, collapse = "; ")
    } else {
      NA_character_
    },
    provenance = if (length(provenance) > 0) {
      paste(provenance, collapse = "; ")
    } else {
      NA_character_
    }
  )
})
M$KW_COMBINED <- vapply(
  combined_keywords,
  `[[`,
  character(1),
  "combined"
)
M$KW_PROVENANCE <- vapply(
  combined_keywords,
  `[[`,
  character(1),
  "provenance"
)

M_keywords <- M[
  !is.na(M$DE) & nzchar(M$DE) & M$DE != "NA",
]

save(
  M,
  file = file.path(
    root,
    "data/databases/filteredForBibliometrix/analysisReady_2016_2025.RData"
  )
)

analysis <- biblioAnalysis(M, sep = ";")
analysis_summary <- summary(analysis, k = 10, pause = FALSE)
print(analysis_summary)

cat("\nStored source labels in the analysis window\n")
print(table(M$DB, useNA = "ifany"))

cat("\nCombined keyword coverage by source\n")
print(
  source_keyword_coverage <- aggregate(
    cbind(
      records = rep(1L, nrow(M)),
      has_DE = as.integer(!is.na(M$DE)),
      has_ID = as.integer(!is.na(M$ID) & M$ID != "NA"),
      has_OpenAlex_Keyword = as.integer(
        !is.na(M$Keyword) & M$Keyword != "NA"
      ),
      has_KW_Merged = as.integer(
        !is.na(M$KW_Merged) & M$KW_Merged != "NA"
      ),
      has_KW_COMBINED = as.integer(!is.na(M$KW_COMBINED))
    ),
    by = list(source = M$DB),
    FUN = sum
  ),
  row.names = FALSE
)
write.csv(
  source_keyword_coverage,
  file.path(results_dir, "keyword_coverage_by_source.csv"),
  row.names = FALSE,
  na = ""
)

combined_term_rows <- lapply(which(!is.na(M$KW_COMBINED)), function(i) {
  terms <- unique(strsplit(M$KW_COMBINED[[i]], "; ", fixed = TRUE)[[1]])
  data.frame(
    Keyword = terms,
    DB = M$DB[[i]],
    stringsAsFactors = FALSE
  )
})
combined_term_data <- do.call(rbind, combined_term_rows)
combined_term_counts <- aggregate(
  DB ~ Keyword,
  data = combined_term_data,
  FUN = length
)
names(combined_term_counts)[2] <- "Records"
combined_term_sources <- aggregate(
  DB ~ Keyword,
  data = combined_term_data,
  FUN = function(x) length(unique(x))
)
names(combined_term_sources)[2] <- "Sources"
combined_term_counts <- merge(
  combined_term_counts,
  combined_term_sources,
  by = "Keyword",
  all = TRUE
)
combined_term_counts <- combined_term_counts[
  order(combined_term_counts$Records, decreasing = TRUE),
]
combined_term_counts <- head(combined_term_counts, 50)
write.csv(
  combined_term_counts,
  file.path(results_dir, "combined_keyword_frequency.csv"),
  row.names = FALSE
)
combined_top_terms <- head(combined_term_counts, 20)
combined_frequency_plot <- ggplot(
  combined_top_terms,
  aes(x = reorder(Keyword, Records), y = Records)
) +
  geom_col(fill = "#506a91") +
  coord_flip() +
  labs(
    x = NULL,
    y = "Records",
    title = "Most frequent combined keywords",
    subtitle = "Normalized terms from available keyword fields"
  ) +
  theme_minimal(base_size = 10)
ggsave(
  file.path(output, "combined_keyword_frequency.pdf"),
  combined_frequency_plot,
  width = 8,
  height = 6
)
ggsave(
  file.path(output, "combined_keyword_frequency.png"),
  combined_frequency_plot,
  width = 8,
  height = 6,
  dpi = 180
)

environment_info <- data.frame(
  Component = c("R", required_packages),
  Version = c(
    paste(R.version$major, R.version$minor, sep = "."),
    vapply(
      required_packages,
      function(package) as.character(packageVersion(package)),
      character(1)
    )
  )
)
write.csv(
  environment_info,
  file.path(results_dir, "environment.csv"),
  row.names = FALSE
)
writeLines(
  trimws(capture.output(sessionInfo()), which = "right"),
  file.path(results_dir, "session_info.txt")
)

tc <- suppressWarnings(as.numeric(M$TC))
cat("\nCitation-field audit\n")
print(c(
  total = sum(tc, na.rm = TRUE),
  mean = mean(tc, na.rm = TRUE),
  median = median(tc, na.rm = TRUE),
  citations_equal_to_year = sum(tc == M$PY, na.rm = TRUE)
))

keyword_records_by_period <- c(
  `2016-2018` = sum(M_keywords$PY <= 2018),
  `2019-2021` = sum(M_keywords$PY >= 2019 & M_keywords$PY <= 2021),
  `2022-2025` = sum(M_keywords$PY >= 2022)
)
cat("\nAuthor-keyword records by thematic-evolution period\n")
print(keyword_records_by_period)

years <- as.data.frame(table(factor(M$PY, levels = 2016:2025)))
names(years) <- c("Year", "Documents")
years$Year <- as.integer(as.character(years$Year))
years$Documents <- as.integer(years$Documents)
write.csv(
  years,
  file.path(results_dir, "annual_production.csv"),
  row.names = FALSE
)

p <- ggplot(years, aes(Year, Documents)) +
  geom_col(fill = "#3465a4") +
  geom_text(aes(label = Documents), vjust = -0.35, size = 3) +
  scale_x_continuous(breaks = 2016:2025) +
  labs(
    x = "Publication year",
    y = "Records",
    title = "Annual production, 2016–2025"
  ) +
  theme_minimal(base_size = 11) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
ggsave(file.path(output, "annual_production.pdf"), p, width = 7.5, height = 4.2)
ggsave(
  file.path(output, "annual_production.png"),
  p,
  width = 7.5,
  height = 4.2,
  dpi = 180
)

fields <- intersect(
  c(
    "AU", "TI", "SO", "PY", "AB", "DE", "ID", "KW_COMBINED",
    "C1", "DI", "TC", "CR"
  ),
  names(M)
)
completeness <- data.frame(
  Field = fields,
  Records_present = sapply(
    M[fields],
    function(x) sum(
      !is.na(x) &
        nzchar(trimws(as.character(x))) &
        as.character(x) != "NA"
    )
  )
)
completeness$Completeness <- completeness$Records_present / nrow(M)
write.csv(
  completeness,
  file.path(results_dir, "metadata_completeness.csv"),
  row.names = FALSE
)
completeness$Field <- factor(
  completeness$Field,
  levels = rev(completeness$Field)
)

p <- ggplot(completeness, aes(Completeness, Field)) +
  geom_col(fill = "#4b8f8c") +
  geom_text(
    aes(label = sprintf("%.0f%%", 100 * Completeness)),
    hjust = -0.15,
    size = 3
  ) +
  scale_x_continuous(
    limits = c(0, 1.08),
    labels = function(x) paste0(round(100 * x), "%")
  ) +
  labs(
    x = "Records with a non-empty value",
    y = NULL,
    title = "Metadata completeness in the analysis window"
  ) +
  theme_minimal(base_size = 11)
ggsave(
  file.path(output, "metadata_completeness.pdf"),
  p,
  width = 7,
  height = 4.5
)
ggsave(
  file.path(output, "metadata_completeness.png"),
  p,
  width = 7,
  height = 4.5,
  dpi = 180
)

thematic_map <- thematicMap(
  M_keywords,
  field = "DE",
  n = 100,
  minfreq = 8,
  stemming = FALSE,
  size = 0.5,
  n.labels = 2,
  community.repulsion = 0,
  seed = 1234
)
ggsave(
  file.path(output, "thematic_map.pdf"),
  thematic_map$map,
  width = 8,
  height = 6
)
ggsave(
  file.path(output, "thematic_map.png"),
  thematic_map$map,
  width = 8,
  height = 6,
  dpi = 180
)

# Bibliometrix returns an htmlwidget, so render its Sankey data statically for LaTeX.
three_fields_widget <- plotly::plotly_build(
  threeFieldsPlot(M, fields = c("PY", "AU", "DE"), n = c(8, 10, 12))
)
sankey <- three_fields_widget$x$data[[1]]
nodes <- data.frame(
  id = seq_along(sankey$node$label),
  label = sankey$node$label,
  axis = match(sankey$node$x, sort(unique(sankey$node$x))),
  color = sankey$node$color,
  stringsAsFactors = FALSE
)
links <- data.frame(
  from = as.integer(sankey$link$source) + 1L,
  to = as.integer(sankey$link$target) + 1L,
  weight = as.numeric(sankey$link$value)
)
nodes$out_flow <- vapply(
  nodes$id,
  function(id) sum(links$weight[links$from == id]),
  numeric(1)
)
nodes$in_flow <- vapply(
  nodes$id,
  function(id) sum(links$weight[links$to == id]),
  numeric(1)
)
nodes$capacity <- pmax(nodes$out_flow, nodes$in_flow)
nodes$x <- nodes$axis
nodes$top <- nodes$bottom <- nodes$center <- NA_real_

for (axis in sort(unique(nodes$axis))) {
  index <- which(nodes$axis == axis)
  gap <- min(0.012, 0.04 / length(index))
  heights <- (0.92 - gap * (length(index) - 1)) *
    nodes$capacity[index] / sum(nodes$capacity[index])
  cursor <- 0.96
  for (i in seq_along(index)) {
    node_index <- index[i]
    nodes$top[node_index] <- cursor
    nodes$bottom[node_index] <- cursor - heights[i]
    nodes$center[node_index] <-
      (nodes$top[node_index] + nodes$bottom[node_index]) / 2
    cursor <- nodes$bottom[node_index] - gap
  }
}

nodes$height <- nodes$top - nodes$bottom
links$y0 <- links$y1 <- NA_real_
for (id in unique(links$from)) {
  edge_index <- which(links$from == id)
  edge_index <- edge_index[
    order(nodes$center[match(links$to[edge_index], nodes$id)])
  ]
  node_index <- match(id, nodes$id)
  scale <- nodes$capacity[node_index] / nodes$height[node_index]
  cursor <- nodes$top[node_index]
  for (edge in edge_index) {
    edge_height <- links$weight[edge] / scale
    links$y0[edge] <- cursor - edge_height / 2
    cursor <- cursor - edge_height
  }
}
for (id in unique(links$to)) {
  edge_index <- which(links$to == id)
  edge_index <- edge_index[
    order(nodes$center[match(links$from[edge_index], nodes$id)])
  ]
  node_index <- match(id, nodes$id)
  scale <- nodes$capacity[node_index] / nodes$height[node_index]
  cursor <- nodes$top[node_index]
  for (edge in edge_index) {
    edge_height <- links$weight[edge] / scale
    links$y1[edge] <- cursor - edge_height / 2
    cursor <- cursor - edge_height
  }
}

nodes$label_plot <- vapply(
  nodes$label,
  function(label) paste(strwrap(label, width = 20), collapse = "\n"),
  character(1)
)
nodes$label_x <- ifelse(nodes$axis == 1, 0.92, nodes$x + 0.08)
nodes$label_hjust <- ifelse(nodes$axis == 1, 1, 0)
links$x0 <- nodes$x[match(links$from, nodes$id)] + 0.045
links$x1 <- nodes$x[match(links$to, nodes$id)] - 0.045
axis_headers <- data.frame(
  x = 1:3,
  label = c("Publication year", "Author", "Author keyword")
)

three_fields_plot <- ggplot() +
  geom_curve(
    data = links,
    aes(x = x0, y = y0, xend = x1, yend = y1, linewidth = weight),
    curvature = 0.3,
    colour = "#64748b",
    alpha = 0.35
  ) +
  geom_rect(
    data = nodes,
    aes(
      xmin = x - 0.045,
      xmax = x + 0.045,
      ymin = bottom,
      ymax = top,
      fill = color
    ),
    colour = "white",
    linewidth = 0.25
  ) +
  geom_text(
    data = nodes,
    aes(x = label_x, y = center, label = label_plot, hjust = label_hjust),
    size = 2.6,
    lineheight = 0.9
  ) +
  geom_text(
    data = axis_headers,
    aes(x = x, y = 1.03, label = label),
    fontface = "bold",
    size = 3.2
  ) +
  scale_fill_identity() +
  scale_linewidth(range = c(0.15, 2), trans = "sqrt", guide = "none") +
  scale_y_continuous(limits = c(0, 1.08), expand = expansion(mult = 0)) +
  coord_cartesian(xlim = c(0.65, 4.1), clip = "off") +
  labs(
    title = "Three-field synthesis",
    subtitle = "Publication year, author, and author keyword",
    x = NULL,
    y = NULL,
    caption = "Link width represents the number of records connecting each pair."
  ) +
  theme_void(base_size = 10) +
  theme(
    plot.title = element_text(face = "bold"),
    plot.subtitle = element_text(size = 9),
    plot.caption = element_text(hjust = 0, size = 8),
    plot.margin = margin(12, 45, 12, 45)
  )
ggsave(
  file.path(output, "three_fields.pdf"),
  three_fields_plot,
  width = 10,
  height = 6
)
ggsave(
  file.path(output, "three_fields.png"),
  three_fields_plot,
  width = 10,
  height = 6,
  dpi = 180
)

keyword_matrix <- as.matrix(
  biblioNetwork(
    M_keywords,
    analysis = "co-occurrences",
    network = "author_keywords",
    n = 30,
    sep = ";"
  )
)
diag(keyword_matrix) <- 0
keyword_edges <- which(upper.tri(keyword_matrix) & keyword_matrix > 0, arr.ind = TRUE)
keyword_edge_table <- data.frame(
  Keyword1 = rownames(keyword_matrix)[keyword_edges[, 1]],
  Keyword2 = colnames(keyword_matrix)[keyword_edges[, 2]],
  Weight = keyword_matrix[keyword_edges]
)
keyword_edge_table <- keyword_edge_table[
  order(keyword_edge_table$Weight, decreasing = TRUE),
]
cat("\nStrongest author-keyword co-occurrence links\n")
print(head(keyword_edge_table, 10), row.names = FALSE)

save_keyword_network <- function(dataset, prefix, title) {
  matrix <- as.matrix(
    biblioNetwork(
      dataset,
      analysis = "co-occurrences",
      network = "author_keywords",
      n = 30,
      sep = ";"
    )
  )
  diag(matrix) <- 0
  graph <- graph_from_adjacency_matrix(
    matrix,
    mode = "undirected",
    weighted = TRUE,
    diag = FALSE
  )
  graph <- delete_vertices(graph, which(degree(graph) == 0))
  strength_values <- strength(graph, weights = E(graph)$weight)
  selected_terms <- names(sort(strength_values, decreasing = TRUE))[
    seq_len(min(20, vcount(graph)))
  ]
  graph <- induced_subgraph(graph, selected_terms)
  clusters <- cluster_louvain(graph, weights = E(graph)$weight)
  palette <- grDevices::hcl.colors(max(membership(clusters)), "Set 2")
  set.seed(1234)
  layout <- layout_with_fr(graph)

  draw_network <- function() {
    plot(
      graph,
      layout = layout,
      vertex.color = palette[membership(clusters)],
      vertex.size = 4 + 3 * log1p(
        strength(graph, weights = E(graph)$weight)
      ),
      vertex.label = V(graph)$name,
      vertex.label.cex = 0.65,
      vertex.label.color = "#222222",
      edge.width = 0.3 + log1p(E(graph)$weight),
      edge.color = adjustcolor("#777777", alpha.f = 0.45),
      main = title
    )
  }

  pdf(file.path(output, paste0(prefix, ".pdf")), width = 8.5, height = 7)
  draw_network()
  dev.off()

  png(
    file.path(output, paste0(prefix, ".png")),
    width = 1530,
    height = 1260,
    res = 180
  )
  draw_network()
  dev.off()
}

save_keyword_network(
  M_keywords,
  "keyword_network",
  "Author-keyword co-occurrence network (top 20 terms)"
)

reference_matrix <- as.matrix(
  biblioNetwork(
    M,
    analysis = "co-citation",
    network = "references",
    n = 30,
    sep = ";"
  )
)
cat("\nReference co-citation matrix\n")
print(c(
  references_with_nonzero_links = sum(rowSums(reference_matrix) > 0),
  nonzero_matrix_cells = sum(reference_matrix > 0)
))
cat("\nMost connected cited references in the selected co-citation matrix\n")
print(head(sort(rowSums(reference_matrix), decreasing = TRUE), 10))

evolution <- thematicEvolution(
  M_keywords,
  field = "DE",
  years = c(2018, 2021),
  n = 100,
  minFreq = 5,
  stemming = FALSE,
  n.labels = 2,
  seed = 1234
)
nodes <- as.data.frame(evolution$Nodes)
nodes$topic <- sub("--[0-9]{4}-[0-9]{4}$", "", nodes$label)
nodes$x <- as.integer(nodes$slice)
nodes$y <- ave(nodes$freq, nodes$x, FUN = function(x) rev(seq_along(x)))

edges <- as.data.frame(evolution$Edges)
edges$x0 <- nodes$x[match(edges$from, nodes$id)]
edges$y0 <- nodes$y[match(edges$from, nodes$id)]
edges$x1 <- nodes$x[match(edges$to, nodes$id)]
edges$y1 <- nodes$y[match(edges$to, nodes$id)]
edges <- edges[edges$Inc_Weighted >= 0.2, ]

p <- ggplot() +
  geom_curve(
    data = edges,
    aes(
      x = x0,
      y = y0,
      xend = x1,
      yend = y1,
      linewidth = Inc_Weighted
    ),
    curvature = 0.18,
    colour = "#8c98a4",
    alpha = 0.55,
    arrow = grid::arrow(length = unit(0.07, "inches"), type = "closed")
  ) +
  geom_label(
    data = nodes,
    aes(x = x, y = y, label = topic, fill = group),
    size = 2.7,
    linewidth = 0.15,
    show.legend = FALSE
  ) +
  scale_fill_manual(
    values = c(
      "2016-2018" = "#d9e8f5",
      "2019-2021" = "#e5f1dd",
      "2022-2025" = "#f6e5d3"
    )
  ) +
  scale_x_continuous(
    breaks = 1:3,
    labels = c("2016–2018", "2019–2021", "2022–2025"),
    limits = c(0.65, 3.35)
  ) +
  scale_y_continuous(limits = c(0, max(nodes$y) + 1), breaks = NULL) +
  scale_linewidth(range = c(0.25, 1.3), guide = "none") +
  labs(
    title = "Thematic evolution from author keywords",
    x = NULL,
    y = NULL,
    caption = paste(
      "Selected links: Bibliometrix inclusion weight >= 0.20;",
      "line width is proportional to inclusion weight."
    )
  ) +
  theme_minimal(base_size = 10) +
  theme(
    panel.grid = element_blank(),
    axis.text.y = element_blank(),
    axis.text.x = element_text(face = "bold"),
    plot.caption = element_text(hjust = 0, size = 8)
  )
ggsave(
  file.path(output, "thematic_evolution.pdf"),
  p,
  width = 11,
  height = 6
)
ggsave(
  file.path(output, "thematic_evolution.png"),
  p,
  width = 11,
  height = 6,
  dpi = 180
)

has_combined_keywords <- !is.na(M$KW_COMBINED)
provenance_matches <- vapply(
  which(has_combined_keywords),
  function(i) {
    combined_terms <- strsplit(M$KW_COMBINED[[i]], "; ", fixed = TRUE)[[1]]
    provenance_terms <- strsplit(
      M$KW_PROVENANCE[[i]],
      "; ",
      fixed = TRUE
    )[[1]]
    provenance_terms <- sub("^[^:]+::", "", provenance_terms)
    setequal(combined_terms, provenance_terms)
  },
  logical(1)
)
if (!all(provenance_matches)) {
  stop("Some combined keyword terms do not have matching field provenance.")
}

cat(
  "\nCombined keywords present in ",
  sum(has_combined_keywords),
  " of ",
  nrow(M),
  " in-window records.\n",
  sep = ""
)
cat("\nGenerated aggregate tables in: ", results_dir, "\n", sep = "")
cat("Generated figures in: ", output, "\n", sep = "")
