#!/usr/bin/env Rscript
# ---------------------------------------------------------------------------
# One-shot dependency install.   Rscript install/dependencies.R
# ---------------------------------------------------------------------------

if (!requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager", repos = "https://cloud.r-project.org")
}

cran <- c(
  # rendering
  "rmarkdown", "knitr", "yaml",
  # plotting. hexbin backs geom_hex() and viridisLite backs the viridis
  # scales; both are called indirectly, so they must be installed even
  # though no line of the workflow names them.
  "ggplot2", "hexbin", "viridisLite", "RColorBrewer",
  "pheatmap", "ggbeeswarm", "ggrepel",
  # ordination and distances
  "glmpca", "PoiClaClu"
)

bioc <- c(
  # containers and import. tximport, GenomicFeatures and txdbmaker are
  # pulled in by tximeta when it builds a TxDb from the annotation it
  # resolves; they are listed so a failure surfaces here, not mid-render.
  "SummarizedExperiment", "MatrixGenerics",
  "tximeta", "tximport", "GenomicFeatures", "txdbmaker",
  # modelling
  "DESeq2", "apeglm", "vsn", "IHW",
  # annotation
  "AnnotationDbi", "org.Hs.eg.db",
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
