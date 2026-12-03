# ===========================================================================
#  rnaseq-gene-pipeline
#  make help  for the list of targets
# ===========================================================================

RMD      := analysis/rnaseq-gene-pipeline.Rmd
DOCS     := docs
HTML     := $(DOCS)/rnaseq-gene-pipeline.html
SNAKE    := --configfile workflow/config.yaml --snakefile workflow/Snakefile
JOBS     ?= 4

.PHONY: help deps render render-own docs test quant dry-run check publish clean distclean

help:
	@echo ""
	@echo "  deps        install CRAN + Bioconductor dependencies"
	@echo "  render      knit the workflow using the packaged example counts"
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

render:
	@mkdir -p $(DOCS)
	Rscript -e 'rmarkdown::render("$(RMD)", output_file = "rnaseq-gene-pipeline.html", output_dir = "$(DOCS)")'

render-own:
	@mkdir -p $(DOCS)
	@test -f data/coldata.csv || { \
	  echo "data/coldata.csv not found - run 'make quant' first"; exit 1; }
	Rscript -e 'rmarkdown::render("$(RMD)", output_file = "rnaseq-gene-pipeline.html", output_dir = "$(DOCS)", params = list(source = "quants", coldata = "../data/coldata.csv"))'

docs: render
	cp index.html $(DOCS)/index.html
	mkdir -p $(DOCS)/assets/figures
	cp assets/figures/wet-lab-workflow.png $(DOCS)/assets/figures/
	touch $(DOCS)/.nojekyll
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
	rm -rf analysis/*_cache analysis/*_files analysis/rnaseq-gene-pipeline.md
	rm -rf .snakemake logs

distclean: clean
	rm -rf $(DOCS) results data/fastq data/quants data/refs data/index
