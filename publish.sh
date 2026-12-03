#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# publish.sh - preflight check, then commit and push to GitHub.
#
#   bash publish.sh                 check only, change nothing
#   bash publish.sh --push          check, then commit and push
#
# The most common way this repo breaks is that .github/ and .gitignore are
# silently dropped: GitHub's web uploader ignores dot-directories, and some
# unzip tools hide them. Without .github/workflows/pkgdown.yml nothing renders
# and Pages stays empty, with no error anywhere. This script catches that.
# ---------------------------------------------------------------------------
set -uo pipefail

PUSH=0
[ "${1:-}" = "--push" ] && PUSH=1

required=(
  "DESCRIPTION"
  "NAMESPACE"
  "_pkgdown.yml"
  "NEWS.md"
  "vignettes/rnaseq-workflow.Rmd"
  "vignettes/references.bib"
  "vignettes/figures/wet-lab-workflow.png"
  "man/figures/wet-lab-workflow.png"
  "workflow/Snakefile"
  "workflow/config.yaml"
  "R/helpers.R"
  "install/dependencies.R"
  "Makefile"
  "README.md"
  ".gitignore"
  ".github/workflows/pkgdown.yml"
)

missing=0
echo "Checking required files"
for f in "${required[@]}"; do
  if [ -f "$f" ]; then
    printf '  ok       %s\n' "$f"
  else
    printf '  MISSING  %s\n' "$f"
    missing=$((missing + 1))
  fi
done

if [ "$missing" -gt 0 ]; then
  echo
  echo "$missing file(s) missing. Files beginning with a dot are the usual"
  echo "casualty - GitHub's web uploader drops them silently. Add them with"
  echo "git from a local clone rather than through the browser."
  exit 1
fi

# The figure is referenced from three places; make sure the path is real.
for src in README.md vignettes/rnaseq-workflow.Rmd; do
  grep -o '[A-Za-z./_-]*wet-lab-workflow\.png' "$src" | while read -r p; do
    resolved="$p"
    case "$src" in vignettes/*) resolved="vignettes/$p" ;; esac
    resolved=$(cd "$(dirname "$resolved")" 2>/dev/null && pwd)/$(basename "$p")
    [ -f "$resolved" ] || echo "  WARNING  $src points at a missing image: $p"
  done
done

echo
echo "All required files present."

if [ "$PUSH" -eq 0 ]; then
  echo "Re-run with --push to commit and push."
  exit 0
fi

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "Not a git repository. Run this inside your clone."
  exit 1
fi

git add -A
if git diff --cached --quiet; then
  echo "Nothing to commit - the repository already matches these files."
else
  git commit -m "Add rendering workflow, bench section and references"
fi

branch=$(git rev-parse --abbrev-ref HEAD)
echo "Pushing $branch"
git push -u origin "$branch"

cat <<'NEXT'

Pushed. One manual step remains, and it is only needed once:

  Settings -> Pages -> Build and deployment -> Source: GitHub Actions

The workflow then renders the vignette and deploys it. The first run takes
15-25 minutes because it installs Bioconductor; later runs hit the cache and
take about three. Watch it under the Actions tab.
NEXT
