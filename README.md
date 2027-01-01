# vellum gallery

A [Quarto](https://quarto.org) gallery for the **vellum** graphics ecosystem in
R: a Rust-backed rendering backend
([vellum](https://github.com/r-vellum/vellum)), a pipe-first grammar of graphics
([vellumplot](https://github.com/r-vellum/vellumplot)), client-side interactive
widgets ([vellumwidget](https://github.com/r-vellum/vellumwidget)), and a
meta-package that ties them together
([vellumverse](https://github.com/r-vellum/vellumverse)).

The site is styled to match the ecosystem's pkgdown pages: a parchment / sepia
palette set in Spectral.

Live site: <https://r-vellum.github.io/vellumgallery/>

## Structure

```
index.qmd            Home: hero, ecosystem overview, a taste plot
about.qmd            What vellum is and how the pieces fit together
gallery/
  index.qmd          A filterable grid listing of every example
  *.qmd              One example per file (code + rendered result)
  _helper.R          Shared setup: seeds the page, writes card thumbnails
theme/vellum.scss    The parchment theme (matches the pkgdown sites)
includes/head.html   Google fonts + theme-color
assets/              Hex logos and favicon
```

## Building locally

Rendering the examples requires the vellum packages. r-universe builds their
main branches; on Windows and macOS this installs binaries, so no Rust
toolchain is needed:

```r
install.packages("vellumverse", repos = c("https://schochastics.r-universe.dev", getOption("repos")))
```

`vellumverse` pulls in `vellum`, `vellumplot` and `vellumwidget`. On Linux the
same call builds `vellum` from source unless `repos` points at r-universe's
[Ubuntu binaries](https://docs.r-universe.dev/install/binaries.html). Building
from source (also `pak::pak("r-vellum/vellumverse")`) needs a Rust toolchain
(`cargo`, and `rustc` >= 1.92).

Then:

```sh
quarto render          # render the whole site to _site/
quarto preview         # live preview while editing
```

## How deployment works

Every computational result is **frozen** into `_freeze/` (`execute: freeze:
auto` in `_quarto.yml`). The GitHub Actions workflow
(`.github/workflows/publish.yml`) therefore installs only Quarto, with no R,
Rust, or vellum packages. It reuses the frozen output when it renders, then
deploys `_site/` to GitHub Pages via the Pages Actions pipeline (Pages source:
*GitHub Actions*).

**This means: a pull request that adds or edits a page must commit that
page's refreshed `_freeze/` entry** (and any changed images under
`gallery/figs/` or `figs/`), rendered on Linux as described below. A page
whose source no longer matches its frozen output is executed by the publish
workflow, which has no R and fails. The check workflow
(`.github/workflows/check.yml`) catches this on the pull request: it names
every page whose source has changed since its freeze (or that has R chunks
and no freeze), then renders the site from `_freeze/` exactly as the publish
workflow does, without deploying.

The frozen output also ages as the vellum packages change. Every Monday the
re-render workflow (`.github/workflows/rerender.yml`) installs the main branch
of each vellum package, renders every page from scratch, and opens (or updates)
a pull request from the `rerender/weekly` branch with the refreshed `_freeze/`
and `gallery/figs/`. A page that fails keeps its old output and is listed in
the pull request. Merging the pull request publishes the site; run the workflow
by hand (*Actions > Re-render > Run workflow*) after a release to publish the
new output sooner.

### The Linux re-render is canonical

The re-render runs on Linux (GitHub Actions `ubuntu-latest`, current R
release, default fonts, so `"sans"` is DejaVu Sans), and its output is the
gallery's canonical output. A local render is a preview: fonts, the R version
and the platform's maths library all show in the figures (a p-value, a text
width, a lint finding). So:

- Never commit a local render of `_freeze/` or `gallery/figs/`.
- For a page your branch adds or changes, get its output from a re-render of
  the branch. Push the branch, then:

  ```sh
  gh workflow run rerender.yml --ref <branch>
  gh run list --workflow rerender.yml --branch <branch> --limit 1   # run id
  gh run watch <run-id>
  gh run download <run-id> -n rerender-output -D /tmp/rerender
  ```

  On a branch other than main the workflow renders every page and uploads the
  output, but opens no pull request. Copy only your pages'
  `_freeze/gallery/<page>/` and their images under `gallery/figs/` from the
  download into the branch, check that the `hash` in
  `_freeze/gallery/<page>/execute-results/html.json` equals the `md5` of the
  page's `.qmd`, and commit. Edit the page again and you need a new run.
- Check a page under the Linux fonts before you claim something about its
  output in the prose; the re-render's output is where to look.

## Notes

- Pages print their plots, as a reader's own document would. In HTML,
  vellumplot knits a plot to an inline SVG, so the figure is vector, its text
  is selectable, and no image file is written.
- The gallery index reads each card's picture from the page's `image:` field,
  which must name an image file. `thumb(p, name)` in `gallery/_helper.R`
  writes a small PNG of the page's lead plot to `gallery/figs/` for it, from an
  `include: false` chunk.
- `vg(p, name)` embeds a plot as a PNG instead. It is kept only where a page
  needs one:
  - `brand-themes.qmd`: the brands' Google fonts are fetched for the R session;
    an inline SVG would ask the reader's browser for fonts it does not have.
  - `model-diagnostics.qmd` and `network-bundle.qmd`: the filled 2-D densities
    and the 2,682 bundled edges make an inline SVG of about 8 MB and 2 MB.
  - `bivariate-germany.qmd` and `overview-detail.qmd`: they are compositions
    with hand-written alt text, which `labs(alt = )` cannot yet set on a
    composition; `vg()` carries it as the image's `fig-alt`.
  - `from-ggplot2.qmd`: the vellumplot figure sits next to ggplot2's PNG, so
    both are PNGs at the same resolution.
- `plot-lint.qmd` shows `render_plot(cvd = )`, whose colour-vision simulation
  is raster only, so those two figures are PNGs.
- Pages about the vellum backend (`strokes.qmd`, `paint-model.qmd`,
  `three-formats.qmd`, `retained-editing.qmd`) draw a `vl_scene()`, which has no
  knitr print method, so they still `vl_render()` a file and embed it. Animations,
  widget previews and the story pages' pre-rendered images are files too.
- Interactive examples use `vellumwidget::as_widget()`; the widgets are
  self-contained and need no server.
