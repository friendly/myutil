# myutil 1.12.0

* New `pan_zoom_video(image, keys, file)` makes a pan-and-zoom ("Ken Burns") MP4 of a large
  image, such as a historical map: the camera moves between keyframes (center, zoom, move
  and hold times, optional caption), with eased motion, steady log-scale zoom and sub-pixel
  crops so slow pans don't judder. `pan_zoom_preview()` draws the keyframes on the image to
  check them before rendering, and `pan_zoom_encode()` re-encodes kept frames at another
  size or quality. The help page has measured advice on keeping file size down.
* `pan_zoom_stills(image, keys)` renders the view held at each keyframe, at the video's size
  and with its caption, as a numbered contact sheet (or separate stills), in seconds: a
  quick way to check framing and captions while tweaking keyframes, before the slow render.
* `post_block(s, reply_to = <link>)` posts a skeet (or thread) as a reply to someone else's
  Bluesky post, given its bsky.app link or at:// URI; a `Reply to: <link>` line in the block
  does the same. The preview looks up the post and shows whose it is and how it starts, and
  reports a link that isn't a post or a post that doesn't allow replies. A reply to a reply
  joins the original thread. `x_check_skeet()` flags such a block as not for X.
* `lint_skeets(file)` checks every block in a tweet file at once (length, images, alt text),
  returning a data frame of problems, so they can be fixed before posting day. It skips the
  posted-log check by default (`log = FALSE`), since milestones come round every year.
* `skeets_today(file, date)` finds the skeets for a date (today by default) in
  `milestones_tweets.txt`, by the "Dec 09, 1906" at the start of the event line, and previews
  each one; post with `post_block(s[[i]], dry_run = FALSE)`.
* An `ALT:` line that doesn't follow an image or video path is now reported by
  `check_skeet()` and `x_check_skeet()`, with a specific message when it follows a link (only
  local image files are attached) or an unrecognized path. Before, it went into the post text
  (so a skeet was suddenly far over 300 characters), or was silently joined to the alt text of
  an earlier image.
* Alt text now runs on from an `ALT:` line to the next image or video path, `----`, or the
  end of the block: continuation lines no longer need their own `ALT:` (before, they went into
  the post text). A joined line that looks like post text (a link, a `#hashtag` header, or a
  🎂/💀/📅 milestone line) is reported, since post text belongs before the images.
* A link switched off as `#🔗https://...` (with the link emoji) is now a comment line, like
  `#https://...`.
* `.jfif` and `.avif` image paths are recognized, and converted to JPEG when posted; image
  paths in double quotes (as Windows' "Copy as path" gives them) are accepted.
* Posts without images no longer fail with HTTP 400 "Invalid uri at $.record.embed.external.uri" when Bluesky's card service returns no URL for a link
  (atrrr 0.2.0 bug): the link preview card is built in `link_card()`, using the link
  itself, and a post goes out without a card if none can be made.
* A bare file name, such as `"milestones_tweets.txt"`, is looked for in `Dropbox/Twitter`
  by `skeet_from_file()`, `find_skeets()`, `lint_skeets()` and `skeets_today()`.

# myutil 1.11.0

* New skeet-posting tools, moved in from the scripts in `Dropbox/R/bluesky` (`bsky-post.R`,
  `x-post.R`) so they are versioned in git rather than synced by Dropbox, after the two
  machines' copies diverged in a Dropbox conflict (2026-12-03). `skeet_from_file()`,
  `skeet_from_text()`, `find_skeets()`, `check_skeet()` and `post_block()` read skeet blocks
  from a tweet file and post them to Bluesky; `x_post_block()`, `x_check_skeet()`, `x_length()`,
  `x_login()` and `x_whoami()` do the same for X; `gif_to_mp4()` and `is_animated_gif()` handle
  animated GIFs. `Dropbox/R/bluesky/post-skeet.R` is now a thin command-line driver over these.
  The data (tweet files, posted logs) stay in Dropbox; credentials stay in `.Renviron`. The
  posting packages (atrrr, httr2, curl, stringi) are in Suggests.

# myutil 1.10.0

* `update_pkgs()` gains a `skip` argument, for packages not to update (e.g. `skip = "rjags"`).
  Its check for open RStudio sessions now also finds `rsession-utf8.exe`, the name that
  current RStudio uses for its R process.
* New `upgrade_r_library()`, run in a newly installed R to bring over the packages installed
  under an older one. For a patch upgrade (same `x.y`) it copies the package folders, so packages
  from GitHub, r-universe, R-Forge and local files come along without reinstalling; for a minor
  upgrade it reinstalls each package from where it came from. Packages the new R already has are
  left alone; `translations` and packages built under R < 4.0 are skipped; packages installed
  from local files are listed. With `check = TRUE` (default), the packages brought over are
  test-loaded in fresh R processes, in batches; `dry_run = TRUE` shows the plan.
* New `installed_pkg_sources()`: classifies installed packages by where they came from (CRAN,
  another repository such as an r-universe, R-Forge, Bioconductor, GitHub/GitLab/Bitbucket, local),
  from the `Repository` and `Remote*` fields in their `DESCRIPTION`.
  Packages that declare `Priority: optional` (e.g. `deming`) are included; only base and
  recommended packages are left out.
* New `outdated_pkgs()`: packages whose *version* on CRAN is newer than the installed one.
  `old.packages()` can flag hundreds of packages whose version hasn't changed (e.g., right
  after an R upgrade), which `update.packages()` then reinstalls for nothing. Also shows the newest
  binary version and marks packages whose newer version is so far only available as source.
* `update_pkgs()` decides what to update with `outdated_pkgs()` rather than
  `old.packages(checkBuilt = TRUE)`, over the CRAN and Bioconductor repositories in one pass
  (replacing `BiocManager::install(update = TRUE)`, which has the same problem), so it no
  longer reinstalls same-version packages. New argument `source` (default `TRUE`): `FALSE`
  skips updates that are so far source-only.
* `save_installed_pkgs()` also saves `pkginfo`, the output of `installed_pkg_sources()`, and
  `restore_installed_pkgs()` uses it to reinstall each package from where it came from, skipping
  packages already installed. Files saved by earlier versions still work (CRAN only).
* `update_github()` uses `remotes::install_github()`; it imported `devtools::install_github()`,
  although devtools is only suggested, which made `R CMD check` fail.
* Fixes so that `R CMD check` is clean (0/0/0):
    - `ls.objects()` failed when there were no objects (as in a clean session); the example
      `pattern = "*lm"` was not a valid regular expression.
    - `setwd()`/`cd()` kept the previous directory in `.lastdir` in the user's workspace; it is
      now kept inside the package.
    - `dropbox_folder()` no longer calls `require(jsonlite)` (it is imported).
    - Declared the `utils` functions used by `Rpackages.bib()`, `update_pkgs()` and
      `use_data_doc()`; `.Rbuildignore` covers the pkgdown files; Description is a sentence.

# myutil 1.9.2

* `Rpackages.bib()` gains `add.pkg.doi = TRUE`: fills in the CRAN package DOI
  (`10.32614/CRAN.package.<pkg>`) on a package's own `@Manual` entry when its `inst/CITATION`
  omits it. Restricted to CRAN-installed packages, `Manual` entries recognizably about the
  package itself (not vignettes or other software), and entries with no existing DOI.

# myutil 1.9.1

* `update_pkgs()`: packages that stay out of date because this session has them loaded
  (e.g., cli, glue, rlang, vctrs) are now actually updated. The old retry ran a child
  process while this session still held their DLLs, so it always failed. Now a background
  R process, started through WMI so that it isn't killed along with this session, waits
  for the session to exit, then installs them and appends the results to the same log.

# myutil 1.9.0

* First version with NEWS
* Added `reset_par()` (2026-09-01: was defined without `@export`/docs since first added,
  so never actually usable as `myutil::reset_par()`; now exported and documented)
* Added `use_data_doc()`
* Added `save_installed_pkgs()` and `restore_installed_pkgs()`, for saving/reinstalling
  the set of installed packages across an R version upgrade
* Added a CRAN release-check workflow, portable across packages: `release_preflight()`,
  `release_document()`, `release_spelling()`, `release_spelling_add()`, `release_urls()`,
  `release_site()`, `release_build()`, `release_check()`, `release_check_win()`,
  `release_revdep()`, `release_cran_comments()`, `release_run_all()`
* Enabled markdown roxygen (`Roxygen: list(markdown = TRUE)`)
* Reorganized README.md into categories
* Added `update_pkgs()`, for non-interactive CRAN + Bioconductor package updates
  with logging and self-locked-DLL retry handling
* Added `Rpackages.bib()`, for maintaining a master BibTeX file of R package
  citations. Dropped the old per-entry CRAN-DOI-stamping step -- `citation()`
  already supplies the correct DOI (or none) per entry as of R 4.x, and the
  old step clobbered legitimate non-CRAN DOIs on `Book`/`Article`-type
  citations (e.g. `citation("sf")`)

