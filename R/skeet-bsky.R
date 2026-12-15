# skeet-bsky.R: post "skeets" written in the block format of
#   Dropbox/Twitter/milestones_tweets.txt and tweets.txt
# to Bluesky with atrrr. See Dropbox/R/bluesky/README-posting.md.
#
# Moved into myutil 2026-12-03 from Dropbox/R/bluesky/bsky-post.R; post-skeet.R there now loads
# myutil. The data (tweet files, posted logs) stay in Dropbox. No credentials are in this code:
# they come from .Renviron, and tokens are cached in tools::R_user_dir(). Needs atrrr, magick
# and stringi (in Suggests), and ffmpeg for video. X posting is in skeet-x.R.
#
# Block format: a skeet is a run of non-blank lines, separated from others by blank lines.
#   - text lines                      -> the post text (newlines kept)
#   - a line that is an image path    -> an image (C:\... .jpg/.png/.gif/.webp), up to 4
#   - a line that is a video path     -> a video (C:\... .mp4/.mov/.webm), at most 1, and not
#                                        with images; make one from a GIF with gif_to_mp4()
#   - "ALT: ..." right after an image -> that image's (or video's) alt text. It runs on to the
#                                        next image/video path, "----" or the end of the block:
#                                        later lines, with or without "ALT:", are joined. So
#                                        post text goes before the images.
#   - "ALT: Video: ..." lines         -> ignored (notes about a video, not alt text)
#   - "####" heading lines (e.g. "#### Jan") are ignored, as are commented-out lines:
#     "%...", "#https://...", "#🔗https://..." or "#C:\..." (a URL or image path switched off),
#     and <!-- ... -->
#   - Hashtag header: usually "#TodayinHistory #dataviz #Onthisday #OTD 📊"; #Onthisday
#     (same as #OTD), or occasionally #TodayinHistory, may be left out to stay under 300.
#   - a line that is exactly "----"   -> splits the block into a thread: each part is a
#                                        reply to the one before, with its own text/images
#   - "Reply to: <url>" (first part)  -> post as a reply to that Bluesky post (a bsky.app
#                                        link, or an at:// URI); same as post_block(reply_to =)
#
# Functions:
#   skeet_from_file(file, line)    the block containing `line` (any line of it)
#   skeet_from_text(text)          a block given as a string (pasted text)
#   find_skeets(file, pattern)     index of blocks matching a regex, with line numbers
#   check_skeet(s)                 length, images, alt text, file sizes; returns problems
#   post_block(s, dry_run = TRUE)  preview, or post (dry_run = FALSE) and log it
#   gif_to_mp4(gif, mp4)           convert an animated GIF to an MP4 for posting as a video
#                                  (GIFs posted as images don't animate on Bluesky)
#
# Video: atrrr 0.2.0's post(video =) is broken for local files and has no alt text, so
#   post_video_skeet() uploads the MP4 as a blob and builds the app.bsky.embed.video record
#   itself (with alt and aspect ratio). Bluesky processes the video after posting, so it may
#   take a minute to play. Needs ffmpeg (found on PATH or in the ImageMagick folder).
#
# Login: put BSKY_APP_USER and BSKY_APP_PASS (an *app password*, made at bsky.app >
#   Settings > Privacy and security > App passwords) in .Renviron on each machine.
#   bsky_login() finds .Renviron in any of the usual home folders, tests atrrr's cached
#   token, and logs in again from .Renviron when the token is missing or has expired.
#   (Or, once, in RStudio: atrrr::auth(user = "datavisfriendly.bsky.social").)
#
# Paths work on every machine: Dropbox is C:/Dropbox (on the laptop, a link to
#   C:/Users/friendly/Dropbox); see dropbox_dir().

#' Post skeets to Bluesky (and X) from a tweet file
#'
#' Tools for posting "skeets" written as blocks in a text file, such as
#' `Dropbox/Twitter/tweets.txt`. A block is a run of non-blank lines: text lines, image or video
#' paths, each followed by an `ALT:` line, and `----` lines that split it into a thread.
#' A `Reply to: <url>` line, with the link to someone's Bluesky post, makes it a reply to that
#' post (a thread: its first part replies, the rest follow on).
#' Normally run through `Dropbox/R/bluesky/post-skeet.R`; see `README-posting.md` there.
#'
#' * `skeet_from_file()` reads the block containing `line`; `skeet_from_text()` parses a block
#'   given as a string; `find_skeets()` lists the blocks matching a pattern.
#' * `check_skeet()` returns a character vector of problems (length, images, alt text, an
#'   `ALT:` line with no image before it, already posted).
#' * `lint_skeets()` checks every block in a file at once, so problems can be fixed before
#'   the day a skeet is posted.
#' * `skeets_today()` finds the skeets for a date (today by default): blocks whose event line
#'   starts with that month and day, as in `Dec 08, 1508`, after any emoji. It previews each
#'   one; post one with `post_block(s[[i]], dry_run = FALSE)`.
#' * `post_block()` previews a skeet or thread and, with `dry_run = FALSE`, posts it to
#'   Bluesky and logs it in `posted-log.csv`. [x_post_block()] does the same for X.
#' * `gif_to_mp4()` converts an animated GIF to MP4, since a GIF posted as an image shows only
#'   its first frame; `is_animated_gif()` tells which you have.
#'
#' Login: `BSKY_APP_USER` and `BSKY_APP_PASS` (an app password) in `.Renviron`.
#'
#' @param file a text file of skeet blocks; a bare name not found in the working directory
#'   is looked for in `Dropbox/Twitter`
#' @param log check the posted log for text posted before? `lint_skeets()` skips this by
#'   default, since milestones come round every year
#' @param date a date, or a string such as `"2026-12-09"`; only its month and day are used
#' @param preview print and check each skeet found (a dry run of `post_block()`)
#' @param line any line number inside the block
#' @param text the block, as one string
#' @param pattern a regular expression
#' @param ignore.case passed to [grepl()]
#' @param s a skeet or skeet thread, from `skeet_from_file()` or `skeet_from_text()`
#' @param dry_run if `TRUE` (default), only preview and check
#' @param force post even if the checks find problems
#' @param reply_to optional link to a Bluesky post to reply to, as copied from the app
#'   (`https://bsky.app/profile/<handle>/post/<id>`) or an `at://` URI. Overrides a
#'   `Reply to:` line in the block. The preview (even a dry run) looks up the post, which
#'   needs the login, and shows whose post it is and how it starts
#' @param gif,mp4 paths of the GIF and the MP4 to write
#' @param fps frame rate of the MP4
#' @param path an image file
#' @return `skeet_from_*()`: an object of class `"skeet"` or `"skeet_thread"`;
#'   `find_skeets()`: a data frame of line ranges; `check_skeet()`: a character vector;
#'   `post_block()`: the post URL(s), invisibly; `lint_skeets()`: a data frame with one row
#'   per problem (`start`, `end`, `first`, `problem`); `skeets_today()`: a list of skeets,
#'   named by their first lines, invisibly.
#' @name skeets
#' @examples
#' \dontrun{
#' s <- skeet_from_file("C:/Dropbox/Twitter/tweets.txt", 5389)
#' post_block(s)                    # preview
#' post_block(s, dry_run = FALSE)   # post
#'
#' # a reply to someone else's post (or put "Reply to: <link>" in the block)
#' post_block(s, reply_to = "https://bsky.app/profile/lecartographe.bsky.social/post/3n4iit7vwbk2n")
#'
#' lint_skeets("milestones_tweets.txt")     # problems anywhere in the file
#' s <- skeets_today()                      # today's milestones, previewed
#' post_block(s[[1]], dry_run = FALSE)
#' }
NULL

# atrrr 0.2.0 bug: parse_facets() finds hashtags with "\\W#\\w+", so a hashtag at the very
# start of the text (#TodayinHistory, in every skeet here) is not made a link. Patch it.
# Called by bsky_login(), so it runs just before anything is posted.
bsky_patch_facets <- function() {
  orig <- utils::getFromNamespace("parse_facets", "atrrr")
  if (!is.null(attr(orig, "patched"))) return(invisible(FALSE))
  fixed <- function(text) {
    facets <- orig(text)
    m <- regmatches(text, regexpr("^#\\w+", text, perl = TRUE))
    if (length(m)) facets <- append(facets, list(list(
      index = list(byteStart = 0L, byteEnd = nchar(m, type = "bytes")),
      features = list(list(`$type` = "app.bsky.richtext.facet#tag",
                           tag = sub("^#", "", m))))))
    facets
  }
  attr(fixed, "patched") <- TRUE
  utils::assignInNamespace("parse_facets", fixed, "atrrr")
  invisible(TRUE)
}

need_pkgs <- function(pkgs) {
  miss <- pkgs[!vapply(pkgs, requireNamespace, NA, quietly = TRUE)]
  if (length(miss)) stop("Please install: ", paste(miss, collapse = ", "), call. = FALSE)
}

BSKY_MAX_CHARS  <- 300        # graphemes
BSKY_MAX_IMAGES <- 4
BSKY_MAX_BYTES  <- 950000     # Bluesky's limit is 1,000,000 bytes per image
# The Dropbox folder: C:/Dropbox on every machine (a link on the laptop); the
# C:/Users/friendly/Dropbox fallback covers a machine without that link.
dropbox_dir <- function() {
  d <- c("C:/Dropbox", file.path(Sys.getenv("USERPROFILE"), "Dropbox"))
  d <- d[dir.exists(d)]
  if (!length(d)) stop("Can't find the Dropbox folder (C:/Dropbox)")
  d[1]
}
bsky_log_file <- function() file.path(dropbox_dir(), "R/bluesky/posted-log.csv")
BSKY_USER <- "datavisfriendly.bsky.social"

# .jfif (a JPEG) and .avif are read too; fit_image() converts them to JPEG for posting
img_re <- "^[A-Za-z]:[\\\\/].*\\.(jpe?g|png|gif|webp|jfif|avif)\\s*$"
vid_re <- "^[A-Za-z]:[\\\\/].*\\.(mp4|mov|webm)\\s*$"
BSKY_MAX_VIDEO_BYTES <- 50e6  # Bluesky allows up to 100 MB; keep posts well under that

read_lines_utf8 <- function(file) {
  x <- readLines(file, encoding = "UTF-8", warn = FALSE)
  x[1] <- sub("^\ufeff", "", x[1])                 # drop BOM
  sub("\\s+$", "", x)
}

# Start and end lines of every block in a file
skeet_blocks <- function(lines) {
  nb <- nzchar(trimws(lines))
  r <- rle(nb)
  ends <- cumsum(r$lengths)
  starts <- ends - r$lengths + 1
  data.frame(start = starts[r$values], end = ends[r$values])
}

THREAD_MARK <- "^----\\s*$"
REPLY_RE <- "^\\s*Reply to:\\s*"     # "Reply to: https://bsky.app/profile/.../post/..."

# Lines that are commented out, never posted:
#   "####" headings; "%..." lines; "#" right before a URL or file path (#https://..., #C:\...),
#   also with a link emoji between (#🔗https://...);
#   and everything inside <!-- ... --> (one line or several)
is_comment_line <- function(lines) {
  x <- trimws(lines)
  open  <- grepl("^<!--", x)
  close <- grepl("-->\\s*$", x)
  inside <- (cumsum(open) - cumsum(c(FALSE, utils::head(close, -1)))) > 0
  inside | close | grepl("^####|^%|^#(\U0001F517\\s*)?(https?:|[A-Za-z]:[\\\\/])", x)
}

# A block with "----" lines becomes a thread: a list of skeets, class "skeet_thread"
parse_block <- function(lines) {
  lines <- lines[nzchar(trimws(lines)) & !is_comment_line(lines)]
  if (any(grepl(THREAD_MARK, lines))) {
    grp <- cumsum(grepl(THREAD_MARK, lines))
    parts <- split(lines[!grepl(THREAD_MARK, lines)], grp[!grepl(THREAD_MARK, lines)])
    return(structure(lapply(unname(parts), parse_part), class = "skeet_thread"))
  }
  parse_part(lines)
}

parse_part <- function(lines) {
  text <- character(); image <- character(); alt <- character()
  video <- character(); video_alt <- character()
  stray_alt <- character()                         # ALT: lines with no image or video to go with
  reply_to <- NULL
  last <- ""                                       # was the last media line an image or video?
  prev <- ""                                       # the line before: "media", "alt" or "text"
  prev_line <- ""
  for (ln in lines) {
    if (grepl("^ALT:\\s*Video:", ln, ignore.case = TRUE)) next   # a note, not alt text
    if (grepl(REPLY_RE, ln, ignore.case = TRUE)) {
      reply_to <- trimws(sub(REPLY_RE, "", ln, ignore.case = TRUE))
      next
    }
    # Windows' "Copy as path" puts quotes around a path: take them off
    if (grepl('^\\s*"[A-Za-z]:[\\\\/][^"]*"\\s*$', ln)) ln <- gsub('^\\s*"|"\\s*$', "", ln)
    if (grepl(img_re, ln, ignore.case = TRUE)) {
      image <- c(image, normalizePath(trimws(ln), winslash = "/", mustWork = FALSE))
      alt <- c(alt, "")
      last <- "image"; prev <- "media"
    } else if (grepl(vid_re, ln, ignore.case = TRUE)) {
      video <- c(video, normalizePath(trimws(ln), winslash = "/", mustWork = FALSE))
      video_alt <- c(video_alt, "")
      last <- "video"; prev <- "media"
    } else if (grepl("^ALT:", ln, ignore.case = TRUE)) {
      if (prev %in% c("media", "alt")) {
        a <- trimws(sub("^ALT:\\s*", "", ln, ignore.case = TRUE))
        # several ALT: lines for one image or video are joined
        if (last == "image") alt[length(alt)] <- trimws(paste(alt[length(alt)], a))
        else video_alt[length(video_alt)] <- trimws(paste(video_alt[length(video_alt)], a))
        prev <- "alt"
      } else {
        # an ALT: line after text: usually the image line is a URL, or a path that isn't
        # recognized. It is kept out of the text, and check_skeet() reports it.
        stray_alt <- c(stray_alt, stray_alt_message(prev_line, ln))
      }
    } else if (prev == "alt") {
      # a line after alt text continues it, up to the next image or video path, "----" or
      # the end of the block. A line that looks like post text is still joined, but reported.
      if (last == "image") alt[length(alt)] <- trimws(paste(alt[length(alt)], ln))
      else video_alt[length(video_alt)] <- trimws(paste(video_alt[length(video_alt)], ln))
      if (grepl(alt_suspect_re, ln))
        stray_alt <- c(stray_alt, sprintf(
          "line joined to ALT text looks like post text (put text before the images): \"%s...\"",
          substr(trimws(ln), 1, 50)))
    } else {
      text <- c(text, ln)
      prev <- "text"
    }
    prev_line <- ln
  }
  structure(list(text = paste(text, collapse = "\n"), image = image, alt = alt,
                 video = video, video_alt = video_alt, stray_alt = stray_alt,
                 reply_to = reply_to),
            class = "skeet")
}

# Lines that, after alt text, are probably post text: a link, a hashtag header, or a dated
# milestone line (🎂 born, 💀 died, 📅 event)
alt_suspect_re <- "https?://|^\\s*#[A-Za-z]|^\\s*(\U0001F382|\U0001F480|\U0001F4C5)"

# Why an ALT: line has nothing to describe, from the line before it
stray_alt_message <- function(prev_line, alt_line) {
  alt_start <- substr(trimws(sub("^ALT:\\s*", "", alt_line, ignore.case = TRUE)), 1, 50)
  if (grepl("https?://", prev_line))
    sprintf(paste0("ALT: line follows a link, not an image path (only local image files are ",
                   "attached; download the image and give its path): \"%s...\""), alt_start)
  else if (grepl("\\.[A-Za-z0-9]{3,4}\\s*$", prev_line) && grepl("[\\\\/]", prev_line))
    sprintf(paste0("ALT: line follows \"%s\", which is not read as an image path ",
                   "(it must start with a drive, as C:\\...)"), trimws(prev_line))
  else
    sprintf("ALT: line is not right after an image or video path: \"%s...\"", alt_start)
}

#' @rdname skeets
#' @export
skeet_from_text <- function(text) {
  parse_block(strsplit(text, "\r?\n")[[1]])
}

#' @rdname skeets
#' @export
skeet_from_file <- function(file, line) {
  file <- skeet_file(file)
  lines <- read_lines_utf8(file)
  b <- skeet_blocks(lines)
  i <- which(b$start <= line & b$end >= line)
  if (!length(i)) stop("line ", line, " is blank: give a line inside a skeet")
  s <- parse_block(lines[b$start[i]:b$end[i]])
  attr(s, "source") <- sprintf("%s, lines %d-%d", basename(file), b$start[i], b$end[i])
  s
}

# Which blocks match a pattern (e.g. a name or "Nov 23")? Returns their line ranges
# and the first line that isn't just hashtags.
#' @rdname skeets
#' @export
find_skeets <- function(file, pattern, ignore.case = TRUE) {
  lines <- read_lines_utf8(skeet_file(file))
  b <- skeet_blocks(lines)
  hit <- vapply(seq_len(nrow(b)), function(i)
    any(grepl(pattern, lines[b$start[i]:b$end[i]], ignore.case = ignore.case)), NA)
  b <- b[hit, , drop = FALSE]
  b$first <- vapply(seq_len(nrow(b)), function(i) block_first(lines[b$start[i]:b$end[i]]), "")
  b
}

# The first line of a block that isn't just hashtags or a heading, shortened
block_first <- function(l) {
  l <- l[!grepl("^(#\\S+\\s*)+\\S*$|^####", l)]
  if (length(l)) substr(l[1], 1, 90) else ""
}

# A bare file name (no folder) that isn't in the working directory is looked for in
# Dropbox/Twitter, as post-skeet.R does
skeet_file <- function(file) {
  if (!file.exists(file) && identical(dirname(file), ".")) {
    f2 <- file.path(dropbox_dir(), "Twitter", file)
    if (file.exists(f2)) return(f2)
  }
  if (!file.exists(file)) stop("file not found: ", file)
  file
}

#' @rdname skeets
#' @export
lint_skeets <- function(file, log = FALSE) {
  lines <- read_lines_utf8(skeet_file(file))
  b <- skeet_blocks(lines)
  res <- lapply(seq_len(nrow(b)), function(i) {
    bl <- lines[b$start[i]:b$end[i]]
    if (all(is_comment_line(bl))) return(NULL)      # a heading or a commented-out block
    s <- parse_block(bl)
    p <- if (inherits(s, "skeet_thread")) check_thread(s, log = log) else check_skeet(s, log = log)
    if (length(p)) data.frame(start = b$start[i], end = b$end[i], first = block_first(bl),
                              problem = p)
  })
  out <- do.call(rbind, res)
  if (is.null(out))
    out <- data.frame(start = integer(), end = integer(), first = character(),
                      problem = character())
  message(sprintf("%d problem(s) in %d of %d blocks", nrow(out), length(unique(out$start)),
                  nrow(b)))
  out
}

#' @rdname skeets
#' @export
skeets_today <- function(file = "milestones_tweets.txt", date = Sys.Date(), preview = TRUE) {
  file <- skeet_file(file)
  date <- as.Date(date)
  mon <- month.abb[as.integer(format(date, "%m"))]
  day <- as.integer(format(date, "%d"))
  # the date starts the event line, after any emoji: "Dec 08, 1508 ...", "Jun 13, 1580 ..."
  pat <- sprintf("^[^A-Za-z0-9]*%s 0?%d, [0-9]{3,4}", mon, day)
  b <- find_skeets(file, pat, ignore.case = FALSE)
  if (!nrow(b)) {
    message(sprintf("No skeets for %s %d in %s", mon, day, basename(file)))
    return(invisible(list()))
  }
  out <- lapply(b$start, function(l) skeet_from_file(file, l))
  names(out) <- b$first
  if (preview) {
    message(sprintf("%d skeet(s) for %s %d in %s", length(out), mon, day, basename(file)))
    for (s in out) { post_block(s); cat("\n") }
  }
  invisible(out)
}

n_graphemes <- function(x) {
  if (requireNamespace("stringi", quietly = TRUE))
    stringi::stri_count_boundaries(x, type = "character") else nchar(x)
}

#' @rdname skeets
#' @export
check_skeet <- function(s, log = TRUE) {
  p <- as.character(s$stray_alt)                   # ALT: lines with no image (see parse_part)
  n <- n_graphemes(s$text)
  # a media-only post is allowed (e.g. a thread part that just adds pictures)
  if (!nzchar(s$text) && !length(s$image) && !length(s$video)) p <- c(p, "no text and no media")
  if (n > BSKY_MAX_CHARS) p <- c(p, sprintf("text is %d characters (max %d)", n, BSKY_MAX_CHARS))
  if (length(s$image) > BSKY_MAX_IMAGES) p <- c(p, sprintf("%d images (max %d)", length(s$image), BSKY_MAX_IMAGES))
  miss <- s$image[!file.exists(s$image)]
  if (length(miss)) p <- c(p, paste("image not found:", miss))
  noalt <- s$image[!nzchar(s$alt)]
  if (length(noalt)) p <- c(p, paste("no ALT text for", basename(noalt)))
  if (length(s$video)) {
    if (length(s$video) > 1) p <- c(p, sprintf("%d videos (max 1)", length(s$video)))
    if (length(s$image)) p <- c(p, "a post can have images or a video, not both")
    vmiss <- s$video[!file.exists(s$video)]
    if (length(vmiss)) p <- c(p, paste("video not found:", vmiss))
    big <- s$video[file.exists(s$video) & file.size(s$video) > BSKY_MAX_VIDEO_BYTES]
    if (length(big)) p <- c(p, paste("video too large:", basename(big)))
    vnoalt <- s$video[!nzchar(s$video_alt)]
    if (length(vnoalt)) p <- c(p, paste("no ALT text for", basename(vnoalt)))
  }
  if (log && file.exists(bsky_log_file())) {
    posted <- utils::read.csv(bsky_log_file(), encoding = "UTF-8")
    if (s$text %in% posted$text) p <- c(p, "this text was posted before (see posted-log.csv)")
  }
  p
}

# Shrink an image that is over the size limit; returns the path to post. Formats the sites
# don't take, or don't know by that name (.avif, .jfif), are always converted to JPEG.
fit_image <- function(path, max_bytes = BSKY_MAX_BYTES) {
  ok_format <- grepl("\\.(jpe?g|png|gif|webp)$", path, ignore.case = TRUE)
  if (ok_format && file.size(path) <= max_bytes) return(path)
  img <- magick::image_read(path)
  img <- magick::image_flatten(img)                     # first frame / no alpha issues
  w <- magick::image_info(img)$width
  out <- tempfile(fileext = ".jpg")
  for (scale in c(1, 0.8, 0.64, 0.5, 0.4, 0.3)) {
    for (q in c(90, 80, 70)) {
      im2 <- if (scale < 1) magick::image_resize(img, paste0(round(w * scale), "x")) else img
      magick::image_write(im2, out, format = "jpeg", quality = q)
      if (file.size(out) <= max_bytes) return(out)
    }
  }
  stop("could not shrink ", basename(path), " under ", max_bytes, " bytes")
}

#' @export
print.skeet <- function(x, ...) {
  src <- attr(x, "source")
  cat("----", if (!is.null(src)) src, "----\n")
  if (!is.null(x$reply_to)) cat("Reply to:", x$reply_to, "\n")
  cat(x$text, "\n")
  cat(sprintf("[%d characters]\n", n_graphemes(x$text)))
  for (i in seq_along(x$image)) {
    sz <- if (file.exists(x$image[i])) sprintf("%.0f KB", file.size(x$image[i]) / 1024) else "MISSING"
    cat(sprintf("Image %d: %s (%s)\n   ALT: %s\n", i, basename(x$image[i]), sz,
                if (nzchar(x$alt[i])) x$alt[i] else "<none>"))
  }
  for (i in seq_along(x$video)) {
    v <- x$video[i]
    info <- if (file.exists(v)) {
      d <- tryCatch(video_dims(v), error = function(e) NULL)
      sprintf("%.0f KB%s", file.size(v) / 1024,
              if (length(d)) sprintf(", %dx%d, %.1f s", d$width, d$height, d$seconds) else "")
    } else "MISSING"
    cat(sprintf("Video: %s (%s)\n   ALT: %s\n", basename(v), info,
                if (nzchar(x$video_alt[i])) x$video_alt[i] else "<none>"))
  }
  invisible(x)
}

# ---- video --------------------------------------------------------------------------

# ffmpeg: on PATH, or the copy that comes with ImageMagick
ffmpeg_path <- function() {
  f <- Sys.which("ffmpeg")
  if (nzchar(f)) return(unname(f))
  f <- Sys.glob("C:/Program Files/ImageMagick*/ffmpeg.exe")
  if (length(f)) return(f[length(f)])
  stop("ffmpeg not found (needed for video)")
}

# An animated GIF posted as an image shows only its first frame: post it as a video instead
# (gif_to_mp4). x-post.R uses this too.
#' @rdname skeets
#' @export
is_animated_gif <- function(path)
  grepl("\\.gif$", path, ignore.case = TRUE) && length(magick::image_read(path)) > 1

# Width, height and duration of a video, from ffmpeg's report
video_dims <- function(path) {
  out <- suppressWarnings(system2(ffmpeg_path(), c("-hide_banner", "-i", shQuote(path)),
                                  stdout = TRUE, stderr = TRUE))
  v <- grep("Stream .*Video:", out, value = TRUE)[1]
  wh <- regmatches(v, regexpr("[0-9]{2,5}x[0-9]{2,5}", v))
  dur <- regmatches(out, regexpr("Duration: [0-9:.]+", out))
  hms <- as.numeric(strsplit(sub("Duration: ", "", dur[1]), ":")[[1]])
  wh <- as.integer(strsplit(wh, "x")[[1]])
  list(width = wh[1], height = wh[2], seconds = sum(hms * c(3600, 60, 1)))
}

# An animated GIF as an MP4 (H.264, constant frame rate, so the GIF's timing, including a
# pause at the end, is kept). Even width and height are required by the encoder.
#' @rdname skeets
#' @export
gif_to_mp4 <- function(gif, mp4 = sub("\\.gif$", ".mp4", gif), fps = 16) {
  args <- c("-y", "-loglevel", "error", "-i", shQuote(gif), "-movflags", "+faststart",
            "-pix_fmt", "yuv420p", "-c:v", "libx264", "-crf", "20",
            "-vf", shQuote(sprintf("fps=%d,scale=trunc(iw/2)*2:trunc(ih/2)*2", fps)),
            shQuote(mp4))
  status <- system2(ffmpeg_path(), args)
  if (!identical(status, 0L) || !file.exists(mp4)) stop("ffmpeg failed to convert ", gif)
  invisible(mp4)
}

# Post a skeet with one video. Same record as atrrr::post() builds, plus the video embed
# (with alt text and aspect ratio). `reply` is a list(root, parent) or NULL.
post_video_skeet <- function(text, video, alt = "", reply = NULL) {
  tok <- atrrr:::get_token()
  d <- video_dims(video)
  blob <- atrrr:::com_atproto_repo_upload_blob2(video)
  record <- list(`$type` = "app.bsky.feed.post", text = text,
                 createdAt = format(as.POSIXct(Sys.time(), tz = "UTC"), "%Y-%m-%dT%H:%M:%OS6Z"),
                 langs = list("en"))
  if (!is.null(reply)) record$reply <- reply
  record$embed <- list(`$type` = "app.bsky.embed.video", video = blob$blob, alt = alt,
                       aspectRatio = list(width = d$width, height = d$height))
  facets <- atrrr:::parse_facets(text)
  if (!any(is.na(unlist(facets)))) record$facets <- facets
  # do.call with values, as atrrr::post() does: its request builder re-evaluates the call's
  # arguments in another frame, so local variable names would not be found
  do.call(atrrr:::com_atproto_repo_create_record,
          list(tok[["handle"]], "app.bsky.feed.post", record))
}

# Post one part (text + images or a video); returns the created record (uri, cid)
post_part <- function(s, reply = NULL) {
  if (length(s$video)) return(post_video_skeet(s$text, s$video, s$video_alt, reply))
  imgs <- vapply(s$image, fit_image, "")
  atrrr::post_skeet(text = s$text,
             image = if (length(imgs)) unname(imgs) else NULL,
             image_alt = if (length(imgs)) s$alt else NULL,
             preview_card = if (length(imgs)) FALSE else link_card(s$text),
             .reply = reply, verbose = FALSE)
}

# The link preview card for a post without images, for the first link in its text.
# atrrr 0.2.0 makes one itself, but when Bluesky's card service (cardyb) returns an empty
# url, as it does for some sites, atrrr sends uri = "" and the post fails (HTTP 400
# "Invalid uri at $.record.embed.external.uri"). Here the link itself fills an empty uri, and
# any failure gives no card (FALSE) rather than a failed post.
link_card <- function(text) {
  facets <- atrrr:::parse_facets(text)
  uri <- unlist(lapply(facets, function(f) f$features[[1]]$uri))
  if (!length(uri)) return(FALSE)
  card <- tryCatch(atrrr:::fetch_preview(uri[1]), error = function(e) NULL)
  if (is.null(card)) return(FALSE)
  if (!nzchar(card$external$uri %||% "")) card$external$uri <- uri[1]
  if (is.null(card$external$title)) card$external$title <- ""
  if (is.null(card$external$description)) card$external$description <- ""
  card
}

# Read BSKY_APP_USER / BSKY_APP_PASS from .Renviron if they aren't set yet. R's home (~)
# differs by machine and by how R was started: RStudio's ~ is the Documents folder, which may
# be C:/Users/friendly/Documents or a OneDrive Documents folder; an Rscript started from Git
# Bash has ~ = C:/Users/friendly. So try them all, and use the first that has the password.
bsky_read_renviron <- function() {
  if (nzchar(Sys.getenv("BSKY_APP_PASS"))) return(invisible(TRUE))
  home <- Sys.getenv("USERPROFILE", "C:/Users/friendly")
  cand <- c(Sys.getenv("R_ENVIRON_USER"),
            path.expand("~/.Renviron"),
            file.path(home, ".Renviron"),
            file.path(home, "Documents", ".Renviron"),
            Sys.glob(file.path(home, "OneDrive*", "Documents", ".Renviron")))
  for (f in unique(cand[nzchar(cand) & file.exists(cand)])) {
    readRenviron(f)
    if (nzchar(Sys.getenv("BSKY_APP_PASS"))) return(invisible(TRUE))
  }
  invisible(FALSE)
}

# Make sure atrrr has a working login. A cached token is tested with a cheap read-only call;
# atrrr normally refreshes it, but on a machine that hasn't posted for a while the refresh
# token has expired too (HTTP 400 ExpiredToken). Then, or with no token at all, log in again
# with the app password from .Renviron, which saves a fresh token.
bsky_login <- function() {
  need_pkgs("atrrr")
  bsky_patch_facets()
  tok <- file.path(tools::R_user_dir("atrrr", "cache"), "token.rds")
  if (file.exists(tok)) {
    ok <- tryCatch({ atrrr::get_user_info(BSKY_USER); TRUE }, error = function(e) FALSE)
    if (ok) return(invisible(TRUE))
    message("The saved Bluesky login has expired; logging in again from .Renviron")
  }
  bsky_read_renviron()
  pw <- Sys.getenv("BSKY_APP_PASS")
  if (!nzchar(pw)) stop("Not logged in, and no BSKY_APP_PASS found in .Renviron. Either add ",
                        "BSKY_APP_USER and BSKY_APP_PASS (an app password) to .Renviron, ",
                        "or in RStudio run atrrr::auth(user = \"", BSKY_USER, "\")")
  # overwrite = TRUE: replace the expired token on disk (otherwise auth() asks, and under
  # Rscript the answer is "no", so the expired token stays and the next run fails again)
  atrrr::auth(user = Sys.getenv("BSKY_APP_USER", BSKY_USER), password = pw,
              verbose = FALSE, overwrite = TRUE)
  invisible(TRUE)
}

#' @export
print.skeet_thread <- function(x, ...) {
  src <- attr(x, "source")
  cat("==== THREAD of", length(x), "parts", if (!is.null(src)) paste0("(", src, ")"), "====\n")
  for (i in seq_along(x)) {
    attr(x[[i]], "source") <- sprintf("part %d/%d", i, length(x))
    print(x[[i]])
  }
  invisible(x)
}

check_thread <- function(th, log = TRUE) {
  p <- unlist(lapply(seq_along(th), function(i) {
    pi <- check_skeet(th[[i]], log = log)
    if (length(pi)) paste0("part ", i, ": ", pi)
  }))
  if (is.null(p)) character() else p
}

# The post a reply goes to, from its bsky.app link or at:// URI: the `reply` field of the new
# record (root = the root of the post's thread, or the post itself; parent = the post), plus
# who wrote it and what it says, to show in the preview.
reply_target <- function(url) {
  at <- tryCatch(atrrr:::convert_http_to_at(url), error = function(e) NA_character_)
  if (is.na(at)) stop("not a Bluesky post link: ", url)
  # do.call with values: atrrr re-evaluates the call's arguments elsewhere (see post_video_skeet)
  p <- do.call(atrrr:::app_bsky_feed_get_posts, list(list(at)))$posts
  if (!length(p)) stop("post not found (deleted?): ", url)
  p <- p[[1]]
  root <- p$record$reply$root %||% list(uri = p$uri, cid = p$cid)
  list(reply = list(root = list(uri = root$uri, cid = root$cid),
                    parent = list(uri = p$uri, cid = p$cid)),
       handle = p$author$handle, text = p$record$text %||% "",
       disabled = isTRUE(p$viewer$replyDisabled))
}

# Look up the post to reply to (needs the login), show it, and say what's wrong, if anything
reply_check <- function(url) {
  bsky_login()
  tgt <- tryCatch(reply_target(url), error = function(e) conditionMessage(e))
  if (is.character(tgt)) return(list(target = NULL, problem = paste("reply to:", tgt)))
  txt <- gsub("\\s+", " ", tgt$text)
  if (nchar(txt) > 100) txt <- paste0(substr(txt, 1, 100), "...")
  cat(sprintf("Replying to @%s: \"%s\"\n", tgt$handle, txt))
  list(target = tgt,
       problem = if (tgt$disabled) sprintf("@%s doesn't allow replies to this post", tgt$handle))
}

post_url <- function(uri) sprintf("https://bsky.app/profile/datavisfriendly.bsky.social/post/%s",
                                  sub(".*/", "", uri))

log_post <- function(source, url, text) {
  row <- data.frame(posted = format(Sys.time(), "%Y-%m-%d %H:%M"),
                    source = source, url = url, text = text)
  utils::write.table(row, bsky_log_file(), sep = ",", row.names = FALSE, qmethod = "double",
                     col.names = !file.exists(bsky_log_file()), append = file.exists(bsky_log_file()),
                     fileEncoding = "UTF-8")
}

# Post a thread: part 1 as a normal post, each later part as a reply to the one before
# (same reply chain atrrr::post_thread() builds, but with fit_image() and NULL for no images)
post_thread_block <- function(th, dry_run = TRUE, force = FALSE, reply_to = NULL) {
  print(th)
  p <- check_thread(th)
  tgt <- NULL
  if (!is.null(reply_to)) {
    r <- reply_check(reply_to)
    tgt <- r$target; p <- c(p, r$problem)
  }
  if (length(p)) {
    cat("Problems:\n", paste0("  - ", p, collapse = "\n"), "\n", sep = "")
    if (!force) { cat("Not posted.\n"); return(invisible(NULL)) }
  } else cat("Checks OK.\n")
  if (dry_run) { cat("Dry run: not posted.\n"); return(invisible(NULL)) }

  bsky_login()
  src <- if (is.null(attr(th, "source"))) "pasted" else attr(th, "source")
  # replying to another post: part 1 replies to it, in its thread (same root)
  root <- if (!is.null(tgt)) tgt$reply$root
  prev <- if (!is.null(tgt)) tgt$reply$parent
  urls <- character()
  for (i in seq_along(th)) {
    s <- th[[i]]
    reply <- if (!is.null(root))
      list(root = list(uri = root$uri, cid = root$cid),
           parent = list(uri = prev$uri, cid = prev$cid))
    res <- post_part(s, reply)
    if (is.null(root)) root <- res
    prev <- res
    urls[i] <- post_url(res$uri)
    log_post(sprintf("%s, thread part %d/%d", src, i, length(th)), urls[i], s$text)
    cat(sprintf("Posted part %d/%d: %s\n", i, length(th), urls[i]))
  }
  invisible(urls)
}

#' @rdname skeets
#' @export
post_block <- function(s, dry_run = TRUE, force = FALSE, reply_to = NULL) {
  first <- if (inherits(s, "skeet_thread")) s[[1]] else s
  reply_to <- reply_to %||% first$reply_to
  # so the preview shows the link used
  if (inherits(s, "skeet_thread")) {
    s[[1]]$reply_to <- reply_to
    return(post_thread_block(s, dry_run, force, reply_to))
  }
  s$reply_to <- reply_to
  print(s)
  p <- check_skeet(s)
  tgt <- NULL
  if (!is.null(reply_to)) {
    r <- reply_check(reply_to)
    tgt <- r$target; p <- c(p, r$problem)
  }
  if (length(p)) {
    cat("Problems:\n", paste0("  - ", p, collapse = "\n"), "\n", sep = "")
    if (!force) { cat("Not posted.\n"); return(invisible(NULL)) }
  } else cat("Checks OK.\n")
  if (dry_run) { cat("Dry run: not posted.\n"); return(invisible(NULL)) }

  bsky_login()
  res <- post_part(s, tgt$reply)
  uri <- res$uri
  rkey <- sub(".*/", "", uri)
  url <- sprintf("https://bsky.app/profile/datavisfriendly.bsky.social/post/%s", rkey)
  row <- data.frame(posted = format(Sys.time(), "%Y-%m-%d %H:%M"),
                    source = if (is.null(attr(s, "source"))) "pasted" else attr(s, "source"),
                    url = url, text = s$text)
  utils::write.table(row, bsky_log_file(), sep = ",", row.names = FALSE, qmethod = "double",
                     col.names = !file.exists(bsky_log_file()), append = file.exists(bsky_log_file()),
                     fileEncoding = "UTF-8")
  cat("Posted:", url, "\n")
  invisible(url)
}
