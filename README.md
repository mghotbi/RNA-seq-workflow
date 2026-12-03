# RNA-seq, end to end

A reproducible gene-level RNA-seq workflow: raw FASTQ → salmon → tximeta →
DESeq2 → annotated results and figures. Packaged as a repository you can clone
and run, and as a styled page you can publish on GitHub Pages.

Built on the Bioconductor [rnaseqGene][rg] workflow by Michael Love, Simon
Anders, Vladislav Kim and Wolfgang Huber.

[rg]: https://www.bioconductor.org/packages/release/workflows/vignettes/rnaseqGene/inst/doc/rnaseqGene.html

---

## Quick start

```bash
git clone https://github.com/mghotbi/rnaseq-gene-pipeline.git
cd rnaseq-gene-pipeline

Rscript install/dependencies.R   # CRAN + Bioconductor
make render                      # knits in ~2 min, no large downloads
make docs                        # assembles the Pages site in docs/
```

`make render` uses the eight-sample count matrix shipped in the `airway`
package, so it works anywhere, including in CI. Nothing is downloaded.

To quantify the raw reads yourself (≈22 GB of FASTQ, roughly an hour on four
cores):

```bash
make dry-run                     # inspect the plan first
make quant JOBS=4                # prefetch → index → salmon → MultiQC
make render-own                  # knit against your own quantifications
```

`make help` lists every target.

---

## What this adds to the original

The analytical structure is the Bioconductor workflow's, and that document
remains the canonical reference. This version turns it into something runnable
and re-usable:

- **The upstream half is wired up.** `workflow/Snakefile` covers SRA
  retrieval, index building and quantification, driven entirely by
  `workflow/config.yaml`. It runs locally or submits to SLURM unchanged, and
  optionally builds a **decoy-aware** index, which the original leaves as an
  aside.
- **Deprecated calls are brought up to date**, so it knits without warnings on
  current R:
  | original | here | why |
  |---|---|---|
  | `dplyr::as_data_frame()` | base `data.frame`/`rbind` | deprecated; also drops a dependency |
  | `genefilter::rowVars()` | `MatrixGenerics::rowVars()` | genefilter now just re-exports it |
  | `stat_summary(fun.y = mean)` | `stat_summary(fun = mean)` | `fun.y` deprecated in ggplot2 3.3, warns in 4.x |
  | `geom_line()` default size | `linewidth = ` | `size` for lines deprecated in ggplot2 3.4 |
- **The document is parameterised.** One parameter switches between the
  packaged counts and your own salmon output; FDR and log-fold-change
  thresholds are header parameters too.
- **It degrades gracefully.** If `tximeta` cannot reach its annotation
  sources, or `Gviz` is not installed, those sections report the problem and
  the rest still knits.
- **Helpers and tests.** `R/helpers.R` holds coldata construction,
  count filtering, ID mapping and a volcano plot; `tests/test-helpers.R`
  covers them.
- **Styling.** `assets/style.css` restyles the vignette; `index.html` is a
  landing page.

---

## The workflow figure

`assets/figures/wet-lab-workflow.png` is the six-panel schematic, shown as
Figure 1 at the top of the document and on the landing page.

Two copies are kept:

| File | Size | Use |
|---|---|---|
| `wet-lab-workflow.png` | 2200 px wide | web — referenced by the Rmd and `index.html`, embedded in the rendered HTML |
| `wet-lab-workflow-print.png` | 6000 px wide | manuscripts, posters, anything printed |

The web copy is colour-quantised, which cuts it from 1.1 MB to roughly 430 kB
with no visible difference; that matters because the vignette is rendered
self-contained, so the image is base64-embedded in the HTML. Regenerate it
after any change to the master:

```bash
python3 -c "from PIL import Image; im=Image.open('assets/figures/wet-lab-workflow-print.png').convert('RGB'); w=2200; im.resize((w, round(im.height*w/im.width)), Image.LANCZOS).save('assets/figures/wet-lab-workflow.png', optimize=True)"
pngquant --quality=70-95 --force --ext .png assets/figures/wet-lab-workflow.png
```

BioRender requires a "Created with BioRender.com" credit, and journal
publication needs a publication licence obtained through your BioRender
account. The credit line is already in the figure caption and on the landing
page.

One thing to keep straight: the figure describes a **wheat root** experiment,
while the worked example in the document is the public `airway` dataset. That
is deliberate — the panels map one-to-one onto the sections — but if you
repoint the figure at a different experiment, update the caption and
[the bench section](analysis/rnaseq-gene-pipeline.Rmd) with it.

## References, by section

Each wet-lab subsection ends with a *Further reading* block. The sources:

| Section | Source |
|---|---|
| Sampling, and study design in wheat | Cevher-Keskin et al. 2025, *Front. Plant Sci.*, [10.3389/fpls.2025.1649378](https://doi.org/10.3389/fpls.2025.1649378) |
| Host–microbe and dual RNA-seq designs | Sainz et al. 2024, *Genet. Mol. Biol.*, [10.1590/1678-4685-GMB-2023-0284](https://doi.org/10.1590/1678-4685-GMB-2023-0284) |
| RNA extraction chemistry, DNase options | Thermo Fisher, *PureLink RNA Mini Kit* user guide, MAN0000406 Rev. 14 |
| RNA quality control, RIN/RINe, DV200 | Agilent, *Automated Electrophoresis Portfolio* application compendium, 5994-2142EN |
| Library prep, poly(A) and dUTP strandedness | NEB, *Directional poly(A) mRNA enrichment* technical note, NEBNext Ultra II (E7760) |
| Library options, read length, depth | Illumina, *Methods for RNA sequencing*, M-GL-00034 v2.0 |
| Production pipeline comparison, QC outputs | [nf-core/rnaseq output docs](https://nf-co.re/rnaseq/output); Ewels et al. 2020, [10.1038/s41587-020-0439-x](https://doi.org/10.1038/s41587-020-0439-x) |

All 25 entries live in `analysis/references.bib` and are rendered by citeproc,
so the bibliography is generated, not hand-maintained.

> A note on the NEB document: the URL and file name say `rrna_depletion`, but
> the note itself is titled *Directional poly(A) mRNA enrichment* and covers
> the poly(A) workflow; NEB publishes rRNA-depletion performance in a separate
> note. It is cited here under its actual title, which is the right one for
> panel 4 of the figure. If you wanted the rRNA-depletion data, that is a
> different document.

---

## Publishing to GitHub Pages

Two routes. Pick one.

**Via GitHub Actions (recommended).** `.github/workflows/render.yml` renders
inside the `bioconductor/bioconductor_docker` image — where the system
libraries that Gviz, sva and RUVSeq need already exist — then deploys. In the
repository: *Settings → Pages → Build and deployment → Source: **GitHub
Actions***. Push to `main` and the site builds itself. Pin the container tag
to the Bioconductor release you develop against.

**Committing the rendered output.** Remove the `docs/` line from
`.gitignore`, then:

```bash
make docs
git add -f docs && git commit -m "Publish rendered workflow" && git push
```

In *Settings → Pages*, set Source to *Deploy from a branch*, branch `main`,
folder `/docs`.

Either way the page lands at
`https://mghotbi.github.io/rnaseq-gene-pipeline/`. To host it under your
existing user site instead, copy `docs/` into a subdirectory of
`mghotbi.github.io` and link to it from your resources page.

---

## Running it on your own data

Four things to change, and nothing else.

1. **`workflow/config.yaml`** — your run accessions or local FASTQ paths, and
   the reference release for your organism. Keep GENCODE if you want
   `tximeta` to resolve annotation from the checksum automatically; otherwise
   pass `skipMeta = TRUE` and supply your own `tx2gene` table.
2. **`data/coldata.csv`** — one row per sample. `names` and `files` are
   required; every other column becomes available to the design formula.
   `make quant` writes a first version of this file for you.
3. **The design formula** in the Rmd. `~ cell + dex` means "test treatment,
   controlling for donor". Swap `cell` for your own nuisance structure
   (batch, run, block, litter, plot). To ask whether an effect *differs*
   between groups, use an interaction: `~ group + treatment + group:treatment`.
4. **`params`** in the YAML header — `fdr`, `lfc_threshold`, and whether to
   run the batch-effect and time-course sections.

Two things that are easy to get wrong and expensive to notice late:

- **Never supply counts that are already normalised for library size.**
  DESeq2's model needs raw counts to estimate measurement precision and
  corrects for depth internally.
- **Set the reference level explicitly** with `relevel()`. Relying on
  alphabetical order can silently invert the sign of every fold change.

---

## Layout

```
├── analysis/
│   ├── rnaseq-gene-pipeline.Rmd   the workflow document, parameterised
│   └── references.bib             17 references, all resolved
├── workflow/
│   ├── Snakefile                  FASTQ → salmon quantifications
│   ├── config.yaml                samples, reference, tool settings
│   └── envs/                      pinned conda environments
├── R/helpers.R                    coldata, filtering, annotation, volcano
├── tests/test-helpers.R           unit tests for the above
├── install/dependencies.R         one-shot install + readiness report
├── assets/
│   ├── style.css                  vignette stylesheet
│   └── figures/                   workflow figure, web + print copies
├── index.html                     landing page for the Pages site
├── Makefile                       make help
└── .github/workflows/render.yml   render + deploy
```

## Requirements

R ≥ 4.3 with Bioconductor ≥ 3.18. For the upstream half: conda (or mamba),
and salmon plus sra-tools, both of which `--use-conda` installs for you.
On Debian/Ubuntu, Gviz, RUVSeq and sva need:

```bash
sudo apt-get install libxml2-dev libcurl4-openssl-dev libssl-dev libpng-dev
```

## Citation

If the analysis informs published work, cite the methods, not this repository:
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
