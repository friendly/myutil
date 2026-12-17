# Package index

## All functions

- [`cd()`](https://friendly.github.io/myutil/reference/cd.md) :

  Shorthand for setwd, remembering previous directory A setwd
  replacement, allowing
  [`cd()`](https://friendly.github.io/myutil/reference/cd.md) to be like
  `cd -` on unix (return to last dir)

- [`dropbox_folder()`](https://friendly.github.io/myutil/reference/dropbox_folder.md)
  : Find the Dropbox folder on a Windows machine

- [`eps()`](https://friendly.github.io/myutil/reference/eps.md) :

  Specialized version of postscript for eps files `eps` simply calls
  `postscript` with sensible defaults

- [`installed_pkg_sources()`](https://friendly.github.io/myutil/reference/installed_pkg_sources.md)
  : Where each installed package came from

- [`ls.objects()`](https://friendly.github.io/myutil/reference/ls.objects.md)
  : ls with added information on objects

- [`lsall()`](https://friendly.github.io/myutil/reference/lsall.md) : ls
  with all.names=TRUE by default

- [`magick_collage()`](https://friendly.github.io/myutil/reference/magick_collage.md)
  : Arrange a collection of images into a collage

- [`man()`](https://friendly.github.io/myutil/reference/man.md) : Find
  and display documentation for a package Opens the CRAN documentation
  for a package or builds it from the local R library

- [`my.par()`](https://friendly.github.io/myutil/reference/my.par.md) :
  Set nicer default par()

- [`myutil-package`](https://friendly.github.io/myutil/reference/myutil-package.md)
  [`myutil`](https://friendly.github.io/myutil/reference/myutil-package.md)
  : My R Utility Functions for Rgui

- [`outdated_pkgs()`](https://friendly.github.io/myutil/reference/outdated_pkgs.md)
  : Installed packages with newer versions available

- [`pan_zoom_encode()`](https://friendly.github.io/myutil/reference/pan_zoom_encode.md)
  : Encode pan-and-zoom frames as an MP4

- [`pan_zoom_preview()`](https://friendly.github.io/myutil/reference/pan_zoom_preview.md)
  : Preview the keyframes of a pan-and-zoom video

- [`pan_zoom_stills()`](https://friendly.github.io/myutil/reference/pan_zoom_stills.md)
  : Stills of the keyframe views of a pan-and-zoom video

- [`pan_zoom_video()`](https://friendly.github.io/myutil/reference/pan_zoom_video.md)
  : Pan-and-zoom video of a large image

- [`release_build()`](https://friendly.github.io/myutil/reference/release_build.md)
  : Build a package's tarball, vignettes, and manual

- [`release_check()`](https://friendly.github.io/myutil/reference/release_check.md)
  :

  Run `R CMD check --as-cran` locally

- [`release_checks`](https://friendly.github.io/myutil/reference/release_checks.md)
  : Automate CRAN release checks for a package

- [`release_check_win()`](https://friendly.github.io/myutil/reference/release_check_win.md)
  : Check a package on win-builder (R-devel)

- [`release_cran_comments()`](https://friendly.github.io/myutil/reference/release_cran_comments.md)
  :

  Regenerate a package's `cran-comments.md`

- [`release_document()`](https://friendly.github.io/myutil/reference/release_document.md)
  : Rebuild a package's documentation

- [`release_preflight()`](https://friendly.github.io/myutil/reference/release_preflight.md)
  : Cross-check a package's DESCRIPTION Version/Date against NEWS.md and
  CRAN

- [`release_revdep()`](https://friendly.github.io/myutil/reference/release_revdep.md)
  : Check a package's reverse dependencies

- [`release_run_all()`](https://friendly.github.io/myutil/reference/release_run_all.md)
  : Run every automatable release-check step in sequence

- [`release_site()`](https://friendly.github.io/myutil/reference/release_site.md)
  : Rebuild a package's README and pkgdown site

- [`release_spelling()`](https://friendly.github.io/myutil/reference/release_spelling.md)
  : Spell-check a package

- [`release_spelling_add()`](https://friendly.github.io/myutil/reference/release_spelling_add.md)
  :

  Add specific words to a package's `inst/WORDLIST`

- [`release_urls()`](https://friendly.github.io/myutil/reference/release_urls.md)
  : Check a package's documentation URLs

- [`reset_par()`](https://friendly.github.io/myutil/reference/reset_par.md)
  : Reset graphics parameters to default values

- [`restore_installed_pkgs()`](https://friendly.github.io/myutil/reference/restore_installed_pkgs.md)
  : Reinstall packages from a saved list

- [`rgb2col()`](https://friendly.github.io/myutil/reference/rgb2col.md)
  :

  Find Named Color Closest to Given Hex RGB Colors This function
  calculates the distance (in CIE Lab color space) between the input
  colors (in RGB hex notation) and all named
  [`colors()`](https://rdrr.io/r/grDevices/colors.html) It returns the
  closest named color within a given threshold distance.

- [`Rpackages.bib()`](https://friendly.github.io/myutil/reference/Rpackages.bib.md)
  : Create a BibTeX file for all installed packages or package
  dependencies of an R project

- [`save_installed_pkgs()`](https://friendly.github.io/myutil/reference/save_installed_pkgs.md)
  : Save names of installed packages

- [`setwd()`](https://friendly.github.io/myutil/reference/setwd.md) :
  Set Working Directory and Display in Window Title

- [`short.path()`](https://friendly.github.io/myutil/reference/short.path.md)
  : Return a shortened version of a path

- [`skeet_from_text()`](https://friendly.github.io/myutil/reference/skeets.md)
  [`skeet_from_file()`](https://friendly.github.io/myutil/reference/skeets.md)
  [`find_skeets()`](https://friendly.github.io/myutil/reference/skeets.md)
  [`lint_skeets()`](https://friendly.github.io/myutil/reference/skeets.md)
  [`skeets_today()`](https://friendly.github.io/myutil/reference/skeets.md)
  [`check_skeet()`](https://friendly.github.io/myutil/reference/skeets.md)
  [`is_animated_gif()`](https://friendly.github.io/myutil/reference/skeets.md)
  [`gif_to_mp4()`](https://friendly.github.io/myutil/reference/skeets.md)
  [`post_block()`](https://friendly.github.io/myutil/reference/skeets.md)
  : Post skeets to Bluesky (and X) from a tweet file

- [`sourceDir()`](https://friendly.github.io/myutil/reference/sourceDir.md)
  : Source all R files in a given directory Source all R files in a
  given directory into the current R session. Typically used to test
  some changes in a package without NAMESPACE issues.

- [`update_github()`](https://friendly.github.io/myutil/reference/update_github.md)
  : update_github

- [`update_pkgs()`](https://friendly.github.io/myutil/reference/update_pkgs.md)
  : Update all installed R packages (CRAN + Bioconductor) in one run

- [`upgrade_r_library()`](https://friendly.github.io/myutil/reference/upgrade_r_library.md)
  : Carry an R package library over to a new version of R

- [`use_data_doc()`](https://friendly.github.io/myutil/reference/use_data_doc.md)
  : Generate Outline Documentation for a Data Set in Roxygen Format

- [`x_login()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  [`x_whoami()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  [`x_length()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  [`x_check_skeet()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  [`x_post_block()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  : Post skeets to X
