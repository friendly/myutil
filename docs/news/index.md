# Changelog

## myutil 1.12.0

- New `pan_zoom_video(image, keys, file)` makes a pan-and-zoom (“Ken
  Burns”) MP4 of a large image, such as a historical map: the camera
  moves between keyframes (center, zoom, move and hold times, optional
  caption), with eased motion, steady log-scale zoom and sub-pixel crops
  so slow pans don’t judder.
  [`pan_zoom_preview()`](https://friendly.github.io/myutil/reference/pan_zoom_preview.md)
  draws the keyframes on the image to check them before rendering, and
  [`pan_zoom_encode()`](https://friendly.github.io/myutil/reference/pan_zoom_encode.md)
  re-encodes kept frames at another size or quality. The help page has
  measured advice on keeping file size down.
- `pan_zoom_stills(image, keys)` renders the view held at each keyframe,
  at the video’s size and with its caption, as a numbered contact sheet
  (or separate stills), in seconds: a quick way to check framing and
  captions while tweaking keyframes, before the slow render.
- `post_block(s, reply_to = <link>)` posts a skeet (or thread) as a
  reply to someone else’s Bluesky post, given its bsky.app link or at://
  URI; a `Reply to: <link>` line in the block does the same. The preview
  looks up the post and shows whose it is and how it starts, and reports
  a link that isn’t a post or a post that doesn’t allow replies. A reply
  to a reply joins the original thread.
  [`x_check_skeet()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  flags such a block as not for X.
- `lint_skeets(file)` checks every block in a tweet file at once
  (length, images, alt text), returning a data frame of problems, so
  they can be fixed before posting day. It skips the posted-log check by
  default (`log = FALSE`), since milestones come round every year.
- `skeets_today(file, date)` finds the skeets for a date (today by
  default) in `milestones_tweets.txt`, by the “Dec 09, 1906” at the
  start of the event line, and previews each one; post with
  `post_block(s[[i]], dry_run = FALSE)`.
- An `ALT:` line that doesn’t follow an image or video path is now
  reported by
  [`check_skeet()`](https://friendly.github.io/myutil/reference/skeets.md)
  and
  [`x_check_skeet()`](https://friendly.github.io/myutil/reference/x_post_block.md),
  with a specific message when it follows a link (only local image files
  are attached) or an unrecognized path. Before, it went into the post
  text (so a skeet was suddenly far over 300 characters), or was
  silently joined to the alt text of an earlier image.
- Alt text now runs on from an `ALT:` line to the next image or video
  path, `----`, or the end of the block: continuation lines no longer
  need their own `ALT:` (before, they went into the post text). A joined
  line that looks like post text (a link, a `#hashtag` header, or a
  🎂/💀/📅 milestone line) is reported, since post text belongs before
  the images.
- A link switched off as `#🔗https://...` (with the link emoji) is now a
  comment line, like `#https://...`.
- `.jfif` and `.avif` image paths are recognized, and converted to JPEG
  when posted; image paths in double quotes (as Windows’ “Copy as path”
  gives them) are accepted.
- Posts without images no longer fail with HTTP 400 “Invalid uri at
  \$.record.embed.external.uri” when Bluesky’s card service returns no
  URL for a link (atrrr 0.2.0 bug): the link preview card is built in
  `link_card()`, using the link itself, and a post goes out without a
  card if none can be made.
- A bare file name, such as `"milestones_tweets.txt"`, is looked for in
  `Dropbox/Twitter` by
  [`skeet_from_file()`](https://friendly.github.io/myutil/reference/skeets.md),
  [`find_skeets()`](https://friendly.github.io/myutil/reference/skeets.md),
  [`lint_skeets()`](https://friendly.github.io/myutil/reference/skeets.md)
  and
  [`skeets_today()`](https://friendly.github.io/myutil/reference/skeets.md).

## myutil 1.11.0

- New skeet-posting tools, moved in from the scripts in
  `Dropbox/R/bluesky` (`bsky-post.R`, `x-post.R`) so they are versioned
  in git rather than synced by Dropbox, after the two machines’ copies
  diverged in a Dropbox conflict (2026-12-03).
  [`skeet_from_file()`](https://friendly.github.io/myutil/reference/skeets.md),
  [`skeet_from_text()`](https://friendly.github.io/myutil/reference/skeets.md),
  [`find_skeets()`](https://friendly.github.io/myutil/reference/skeets.md),
  [`check_skeet()`](https://friendly.github.io/myutil/reference/skeets.md)
  and
  [`post_block()`](https://friendly.github.io/myutil/reference/skeets.md)
  read skeet blocks from a tweet file and post them to Bluesky;
  [`x_post_block()`](https://friendly.github.io/myutil/reference/x_post_block.md),
  [`x_check_skeet()`](https://friendly.github.io/myutil/reference/x_post_block.md),
  [`x_length()`](https://friendly.github.io/myutil/reference/x_post_block.md),
  [`x_login()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  and
  [`x_whoami()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  do the same for X;
  [`gif_to_mp4()`](https://friendly.github.io/myutil/reference/skeets.md)
  and
  [`is_animated_gif()`](https://friendly.github.io/myutil/reference/skeets.md)
  handle animated GIFs. `Dropbox/R/bluesky/post-skeet.R` is now a thin
  command-line driver over these. The data (tweet files, posted logs)
  stay in Dropbox; credentials stay in `.Renviron`. The posting packages
  (atrrr, httr2, curl, stringi) are in Suggests.

## myutil 1.10.0

- [`update_pkgs()`](https://friendly.github.io/myutil/reference/update_pkgs.md)
  gains a `skip` argument, for packages not to update
  (e.g. `skip = "rjags"`). Its check for open RStudio sessions now also
  finds `rsession-utf8.exe`, the name that current RStudio uses for its
  R process.
- New
  [`upgrade_r_library()`](https://friendly.github.io/myutil/reference/upgrade_r_library.md),
  run in a newly installed R to bring over the packages installed under
  an older one. For a patch upgrade (same `x.y`) it copies the package
  folders, so packages from GitHub, r-universe, R-Forge and local files
  come along without reinstalling; for a minor upgrade it reinstalls
  each package from where it came from. Packages the new R already has
  are left alone; `translations` and packages built under R \< 4.0 are
  skipped; packages installed from local files are listed. With
  `check = TRUE` (default), the packages brought over are test-loaded in
  fresh R processes, in batches; `dry_run = TRUE` shows the plan.
- New
  [`installed_pkg_sources()`](https://friendly.github.io/myutil/reference/installed_pkg_sources.md):
  classifies installed packages by where they came from (CRAN, another
  repository such as an r-universe, R-Forge, Bioconductor,
  GitHub/GitLab/Bitbucket, local), from the `Repository` and `Remote*`
  fields in their `DESCRIPTION`. Packages that declare
  `Priority: optional` (e.g. `deming`) are included; only base and
  recommended packages are left out.
- New
  [`outdated_pkgs()`](https://friendly.github.io/myutil/reference/outdated_pkgs.md):
  packages whose *version* on CRAN is newer than the installed one.
  [`old.packages()`](https://rdrr.io/r/utils/update.packages.html) can
  flag hundreds of packages whose version hasn’t changed (e.g., right
  after an R upgrade), which
  [`update.packages()`](https://rdrr.io/r/utils/update.packages.html)
  then reinstalls for nothing. Also shows the newest binary version and
  marks packages whose newer version is so far only available as source.
- [`update_pkgs()`](https://friendly.github.io/myutil/reference/update_pkgs.md)
  decides what to update with
  [`outdated_pkgs()`](https://friendly.github.io/myutil/reference/outdated_pkgs.md)
  rather than `old.packages(checkBuilt = TRUE)`, over the CRAN and
  Bioconductor repositories in one pass (replacing
  `BiocManager::install(update = TRUE)`, which has the same problem), so
  it no longer reinstalls same-version packages. New argument `source`
  (default `TRUE`): `FALSE` skips updates that are so far source-only.
- [`save_installed_pkgs()`](https://friendly.github.io/myutil/reference/save_installed_pkgs.md)
  also saves `pkginfo`, the output of
  [`installed_pkg_sources()`](https://friendly.github.io/myutil/reference/installed_pkg_sources.md),
  and
  [`restore_installed_pkgs()`](https://friendly.github.io/myutil/reference/restore_installed_pkgs.md)
  uses it to reinstall each package from where it came from, skipping
  packages already installed. Files saved by earlier versions still work
  (CRAN only).
- [`update_github()`](https://friendly.github.io/myutil/reference/update_github.md)
  uses
  [`remotes::install_github()`](https://remotes.r-lib.org/reference/install_github.html);
  it imported
  [`devtools::install_github()`](https://devtools.r-lib.org/reference/install-deprecated.html),
  although devtools is only suggested, which made `R CMD check` fail.
- Fixes so that `R CMD check` is clean (0/0/0):
  - [`ls.objects()`](https://friendly.github.io/myutil/reference/ls.objects.md)
    failed when there were no objects (as in a clean session); the
    example `pattern = "*lm"` was not a valid regular expression.
  - [`setwd()`](https://friendly.github.io/myutil/reference/setwd.md)/[`cd()`](https://friendly.github.io/myutil/reference/cd.md)
    kept the previous directory in `.lastdir` in the user’s workspace;
    it is now kept inside the package.
  - [`dropbox_folder()`](https://friendly.github.io/myutil/reference/dropbox_folder.md)
    no longer calls
    [`require(jsonlite)`](https://jeroen.r-universe.dev/jsonlite) (it is
    imported).
  - Declared the `utils` functions used by
    [`Rpackages.bib()`](https://friendly.github.io/myutil/reference/Rpackages.bib.md),
    [`update_pkgs()`](https://friendly.github.io/myutil/reference/update_pkgs.md)
    and
    [`use_data_doc()`](https://friendly.github.io/myutil/reference/use_data_doc.md);
    `.Rbuildignore` covers the pkgdown files; Description is a sentence.

## myutil 1.9.2

- [`Rpackages.bib()`](https://friendly.github.io/myutil/reference/Rpackages.bib.md)
  gains `add.pkg.doi = TRUE`: fills in the CRAN package DOI
  (`10.32614/CRAN.package.<pkg>`) on a package’s own `@Manual` entry
  when its `inst/CITATION` omits it. Restricted to CRAN-installed
  packages, `Manual` entries recognizably about the package itself (not
  vignettes or other software), and entries with no existing DOI.

## myutil 1.9.1

- [`update_pkgs()`](https://friendly.github.io/myutil/reference/update_pkgs.md):
  packages that stay out of date because this session has them loaded
  (e.g., cli, glue, rlang, vctrs) are now actually updated. The old
  retry ran a child process while this session still held their DLLs, so
  it always failed. Now a background R process, started through WMI so
  that it isn’t killed along with this session, waits for the session to
  exit, then installs them and appends the results to the same log.

## myutil 1.9.0

- First version with NEWS
- Added
  [`reset_par()`](https://friendly.github.io/myutil/reference/reset_par.md)
  (2026-09-01: was defined without `@export`/docs since first added, so
  never actually usable as
  [`myutil::reset_par()`](https://friendly.github.io/myutil/reference/reset_par.md);
  now exported and documented)
- Added
  [`use_data_doc()`](https://friendly.github.io/myutil/reference/use_data_doc.md)
- Added
  [`save_installed_pkgs()`](https://friendly.github.io/myutil/reference/save_installed_pkgs.md)
  and
  [`restore_installed_pkgs()`](https://friendly.github.io/myutil/reference/restore_installed_pkgs.md),
  for saving/reinstalling the set of installed packages across an R
  version upgrade
- Added a CRAN release-check workflow, portable across packages:
  [`release_preflight()`](https://friendly.github.io/myutil/reference/release_preflight.md),
  [`release_document()`](https://friendly.github.io/myutil/reference/release_document.md),
  [`release_spelling()`](https://friendly.github.io/myutil/reference/release_spelling.md),
  [`release_spelling_add()`](https://friendly.github.io/myutil/reference/release_spelling_add.md),
  [`release_urls()`](https://friendly.github.io/myutil/reference/release_urls.md),
  [`release_site()`](https://friendly.github.io/myutil/reference/release_site.md),
  [`release_build()`](https://friendly.github.io/myutil/reference/release_build.md),
  [`release_check()`](https://friendly.github.io/myutil/reference/release_check.md),
  [`release_check_win()`](https://friendly.github.io/myutil/reference/release_check_win.md),
  [`release_revdep()`](https://friendly.github.io/myutil/reference/release_revdep.md),
  [`release_cran_comments()`](https://friendly.github.io/myutil/reference/release_cran_comments.md),
  [`release_run_all()`](https://friendly.github.io/myutil/reference/release_run_all.md)
- Enabled markdown roxygen (`Roxygen: list(markdown = TRUE)`)
- Reorganized README.md into categories
- Added
  [`update_pkgs()`](https://friendly.github.io/myutil/reference/update_pkgs.md),
  for non-interactive CRAN + Bioconductor package updates with logging
  and self-locked-DLL retry handling
- Added
  [`Rpackages.bib()`](https://friendly.github.io/myutil/reference/Rpackages.bib.md),
  for maintaining a master BibTeX file of R package citations. Dropped
  the old per-entry CRAN-DOI-stamping step –
  [`citation()`](https://rdrr.io/r/utils/citation.html) already supplies
  the correct DOI (or none) per entry as of R 4.x, and the old step
  clobbered legitimate non-CRAN DOIs on `Book`/`Article`-type citations
  (e.g. `citation("sf")`)
