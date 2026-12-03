# Maintainer notes

Not part of the package documentation. `.Rbuildignore` excludes it, and
pkgdown does not publish it.

## Build and publish

```bash
make check          # verify nothing needed to publish is missing
make publish        # commit and push
make site           # build the pkgdown site locally into docs/
```

Pages is served by GitHub Actions, configured once at
Settings → Pages → Build and deployment → Source: **GitHub Actions**.
Left on "Deploy from a branch", the deploy step fails even when the build
succeeds.

The workflow builds on any push and deploys only from the repository's
default branch, whatever it is called. The first run takes 15–25 minutes
because it compiles the Bioconductor stack; later runs hit the cache.

`.github/workflows/pkgdown.yml` pins
`bioconductor/bioconductor_docker:RELEASE_3_20`. Bump the tag when moving to a
newer Bioconductor release.

## Why `make check` exists

GitHub's web uploader silently ignores directories beginning with a dot.
Uploading through the browser drops `.github/workflows/pkgdown.yml` and
`.Rbuildignore`, so no workflow runs, Pages stays empty, and nothing reports
an error. `make check` also catches files left over from the pre-package
layout (`analysis/`, `assets/`, `index.html`, `render.yml`), which otherwise
leave the package and the site built from a mix of both.

`.Rbuildignore` matters more than it looks: `data/` is a reserved directory in
an R package, so `data/coldata.csv` breaks `R CMD build` without it.

## The workflow figure

| File | Size | Use |
|---|---|---|
| `man/figures/wet-lab-workflow.png` | 2200 px | README and site home |
| `man/figures/wet-lab-workflow-print.png` | 6000 px | manuscripts, print |
| `vignettes/figures/wet-lab-workflow.png` | 2200 px | the vignette |

The web copies are colour-quantised, which cuts them to roughly 430 kB with no
visible difference. After editing the master:

```bash
python3 -c "from PIL import Image; im=Image.open('man/figures/wet-lab-workflow-print.png').convert('RGB'); w=2200; im.resize((w, round(im.height*w/im.width)), Image.LANCZOS).save('man/figures/wet-lab-workflow.png', optimize=True)"
pngquant --quality=70-95 --force --ext .png man/figures/wet-lab-workflow.png
cp man/figures/wet-lab-workflow.png vignettes/figures/
```

BioRender requires a "Created with BioRender.com" credit and a publication
licence for journal use.

Outstanding corrections in panel 6: "Semple 1" and "Semple 3" are misspelled,
the three column headers collide, and the volcano x-axis is labelled
"log(%) change" where it should be log<sub>2</sub> fold change.

## Vignette output paths

A package vignette must not write outside its temporary directory. The export
chunk honours `RNASEQ_RESULTS_DIR` if set:

```bash
RNASEQ_RESULTS_DIR=$PWD/results make site
```

## Troubleshooting

`tximeta` hangs on an FTP query — it is fetching annotation to match the
reference checksum. The vignette catches this and continues with the packaged
counts.

`salmon index` killed — out of memory. A decoy-aware human index needs about
16 GB. Set `use_decoys: false` in `workflow/config.yaml`.

All gene symbols `NA` — the Ensembl version suffix was not stripped, or the
OrgDb is for the wrong organism. `annotate_results()` handles the first and
warns about the second.
