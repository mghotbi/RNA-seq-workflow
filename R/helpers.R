# ---------------------------------------------------------------------------
# Small helpers used by the vignette and reusable from the console.
#   source("R/helpers.R")
# Nothing here wraps DESeq2's statistics - these are convenience functions
# for assembling inputs and formatting outputs.
# ---------------------------------------------------------------------------

#' Build and validate a tximeta coldata table
#'
#' @param quant_dir Directory holding one subdirectory per sample.
#' @param sample_info data.frame with a column of sample names plus any
#'   experimental covariates. Must contain `name_col`.
#' @param name_col Column of `sample_info` holding the sample/run identifiers.
#' @return `sample_info` with `names` and `files` columns, validated.
build_coldata <- function(quant_dir, sample_info, name_col = "names") {
  stopifnot(dir.exists(quant_dir),
            is.data.frame(sample_info),
            name_col %in% colnames(sample_info))

  sample_info$names <- as.character(sample_info[[name_col]])
  sample_info$files <- file.path(quant_dir, sample_info$names, "quant.sf")

  # salmon output is sometimes gzipped to save space; accept either
  gz <- paste0(sample_info$files, ".gz")
  sample_info$files <- ifelse(file.exists(sample_info$files),
                              sample_info$files,
                              ifelse(file.exists(gz), gz, sample_info$files))

  missing <- sample_info$names[!file.exists(sample_info$files)]
  if (length(missing)) {
    stop("no quant.sf found for: ", paste(missing, collapse = ", "),
         "\nlooked under: ", quant_dir, call. = FALSE)
  }
  if (anyDuplicated(sample_info$names)) {
    stop("duplicated sample names in coldata", call. = FALSE)
  }
  sample_info
}


#' Filter low-count genes using the smallest group size
#'
#' @param dds A DESeqDataSet.
#' @param min_count Count a sample must reach to be counted (default 10).
#' @param group Column of colData defining the groups; if NULL, uses 2.
#' @return The filtered DESeqDataSet, with the decision reported.
filter_low_counts <- function(dds, min_count = 10, group = NULL) {
  n <- if (is.null(group)) 2L else min(table(SummarizedExperiment::colData(dds)[[group]]))
  keep <- rowSums(DESeq2::counts(dds) >= min_count) >= n
  message(sprintf("retaining %d of %d genes (count >= %d in >= %d samples)",
                  sum(keep), length(keep), min_count, n))
  dds[keep, ]
}


#' Attach gene symbols and Entrez IDs to a results table
#'
#' Strips the Ensembl version suffix before mapping, which is the usual
#' reason this step silently returns all NA.
#'
#' @param res A DESeqResults object or data.frame with Ensembl rownames.
#' @param orgdb An OrgDb, e.g. org.Hs.eg.db.
annotate_results <- function(res, orgdb) {
  ens <- sub("\\..*$", "", rownames(res))
  res$symbol <- AnnotationDbi::mapIds(orgdb, keys = ens, column = "SYMBOL",
                                      keytype = "ENSEMBL", multiVals = "first")
  res$entrez <- AnnotationDbi::mapIds(orgdb, keys = ens, column = "ENTREZID",
                                      keytype = "ENSEMBL", multiVals = "first")
  hit <- mean(!is.na(res$symbol))
  if (hit < 0.5) {
    warning(sprintf("only %.0f%% of IDs mapped - is the OrgDb the right organism?",
                    100 * hit), call. = FALSE)
  }
  res
}


#' Tidy a DESeq2 results table for export
#'
#' @param res A DESeqResults object.
#' @param fdr Adjusted p-value cutoff used for the `significant` flag.
#' @param shrunk Optional lfcShrink() output; its LFCs are added alongside.
tidy_results <- function(res, fdr = 0.05, shrunk = NULL) {
  out <- data.frame(
    gene_id = rownames(res),
    as.data.frame(res)[, intersect(
      c("symbol", "entrez", "baseMean", "log2FoldChange", "lfcSE",
        "stat", "pvalue", "padj"), colnames(res))],
    row.names = NULL,
    check.names = FALSE
  )
  if (!is.null(shrunk)) {
    out$log2FoldChange_shrunk <- shrunk$log2FoldChange[match(out$gene_id,
                                                             rownames(shrunk))]
  }
  out$significant <- !is.na(out$padj) & out$padj < fdr
  out$direction <- ifelse(!out$significant, "ns",
                          ifelse(out$log2FoldChange > 0, "up", "down"))
  out[order(out$pvalue, na.last = TRUE), ]
}


#' Volcano plot
#'
#' @param res A DESeqResults object (shrunken LFCs preferred).
#' @param fdr Adjusted p-value cutoff.
#' @param lfc Absolute log2 fold-change cutoff for labelling.
#' @param label_n Number of top genes to label; needs a `symbol` column.
plot_volcano <- function(res, fdr = 0.05, lfc = 1, label_n = 15) {
  d <- as.data.frame(res)
  d <- d[!is.na(d$padj), ]
  d$class <- ifelse(d$padj >= fdr, "ns",
                    ifelse(d$log2FoldChange >= lfc, "up",
                           ifelse(d$log2FoldChange <= -lfc, "down", "sig")))

  p <- ggplot2::ggplot(d, ggplot2::aes(log2FoldChange, -log10(padj))) +
    ggplot2::geom_point(ggplot2::aes(colour = class), size = 1.1, alpha = 0.6) +
    ggplot2::scale_colour_manual(values = c(ns = "grey80", sig = "grey45",
                                            up = "#DD8452", down = "#4C72B0")) +
    ggplot2::geom_hline(yintercept = -log10(fdr), linetype = 2,
                        colour = "grey50", linewidth = 0.3) +
    ggplot2::geom_vline(xintercept = c(-lfc, lfc), linetype = 2,
                        colour = "grey50", linewidth = 0.3) +
    ggplot2::labs(x = expression(log[2]~fold~change),
                  y = expression(-log[10]~adjusted~italic(p)),
                  colour = NULL)

  if (label_n > 0 && "symbol" %in% colnames(d) &&
      requireNamespace("ggrepel", quietly = TRUE)) {
    top <- d[order(d$padj), ][seq_len(min(label_n, nrow(d))), ]
    p <- p + ggrepel::geom_text_repel(
      data = top, ggplot2::aes(label = symbol),
      size = 3, max.overlaps = Inf, colour = "grey20"
    )
  }
  p
}
