#!/usr/bin/env Rscript
# ---------------------------------------------------------------------------
# One-shot dependency install.   Rscript install/dependencies.R
# ---------------------------------------------------------------------------

if (!requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager", repos = "https://cloud.r-project.org")
}

cran <- c(
  "rmarkdown", "knitr", "yaml",
  "ggplot2", "dplyr", "pheatmap", "RColorBrewer",
  "ggbeeswarm", "glmpca", "PoiClaClu", "magrittr", "hexbin", "viridisLite"
)

bioc <- c(
  # containers and import
  "SummarizedExperiment", "tximeta", "tximport",
  # modelling
  "DESeq2", "apeglm", "vsn", "IHW",
  # annotation
  "AnnotationDbi", "org.Hs.eg.db", "GenomicFeatures", "txdbmaker",
  # genomic plotting
  "Gviz",
  # batch-effect removal
  "sva", "RUVSeq",
  # example data
  "airway", "fission"
)

missing_cran <- setdiff(cran, rownames(installed.packages()))
missing_bioc <- setdiff(bioc, rownames(installed.packages()))

if (length(missing_cran)) {
  message("Installing CRAN packages: ", paste(missing_cran, collapse = ", "))
  install.packages(missing_cran, repos = "https://cloud.r-project.org")
}
if (length(missing_bioc)) {
  message("Installing Bioconductor packages: ", paste(missing_bioc, collapse = ", "))
  BiocManager::install(missing_bioc, update = FALSE, ask = FALSE)
}

# ---------------------------------------------------------------------------
# Report what is actually loadable, so a partial install is obvious
# ---------------------------------------------------------------------------
all_pkgs <- c(cran, bioc)
ok <- vapply(all_pkgs, requireNamespace, logical(1), quietly = TRUE)

cat("\n", strrep("-", 58), "\n", sep = "")
for (p in all_pkgs) {
  cat(sprintf("  %-24s %s\n", p,
              if (ok[[p]]) as.character(packageVersion(p)) else "NOT AVAILABLE"))
}
cat(strrep("-", 58), "\n", sep = "")

if (any(!ok)) {
  cat("\nMissing: ", paste(all_pkgs[!ok], collapse = ", "), "\n")
  cat("Gviz, RUVSeq and sva need system libraries (libxml2, libcurl, ",
      "libpng). On Debian/Ubuntu:\n",
      "  sudo apt-get install libxml2-dev libcurl4-openssl-dev ",
      "libssl-dev libpng-dev\n", sep = "")
  quit(status = 1)
}
cat("\nAll dependencies present. Render with:\n",
    "  Rscript -e 'rmarkdown::render(\"analysis/rnaseq-gene-pipeline.Rmd\")'\n")
