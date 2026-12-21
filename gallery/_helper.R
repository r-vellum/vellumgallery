# Shared setup for every gallery page.
#
# Pages print their plots. In HTML, vellumplot knits a plot to an inline SVG
# (vector, selectable text), which is what a reader's own Quarto or R Markdown
# document shows, so the gallery shows the same.
suppressMessages(library(vellumplot))

# Jitter, sina, sketch wobble and simulated data draw random numbers; seed every
# page so a re-render reproduces the same figures instead of reshuffling them.
set.seed(20261118)

# The gallery index shows a picture of each page on its card, and a listing
# reads that from the page's `image:` field, which has to name an image file
# (an inline SVG is not one). thumb() writes that file: a small PNG of the
# page's lead plot, not shown on the page itself. Call it in an
# `include: false` chunk.
thumb <- function(p, name, dpi = 72) {
  dir.create("figs", showWarnings = FALSE)
  f <- file.path("figs", paste0(name, ".png"))
  render_plot(p, f, dpi = dpi)
  invisible(f)
}

# A plot embedded as a PNG file instead of an inline SVG. Only for the few
# pages that need a raster on the page (see the README).
vg <- function(p, name, dpi = 150) {
  dir.create("figs", showWarnings = FALSE)
  f <- file.path("figs", paste0(name, ".png"))
  render_plot(p, f, dpi = dpi)
  knitr::include_graphics(f)
}

# The animation counterpart of vg(): tween and encode a vellum_animation, then
# embed it. Defaults to an animated PNG (APNG) rather than GIF -- a plot's
# antialiased edges and smooth panel need more than GIF's 256 colours per frame,
# so APNG (full-colour, lossless) is much cleaner. Pass ext = "gif" for the
# smaller, universally-embeddable version.
vg_anim <- function(a, name, ext = "png") {
  dir.create("figs", showWarnings = FALSE)
  f <- file.path("figs", paste0(name, ".", ext))
  anim_save(f, a)
  knitr::include_graphics(f)
}
