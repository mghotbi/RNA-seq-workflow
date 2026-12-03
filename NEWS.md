# rnaseqWorkflow 0.1.0

First release.

## Workflow

* End-to-end gene-level RNA-seq vignette: salmon quantification, `tximeta`
  import, `DESeq2` differential expression, annotation and export.
* A new section documenting the bench steps upstream of the data — sampling,
  extraction, RNA quality control, library preparation and sequencing depth —
  each with references.
* Snakemake pipeline for the upstream half (`workflow/`): SRA retrieval,
  optional decoy-aware salmon index, quantification and MultiQC, driven
  entirely by `workflow/config.yaml`.
* The vignette is parameterised: `params$source` switches between the counts
  packaged with `airway` and your own salmon output.

## Functions

* `build_coldata()` assembles and validates a `tximeta` sample table,
  accepting either `quant.sf` or `quant.sf.gz`.
* `filter_low_counts()` filters on the smallest group size rather than a
  fixed fraction of samples.
* `annotate_results()` maps Ensembl identifiers to symbols and Entrez IDs,
  stripping the version suffix first and warning when the `OrgDb` looks wrong.
* `tidy_results()` flattens a `DESeqResults` object for export, joining
  shrunken fold changes by identifier rather than by position.
* `plot_volcano()` draws a volcano plot with optional `ggrepel` labels.

## Updated from the original workflow

Calls deprecated since the Bioconductor version was written have been
replaced, so the vignette builds without warnings on current R:

* `dplyr::as_data_frame()` to base `data.frame()`
* `genefilter::rowVars()` to `MatrixGenerics::rowVars()`
* `stat_summary(fun.y =)` to `stat_summary(fun =)`
* line `size` to `linewidth`
