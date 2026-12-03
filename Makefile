# ===========================================================================
#  rnaseq-gene-pipeline
#  make help  for the list of targets
# ===========================================================================

RMD      := vignettes/rnaseq-workflow.Rmd
DOCS     := docs
HTML     := $(DOCS)/rnaseq-gene-pipeline.html
SNAKE    := --configfile workflow/config.yaml --snakefile workflow/Snakefile
JOBS     ?= 4

.PHONY: help deps site render render-own docs test quant dry-run check publish clean distclean

help:
	@echo ""
	@echo "  deps        install CRAN + Bioconductor dependencies"
	@echo "  site        build the pkgdown site into docs/"
	@echo "  render      knit the vignette on its own, without the site"
	@echo "  render-own  knit it against your own salmon output (data/coldata.csv)"
	@echo "  docs        render + assemble the GitHub Pages site in $(DOCS)/"
	@echo "  test        run the helper unit tests"
	@echo "  check       verify every file needed to publish is present"
	@echo "  publish     check, then commit and push to GitHub"
	@echo "  dry-run     show the Snakemake plan without executing it"
	@echo "  quant       run the upstream quantification (JOBS=$(JOBS))"
	@echo "  clean       remove knitr caches and figures"
	@echo "  distclean   also remove $(DOCS)/, results/ and downloaded data"
	@echo ""

deps:
	Rscript install/dependencies.R

site:
	Rscript -e 'roxygen2::roxygenise(); pkgdown::build_site(preview = FALSE)'

render:
	@mkdir -p $(DOCS)
	Rscript -e 'rmarkdown::render("$(RMD)", output_dir = "$(DOCS)")'

render-own:
	@mkdir -p $(DOCS)
	@test -f data/coldata.csv || { \
	  echo "data/coldata.csv not found - run 'make quant' first"; exit 1; }
	Rscript -e 'rmarkdown::render("$(RMD)", output_dir = "$(DOCS)", params = list(source = "quants", coldata = "../data/coldata.csv"))'

docs: site
	@touch $(DOCS)/.nojekyll
	@echo "site ready in $(DOCS)/ - open $(DOCS)/index.html"

test:
	Rscript tests/test-helpers.R

check:
	bash publish.sh

publish:
	bash publish.sh --push

dry-run:
	snakemake -n -p $(SNAKE)

quant:
	snakemake -j $(JOBS) --use-conda --latency-wait 60 $(SNAKE)

clean:
	rm -rf vignettes/*_cache vignettes/*_files vignettes/*.html vignettes/*.md
	rm -rf .snakemake logs

distclean: clean
	rm -rf $(DOCS) results data/fastq data/quants data/refs data/index
