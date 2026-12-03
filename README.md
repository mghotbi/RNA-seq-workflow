# RNA-seq, end to end

A reproducible gene-level RNA-seq workflow: raw FASTQ → salmon → tximeta →
DESeq2 → annotated results and figures. Clone it and run it, or publish it as
a page on GitHub Pages.

<img src="man/figures/wet-lab-workflow.png" alt="Six-panel workflow: root sampling, RNA extraction, RNA quality control, library preparation, sequencing, bioinformatics" width="100%">

<sub>Panels 1–5 are the bench steps; panel 6 is the computational pipeline in
this repository. Created with BioRender.</sub>

Built on the Bioconductor [rnaseqGene][rg] workflow by Michael Love, Simon
Anders, Vladislav Kim and Wolfgang Huber.

[rg]: https://www.bioconductor.org/packages/release/workflows/vignettes/rnaseqGene/inst/doc/rnaseqGene.html

---

## Quick start

Read it online: **<https://mghotbi.github.io/RNA-seq-workflow/>**

Or install the package and open the vignette locally:

```r
# install.packages("remotes")
remotes::install_github("mghotbi/RNA-seq-workflow", build_vignettes = TRUE)
vignette("rnaseq-workflow", package = "rnaseqWorkflow")
```

To work on it as a repository instead:

```bash
git clone https://github.com/mghotbi/RNA-seq-workflow.git
cd RNA-seq-workflow

Rscript install/dependencies.R   # CRAN + Bioconductor, ~15 min on a cold library
make site                        # builds the pkgdown site into docs/
```

The vignette is the whole analysis: quality assessment, differential
expression, annotated results and every figure.

Nothing is downloaded. The document runs on the eight-sample count matrix
packaged with Bioconductor's `airway` dataset, so it works on any machine,
offline, and in CI. `make help` lists every target.

### Running it on your own data

```bash
make dry-run                     # inspect the plan without executing it
make quant JOBS=4                # prefetch → index → salmon → MultiQC
make render-own                  # knit against your own quantifications
```

`make quant` downloads roughly 22 GB of FASTQ and takes about an hour on four
cores; the salmon index alone needs ~16 GB of RAM to build. It writes
`data/coldata.csv` for you, which is what `make render-own` reads.

---

## What you get

| Output | Where |
|---|---|
| The rendered workflow | `docs/articles/rnaseq-workflow.html` |
| Site home, built from this README | `docs/index.html` |
| Function reference | `docs/reference/index.html` |
| Differential expression table | `$RNASEQ_RESULTS_DIR/de_dex_trt_vs_untrt.csv` |
| Fitted DESeq2 object | `$RNASEQ_RESULTS_DIR/dds.rds` |
| Quantifications | `data/quants/<sample>/quant.sf` |
| Cross-sample QC report | `data/quants/multiqc_report.html` |

`dds.rds` is worth keeping: reload it to pull new contrasts without refitting
the model. A vignette must not write outside its own temporary directory, so
set `RNASEQ_RESULTS_DIR` to collect these somewhere permanent:

```bash
RNASEQ_RESULTS_DIR=$PWD/results make site
```

The package also exports five helpers used throughout the vignette —
`build_coldata()`, `filter_low_counts()`, `annotate_results()`,
`tidy_results()` and `plot_volcano()` — documented under
[Reference](https://mghotbi.github.io/RNA-seq-workflow/reference/).

The document itself covers sample QC (variance stabilisation, distances, PCA,
GLM-PCA, MDS), the paired differential expression analysis with dispersion
diagnostics and effect-size shrinkage, interpretation plots, gene annotation,
hidden batch effects via SVA and RUV, and interaction tests for time-course
designs.

---

## Adapting it to your experiment

Four things to change.

**1. `workflow/config.yaml`** — your run accessions or local FASTQ paths, and
the reference release for your organism. Keep GENCODE if you want `tximeta` to
resolve the annotation from the checksum automatically; otherwise pass
`skipMeta = TRUE` and supply your own `tx2gene` table.

**2. `data/coldata.csv`** — one row per sample. `names` and `files` are
required; every other column becomes available to the design formula.

**3. The design formula**, in the Rmd. `~ cell + dex` means "test treatment,
controlling for donor". Replace `cell` with your own nuisance structure —
batch, run, block, litter, plot. To ask whether an effect *differs* between
groups, use an interaction: `~ group + treatment + group:treatment`.

**4. The header parameters** — `fdr`, `lfc_threshold`, and whether to run the
batch-effect and time-course sections.

Two mistakes that are easy to make and expensive to catch late:

- **Never supply counts that are already normalised for library size.**
  DESeq2 needs raw counts to estimate measurement precision, and corrects for
  sequencing depth itself.
- **Set the reference level explicitly** with `relevel()`. Relying on
  alphabetical order can silently invert the sign of every fold change.

And one that no code can catch: the bench decisions in §2 — enrichment
chemistry, strandedness, depth — are fixed before any of this runs, and the
quantifier has to be told what was actually done.

---

## Troubleshooting

**`tximeta` hangs or fails on an FTP query.** It is fetching annotation to
match your reference checksum. The document catches this and continues with
the packaged counts. Re-run on a better connection, or pass `skipMeta = TRUE`
and supply a `tx2gene` table.

**Gviz, RUVSeq or sva fail to install.** They need system libraries:

```bash
sudo apt-get install libxml2-dev libcurl4-openssl-dev libssl-dev libpng-dev
```

The genomic-coordinates figure is skipped automatically if Gviz is missing;
everything else still renders.

**`salmon index` is killed.** Out of memory. A decoy-aware human index needs
roughly 16 GB. Set `use_decoys: false` in `workflow/config.yaml` to build a
transcriptome-only index instead, at some cost in mapping specificity.

**All gene symbols come back `NA`.** The Ensembl version suffix was not
stripped, or the OrgDb is for the wrong organism. `annotate_results()` in
`R/helpers.R` handles the first and warns about the second.

**The knit is slow on re-runs.** Chunks are cached. `make clean` clears the
cache if a stale result is causing trouble.

---

## Publishing to GitHub Pages

```bash
make check          # verify nothing needed to publish is missing
make publish        # commit and push
```

Then, once only: **Settings → Pages → Build and deployment → Source:
*GitHub Actions***. The workflow builds the pkgdown site and deploys it to
<https://mghotbi.github.io/RNA-seq-workflow/>. The first run takes 15–25
minutes because it installs Bioconductor; later runs hit the cache.

`make check` exists because of one specific failure: **GitHub's web uploader
silently ignores directories beginning with a dot.** Upload this repository
through the browser and `.github/workflows/pkgdown.yml` never arrives, so no
workflow runs, Pages stays empty, and nothing reports an error. Push from a
local clone with git, and run `make check` first.

The site is a [pkgdown](https://pkgdown.r-lib.org) site: the home page is
built from this README, *Get started* is the vignette, *Reference* is
generated from the roxygen comments in `R/helpers.R`, and *Changelog* is
`NEWS.md`. Navigation, search and theming come from `_pkgdown.yml`.

## References

Each wet-lab subsection ends with a *Further reading* block pointing at the
source behind the recommendation:

| Topic | Source |
|---|---|
| Wheat RNA-seq design and sampling | Cevher-Keskin et al. 2025, *Front. Plant Sci.*, [10.3389/fpls.2025.1649378](https://doi.org/10.3389/fpls.2025.1649378) |
| Host–microbe and dual RNA-seq designs | Sainz et al. 2024, *Genet. Mol. Biol.*, [10.1590/1678-4685-GMB-2023-0284](https://doi.org/10.1590/1678-4685-GMB-2023-0284) |
| Extraction chemistry and DNase options | Thermo Fisher, *PureLink RNA Mini Kit* user guide, MAN0000406 Rev. 14 |
| RNA integrity: RIN, RINe, DV200 | Agilent, *Automated Electrophoresis Portfolio* application compendium, 5994-2142EN |
| Poly(A) capture and dUTP strandedness | NEB, *Directional poly(A) mRNA enrichment*, NEBNext Ultra II (E7760) |
| Library options, read length, depth | Illumina, *Methods for RNA sequencing*, M-GL-00034 v2.0 |
| Production pipeline comparison | [nf-core/rnaseq](https://nf-co.re/rnaseq/output); Ewels et al. 2020, [10.1038/s41587-020-0439-x](https://doi.org/10.1038/s41587-020-0439-x) |

To add your own, put a BibTeX entry in `vignettes/references.bib` and cite it
in the text as `[@key]`. The bibliography at the foot of the document is
built from what you cite, so there is no list to keep in sync by hand.

A note on the NEB document: its URL and file name say `rrna_depletion`, but
the note is titled *Directional poly(A) mRNA enrichment* and covers the
poly(A) workflow — which is the right one for panel 4. NEB publishes
rRNA-depletion performance separately.

---

## The workflow figure

| File | Size | Use |
|---|---|---|
| `man/figures/wet-lab-workflow.png` | 2200 px | README and the site home page |
| `man/figures/wet-lab-workflow-print.png` | 6000 px | manuscripts, posters, print |
| `vignettes/figures/wet-lab-workflow.png` | 2200 px | the vignette (must sit beside it) |

The web copy is colour-quantised, which cuts it to roughly 430 kB with no
visible difference. After editing the master, regenerate both copies:

```bash
python3 -c "from PIL import Image; im=Image.open('man/figures/wet-lab-workflow-print.png').convert('RGB'); w=2200; im.resize((w, round(im.height*w/im.width)), Image.LANCZOS).save('man/figures/wet-lab-workflow.png', optimize=True)"
pngquant --quality=70-95 --force --ext .png man/figures/wet-lab-workflow.png
cp man/figures/wet-lab-workflow.png vignettes/figures/
```

BioRender requires a "Created with BioRender.com" credit, already present in
the caption and on the landing page. Journal publication needs a publication
licence through your BioRender account.

The figure describes a wheat root experiment; the worked example in the
document is the public `airway` dataset. The panels map one-to-one onto the
sections either way.

---

## How this differs from the original workflow

The analysis follows the Bioconductor workflow, which remains the canonical
reference. This version makes it runnable end to end:

- **The upstream half is implemented.** `workflow/Snakefile` covers SRA
  retrieval, index building and quantification, driven entirely by
  `workflow/config.yaml`. It runs locally or submits to SLURM unchanged, and
  can build a decoy-aware index.
- **The bench steps are documented** — sampling, extraction, QC, library prep
  and sequencing depth — each with references.
- **Deprecated calls are updated**, so it knits without warnings on current R:
  `as_data_frame()` → base `data.frame`; `genefilter::rowVars()` →
  `MatrixGenerics::rowVars()`; `stat_summary(fun.y =)` → `fun =`; line `size`
  → `linewidth`.
- **The document is parameterised**, so one switch moves it between the
  packaged counts and your own quantifications.
- **It degrades gracefully** when `tximeta` cannot reach its annotation
  sources or Gviz is unavailable.
- **Helpers and tests**: `R/helpers.R` plus `tests/test-helpers.R`.

---

## Layout

```
├── vignettes/
│   ├── rnaseq-workflow.Rmd        the workflow, built as the Get started page
│   ├── references.bib             bibliography
│   └── figures/                   figure used by the vignette
├── R/helpers.R                    exported functions, roxygen-documented
├── man/                           generated docs + figures used by the README
├── workflow/
│   ├── Snakefile                  FASTQ → salmon quantifications
│   ├── config.yaml                samples, reference, tool settings
│   └── envs/                      pinned conda environments
├── tests/test-helpers.R           unit tests
├── install/dependencies.R         one-shot install with a readiness report
├── _pkgdown.yml                   site structure, navbar, theme
├── NEWS.md                        changelog, shown on the site
├── DESCRIPTION                    package metadata
└── .github/workflows/pkgdown.yml  build + deploy
```


## Requirements

R ≥ 4.3 with Bioconductor ≥ 3.18. For the upstream half: conda or mamba;
`--use-conda` installs salmon and sra-tools for you.

## Citation

If this informs published work, cite the methods rather than this repository:
DESeq2 ([Love, Huber & Anders 2014][l14]), salmon ([Patro et al. 2017][p17]),
tximeta ([Love et al. 2020][l20]), and the example data
([Himes et al. 2014][h14]). `citation("DESeq2")` gives the formatted entry for
any package.

[l14]: https://doi.org/10.1186/s13059-014-0550-8
[p17]: https://doi.org/10.1038/nmeth.4197
[l20]: https://doi.org/10.1371/journal.pcbi.1007664
[h14]: https://doi.org/10.1371/journal.pone.0099625

## Licence

Code MIT, prose CC BY 4.0. The upstream rnaseqGene workflow is Artistic-2.0;
this derivative credits it throughout.
