#' @keywords internal
#' @importFrom rlang .data
"_PACKAGE"

#' Build and validate a sample table for tximeta
#'
#' Assembles the `names` and `files` columns that [tximeta::tximeta()]
#' requires, checks that every quantification file is actually on disk, and
#' fails early with the offending sample names rather than part-way through an
#' import.
#'
#' Accepts either `quant.sf` or `quant.sf.gz`, since salmon output is often
#' gzipped to save space.
#'
#' @param quant_dir Directory holding one subdirectory per sample.
#' @param sample_info A data frame with one row per sample: the column named
#'   by `name_col`, plus any experimental covariates you want available to the
#'   design formula.
#' @param name_col Name of the column in `sample_info` holding the sample or
#'   run identifiers. Defaults to `"names"`.
#'
#' @return `sample_info` with `names` and `files` columns added, ready to pass
#'   to [tximeta::tximeta()].
#'
#' @examples
#' # a throwaway quantification directory
#' qd <- file.path(tempdir(), "quants")
#' dir.create(file.path(qd, "S1"), recursive = TRUE, showWarnings = FALSE)
#' dir.create(file.path(qd, "S2"), recursive = TRUE, showWarnings = FALSE)
#' writeLines("placeholder", file.path(qd, "S1", "quant.sf"))
#' writeLines("placeholder", file.path(qd, "S2", "quant.sf"))
#'
#' info <- data.frame(run = c("S1", "S2"), dex = c("untrt", "trt"))
#' build_coldata(qd, info, name_col = "run")
#'
#' @export
build_coldata <- function(quant_dir, sample_info, name_col = "names") {
  stopifnot(dir.exists(quant_dir),
            is.data.frame(sample_info),
            name_col %in% colnames(sample_info))

  sample_info$names <- as.character(sample_info[[name_col]])
  sample_info$files <- file.path(quant_dir, sample_info$names, "quant.sf")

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
#' Keeps genes reaching `min_count` in at least as many samples as the
#' smallest experimental group. Filtering on the smallest group rather than a
#' fixed fraction means a gene expressed only in the smaller condition is
#' retained, which a blanket "expressed in half the samples" rule would
#' discard.
#'
#' @param dds A [DESeq2::DESeqDataSet-class] object.
#' @param min_count Count a sample must reach to be counted. Defaults to 10,
#'   a reasonable choice for bulk RNA-seq.
#' @param group Column of `colData(dds)` defining the experimental groups. If
#'   `NULL`, a threshold of two samples is used.
#'
#' @return The filtered `DESeqDataSet`, with the decision reported as a
#'   message.
#'
#' @seealso [DESeq2::DESeq()]
#' @export
filter_low_counts <- function(dds, min_count = 10, group = NULL) {
  n <- if (is.null(group)) {
    2L
  } else {
    min(table(SummarizedExperiment::colData(dds)[[group]]))
  }
  keep <- rowSums(DESeq2::counts(dds) >= min_count) >= n
  message(sprintf("retaining %d of %d genes (count >= %d in >= %d samples)",
                  sum(keep), length(keep), min_count, n))
  dds[keep, ]
}


#' Attach gene symbols and Entrez identifiers to a results table
#'
#' Strips the Ensembl version suffix before mapping. Forgetting to do so is
#' the usual reason this step silently returns all `NA`: the annotation
#' database keys on the unversioned identifier.
#'
#' Warns when fewer than half the identifiers map, which normally means the
#' `OrgDb` is for the wrong organism.
#'
#' @param res A `DESeqResults` object, or any data frame whose row names are
#'   Ensembl gene identifiers.
#' @param orgdb An `OrgDb` object, for example `org.Hs.eg.db::org.Hs.eg.db`.
#'
#' @return `res` with `symbol` and `entrez` columns added.
#'
#' @seealso [AnnotationDbi::mapIds()]
#' @export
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
#' Converts a `DESeqResults` object into a plain data frame with the gene
#' identifier as a column, sorted by p-value, with significance and direction
#' flags. Optionally joins shrunken log fold changes alongside the raw ones.
#'
#' @param res A `DESeqResults` object.
#' @param fdr Adjusted p-value cutoff for the `significant` flag.
#' @param shrunk Optional output of [DESeq2::lfcShrink()]. Its log fold
#'   changes are joined by gene identifier, not by position.
#'
#' @return A data frame ordered by p-value, with `gene_id`, the columns
#'   present in `res`, a logical `significant` and a `direction` of
#'   `"up"`, `"down"` or `"ns"`.
#'
#' @examples
#' res <- data.frame(
#'   baseMean       = c(100, 50, 10),
#'   log2FoldChange = c(2, -3, 0.1),
#'   pvalue         = c(1e-20, 1e-10, 0.8),
#'   padj           = c(1e-18, 1e-8, 0.9),
#'   symbol         = c("AAA", "BBB", "CCC")
#' )
#' rownames(res) <- c("ENSG1.1", "ENSG2.2", "ENSG3.3")
#' tidy_results(res, fdr = 0.05)
#'
#' @export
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


#' Volcano plot of differential expression results
#'
#' Plots effect size against significance, with cutoff guides and optional
#' labels on the most significant genes. Shrunken log fold changes
#' (see [DESeq2::lfcShrink()]) give a more honest picture than raw ones,
#' because genes with very low counts otherwise produce large fold changes
#' that are almost entirely noise.
#'
#' @param res A `DESeqResults` object or data frame with `log2FoldChange` and
#'   `padj` columns, and optionally `symbol`.
#' @param fdr Adjusted p-value cutoff.
#' @param lfc Absolute log2 fold-change cutoff used for colouring and for the
#'   vertical guides.
#' @param label_n Number of top genes to label. Requires a `symbol` column and
#'   the \pkg{ggrepel} package; set to 0 to disable.
#'
#' @return A [ggplot2::ggplot()] object.
#'
#' @examples
#' set.seed(1)
#' res <- data.frame(
#'   log2FoldChange = rnorm(500),
#'   padj           = runif(500),
#'   symbol         = paste0("GENE", 1:500)
#' )
#' plot_volcano(res, label_n = 0)
#'
#' @export
plot_volcano <- function(res, fdr = 0.05, lfc = 1, label_n = 15) {
  d <- as.data.frame(res)
  d <- d[!is.na(d$padj), ]
  d$class <- ifelse(d$padj >= fdr, "ns",
                    ifelse(d$log2FoldChange >= lfc, "up",
                           ifelse(d$log2FoldChange <= -lfc, "down", "sig")))

  p <- ggplot2::ggplot(d, ggplot2::aes(.data$log2FoldChange,
                                       -log10(.data$padj))) +
    ggplot2::geom_point(ggplot2::aes(colour = .data$class),
                        size = 1.1, alpha = 0.6) +
    ggplot2::scale_colour_manual(values = c(ns = "grey80", sig = "grey45",
                                            up = "#DD8452", down = "#4C72B0")) +
    ggplot2::geom_hline(yintercept = -log10(fdr), linetype = 2,
                        colour = "grey50", linewidth = 0.3) +
    ggplot2::geom_vline(xintercept = c(-lfc, lfc), linetype = 2,
                        colour = "grey50", linewidth = 0.3) +
    ggplot2::labs(x = expression(log[2] ~ fold ~ change),
                  y = expression(-log[10] ~ adjusted ~ italic(p)),
                  colour = NULL)

  if (label_n > 0 && "symbol" %in% colnames(d) &&
      requireNamespace("ggrepel", quietly = TRUE)) {
    top <- d[order(d$padj), ][seq_len(min(label_n, nrow(d))), ]
    p <- p + ggrepel::geom_text_repel(
      data = top, ggplot2::aes(label = .data$symbol),
      size = 3, max.overlaps = Inf, colour = "grey20"
    )
  }
  p
}
