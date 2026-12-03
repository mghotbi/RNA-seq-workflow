source("R/helpers.R")
ok <- function(lbl, cond) cat(sprintf("[%s] %s\n", if (isTRUE(cond)) "PASS" else "FAIL", lbl))

# --- build_coldata ---------------------------------------------------------
qd <- file.path(tempdir(), "quants"); dir.create(qd, showWarnings = FALSE)
for (s in c("S1","S2","S3")) dir.create(file.path(qd, s), showWarnings = FALSE)
writeLines("x", file.path(qd, "S1", "quant.sf"))
writeLines("x", file.path(qd, "S2", "quant.sf.gz"))   # gzipped variant
writeLines("x", file.path(qd, "S3", "quant.sf"))

info <- data.frame(run = c("S1","S2","S3"), dex = c("untrt","trt","untrt"))
cd <- build_coldata(qd, info, name_col = "run")
ok("adds names + files",      all(c("names","files") %in% colnames(cd)))
ok("keeps covariates",        "dex" %in% colnames(cd))
ok("accepts .gz quant files", grepl("quant.sf.gz$", cd$files[2]))
ok("all files exist",         all(file.exists(cd$files)))

bad <- data.frame(run = c("S1","MISSING"))
ok("errors on missing sample",
   inherits(try(build_coldata(qd, bad, "run"), silent = TRUE), "try-error"))
dup <- data.frame(run = c("S1","S1"))
ok("errors on duplicate names",
   inherits(try(build_coldata(qd, dup, "run"), silent = TRUE), "try-error"))

# --- tidy_results ----------------------------------------------------------
res <- data.frame(
  baseMean       = c(100, 50, 10, 5),
  log2FoldChange = c(2, -3, 0.1, 1),
  lfcSE          = c(0.2, 0.3, 0.5, 0.9),
  stat           = c(10, -10, 0.2, 1.1),
  pvalue         = c(1e-20, 1e-10, 0.8, NA),
  padj           = c(1e-18, 1e-8, 0.9, NA),
  symbol         = c("AAA","BBB","CCC","DDD")
)
rownames(res) <- c("ENSG1.1","ENSG2.2","ENSG3.3","ENSG4.4")
t1 <- tidy_results(res, fdr = 0.05)
ok("gene_id column added",   identical(t1$gene_id[1], "ENSG1.1"))
ok("sorted by pvalue",       identical(t1$gene_id, c("ENSG1.1","ENSG2.2","ENSG3.3","ENSG4.4")))
ok("significant flagged",    identical(t1$significant, c(TRUE,TRUE,FALSE,FALSE)))
ok("NA padj -> not sig",     isFALSE(t1$significant[4]))
ok("direction up/down/ns",   identical(t1$direction, c("up","down","ns","ns")))
ok("no rownames leakage",    identical(rownames(t1), as.character(1:4)))

shr <- data.frame(log2FoldChange = c(1.8, -2.5, 0.05, 0.4))
rownames(shr) <- rownames(res)
t2 <- tidy_results(res, shrunk = shr)
ok("shrunk LFC joined by id", isTRUE(all.equal(t2$log2FoldChange_shrunk[1], 1.8)))
