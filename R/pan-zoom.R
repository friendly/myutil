# Pan-and-zoom ("Ken Burns") videos of a single large image, e.g. a historical map or chart:
# start on the whole image, zoom in, pan across details, zoom back out. Each video frame is a
# crop of the image, scaled to the video size. A table of keyframes says where the camera
# goes; frames in between are interpolated with easing.
#
# Prototype (2026-12-13), modeled on a Le Cartographe Bluesky video
# (bsky.app/profile/lecartographe.bsky.social/post/3n4iit7vwbk2n). Possible later home:
# milestoneR.
#
# Design notes:
# - Coordinates are fractions of the image (0-1, from the top left), so keyframes don't
#   depend on the resolution of the scan. zoom = 1 fits the whole image in the frame.
# - Zoom is interpolated on the log scale, so zooming 1 -> 2 takes as long as 2 -> 4 and
#   looks steady.
# - Smooth motion needs sub-pixel crops: integer crops make slow pans judder when zoomed
#   in. render_view() crops a slightly larger integer box, scales it, then crops the
#   fractional offset in output pixels.
# - Speed: a pyramid of half-size copies; each frame is cut from the smallest copy that
#   still has at least as many pixels as the output.
# - Encoding uses ffmpeg_path() (skeet-bsky.R): H.264, yuv420p, +faststart, which Bluesky
#   accepts (max 3 min, 100 MB).

#' Pan-and-zoom video of a large image
#'
#' Makes an MP4 that moves a virtual camera over a still image -- typically showing the
#' whole image, zooming into a detail, panning across others and zooming back out (the
#' "Ken Burns" effect). Useful for historical maps and charts whose details are too
#' small to read when the whole image is shown.
#'
#' @param image path to the image (or a `magick-image`)
#' @param keys a data frame of keyframes, one row per camera stop, in order, with columns
#'   \describe{
#'     \item{`x`, `y`}{center of the view, as fractions of the image width and height,
#'       from the top left}
#'     \item{`zoom`}{magnification: 1 shows the whole image, 4 shows a quarter of the
#'       full view's width}
#'     \item{`move`}{seconds to travel from the previous keyframe to this one (ignored
#'       for the first row). Default 2}
#'     \item{`hold`}{seconds to stay at this keyframe. Default 1}
#'     \item{`caption`}{optional text shown at the bottom while holding at this keyframe}
#'   }
#'   See [pan_zoom_preview()] to check the keyframes before rendering.
#' @param file output `.mp4` file
#' @param size output width and height in pixels. Square (the default) suits Bluesky's
#'   feed; use e.g. `c(1920, 1080)` for widescreen
#' @param fps frames per second
#' @param bg color around the image when the frame is wider (or taller) than the image
#' @param ease easing between keyframes: `"smooth"` (slow in, slow out) or `"linear"`
#' @param crf x264 quality: lower is better and bigger. See "File size" below
#' @param caption_size,caption_color,caption_box font size, text color and background
#'   box color for captions
#' @param frames_dir directory for the frame images; a temporary directory by default,
#'   deleted afterwards unless `keep_frames = TRUE`
#' @param keep_frames keep the frame images?
#' @param verbose report progress?
#' @return the path to the video, invisibly
#'
#' @section Workflow:
#' 1. Find coordinates with `pan_zoom_preview(image)`, which draws a 10% grid.
#' 2. Write the keyframes (a CSV file is handy) and check them with
#'    `pan_zoom_preview(image, keys)`, which draws each view as a numbered rectangle.
#'    See each view as the video will show it, caption included, with
#'    [pan_zoom_stills()]: seconds, rather than minutes for the video. Tweak and repeat.
#' 3. Render with `pan_zoom_video(image, keys, file, keep_frames = TRUE, frames_dir = "frames")`.
#'    Rendering is the slow part (about 0.12 s a frame at 1080 x 1080).
#' 4. If the file is too big, re-encode the kept frames with [pan_zoom_encode()], which takes
#'    seconds, rather than rendering again.
#'
#' @section File size:
#' Measured on a 43.5 s tour (1305 frames, 8 stops) of a 5149 x 5951 scan of a detailed
#' 1884 map (Carte figurative des expeditions de voyageurs ...):
#'
#' | size | crf | MB |
#' |---|---|---|
#' | 1080 | 20 | 51.2 |
#' | 1080 | 23 | 32.9 |
#' | 1080 | 26 | 21.2 |
#' | 1080 | 28 | 15.8 |
#' | 720  | 20 | 20.6 |
#' | 720  | 23 | 13.9 |
#' | 720  | 26 |  9.3 |
#'
#' What matters, and what doesn't:
#' - **Camera motion costs almost everything; holds are nearly free.** In the tour above
#'   (crf 23), the 645 moving frames took 31.5 MB (50 KB a frame), the 660 held frames
#'   1.4 MB (2 KB a frame). So long pauses are cheap; long, slow pans over detailed areas
#'   are what make a file big. Shorten `move` times, or pan over fewer busy areas.
#' - **`crf`** is the main dial: 20 -> 28 cut the file by 70%. At 1080, crf 28 still kept
#'   the hatching in the map's squares, and the text was as sharp as at crf 20.
#' - **Output size**: 720 x 720 is about 40% of 1080 x 1080 at the same crf. Fine
#'   hatching softens, but text stays readable.
#' - **Bluesky re-encodes uploads** and (for the video checked) offers only 360p and 720p
#'   versions, so 1080 detail never reaches the feed. For Bluesky, 720 at crf 20-23 is
#'   plenty; keep 1080 for a blog, slides or YouTube. Bluesky's limits are 100 MB and
#'   3 minutes.
#' - **No help**: 24 instead of 30 fps (32.8 vs 32.9 MB: fewer frames, but each one is
#'   bigger), and x264's `preset = "slow"` (33.4 MB).
#' - For a hard limit, re-encode with a capped bitrate: `pan_zoom_encode(..., maxrate = "3M")`
#'   gave 12.7 MB for the same tour at 1080.
#'
#' Rule of thumb, for a detailed map: about 1.5 MB per second of camera motion at
#' 1080 / crf 23, and about 0.6 MB at 720 / crf 23. Plainer images are smaller.
#'
#' @seealso [pan_zoom_preview()], [pan_zoom_encode()], [gif_to_mp4()], [post_block()]
#' @export
#' @examples
#' \dontrun{
#' keys <- data.frame(
#'   x    = c(0.50, 0.23, 0.59, 0.50),
#'   y    = c(0.50, 0.13, 0.19, 0.50),
#'   zoom = c(1,    4,    4,    1),
#'   move = c(0,    2,    4,    2),
#'   hold = c(2,    3,    2,    2)
#' )
#' pan_zoom_preview("map.jpg", keys)
#' pan_zoom_video("map.jpg", keys, "map-tour.mp4")
#' }
pan_zoom_video <- function(image, keys, file = "pan-zoom.mp4",
                           size = c(1080, 1080), fps = 30,
                           bg = "white", ease = c("smooth", "linear"), crf = 23,
                           caption_size = 36, caption_color = "white",
                           caption_box = "#00000099",
                           frames_dir = NULL, keep_frames = FALSE, verbose = TRUE) {
  if (!requireNamespace("magick", quietly = TRUE)) stop("pan_zoom_video() needs the magick package")
  ease <- match.arg(ease)
  size <- as.integer(2 * round(size / 2))          # x264 needs even dimensions
  keys <- pz_check_keys(keys)

  src  <- pz_prepare(image, size, bg)
  path <- pz_path(src, keys, fps, ease)

  if (is.null(frames_dir)) frames_dir <- tempfile("pan-zoom-")
  dir.create(frames_dir, showWarnings = FALSE, recursive = TRUE)
  if (!keep_frames) on.exit(unlink(frames_dir, recursive = TRUE), add = TRUE)

  n <- nrow(path)
  if (verbose) message(sprintf("Rendering %d frames (%.1f s at %d fps, %dx%d) ...",
                               n, n / fps, fps, size[1], size[2]))
  fname <- file.path(frames_dir, sprintf("frame_%05d.jpg", seq_len(n)))
  last <- NULL
  t0 <- Sys.time()
  for (i in seq_len(n)) {
    key <- path[i, c("cx", "cy", "vw", "caption")]
    # held frames repeat the previous one: copy the file instead of rendering again
    if (!is.null(last) && identical(key, last)) {
      file.copy(fname[i - 1], fname[i])
    } else {
      fr <- pz_render_view(src, path$cx[i], path$cy[i], path$vw[i], size)
      if (!is.na(path$caption[i]) && nzchar(path$caption[i]))
        fr <- pz_caption(fr, path$caption[i], caption_size, caption_color, caption_box)
      magick::image_write(fr, fname[i], format = "jpeg", quality = 95)
    }
    last <- key
    if (verbose && i %% 100 == 0)
      message(sprintf("  %d / %d  (%.0f s)", i, n, as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  }

  pan_zoom_encode(frames_dir, file, fps = fps, crf = crf, verbose = verbose)
}

#' Encode pan-and-zoom frames as an MP4
#'
#' The encoding step of [pan_zoom_video()], on its own: re-encode frames kept with
#' `keep_frames = TRUE` at another quality or size, in seconds rather than the minutes
#' that rendering takes. See the "File size" section of [pan_zoom_video()].
#'
#' @param frames_dir directory of `frame_00001.jpg`, `frame_00002.jpg`, ...
#' @param file output `.mp4` file
#' @param fps frames per second (must match how the frames were made, or the video runs
#'   faster or slower)
#' @param crf x264 quality: lower is better and bigger
#' @param size optional output width and height, to scale the frames down,
#'   e.g. `c(720, 720)`
#' @param maxrate optional cap on the bitrate, e.g. `"3M"`, for a hard limit on file size
#'   (roughly `maxrate` x seconds / 8, in MB)
#' @param verbose report the result?
#' @return the path to the video, invisibly
#' @export
#' @examples
#' \dontrun{
#' pan_zoom_video("map.jpg", keys, "map-1080.mp4", frames_dir = "frames", keep_frames = TRUE)
#' pan_zoom_encode("frames", "map-720.mp4", size = c(720, 720))     # for Bluesky
#' pan_zoom_encode("frames", "map-small.mp4", crf = 28)
#' }
pan_zoom_encode <- function(frames_dir, file, fps = 30, crf = 23, size = NULL,
                            maxrate = NULL, verbose = TRUE) {
  n <- length(list.files(frames_dir, pattern = "^frame_[0-9]{5}\\.jpg$"))
  if (n == 0) stop("no frame_NNNNN.jpg files in ", frames_dir)
  vf <- if (!is.null(size)) {
    size <- as.integer(2 * round(size / 2))
    c("-vf", shQuote(sprintf("scale=%d:%d:flags=lanczos", size[1], size[2])))
  }
  rate <- if (!is.null(maxrate)) {
    bufsize <- sub("^([0-9.]+)", "", maxrate)
    c("-maxrate", maxrate, "-bufsize", paste0(2 * as.numeric(sub("[^0-9.].*$", "", maxrate)), bufsize))
  }
  args <- c("-y", "-loglevel", "error", "-framerate", fps,
            "-i", shQuote(file.path(frames_dir, "frame_%05d.jpg")), vf,
            "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", crf, rate,
            "-movflags", "+faststart", shQuote(file))
  status <- system2(ffmpeg_path(), args)
  if (!identical(status, 0L) || !file.exists(file)) stop("ffmpeg failed to write ", file)
  if (verbose) message(sprintf("Wrote %s (%.1f MB, %.1f s)", file,
                               file.size(file) / 2^20, n / fps))
  invisible(file)
}

#' Preview the keyframes of a pan-and-zoom video
#'
#' Draws the view of each keyframe of [pan_zoom_video()] as a numbered rectangle on a
#' reduced copy of the image, with a 10% grid to help choose coordinates.
#'
#' @inheritParams pan_zoom_video
#' @param keys keyframes, as for [pan_zoom_video()]. May be `NULL` to show just the grid
#' @param width width of the preview image in pixels
#' @param grid draw a grid at every 10% of the width and height?
#' @param col color for the keyframe rectangles
#' @param file if given, write the preview there (e.g. a `.png`); otherwise it is returned
#' @return the preview as a `magick-image` (invisibly if written to `file`)
#' @export
pan_zoom_preview <- function(image, keys = NULL, size = c(1080, 1080), width = 1000,
                             grid = TRUE, bg = "white", col = "red", file = NULL) {
  if (!requireNamespace("magick", quietly = TRUE)) stop("pan_zoom_preview() needs the magick package")
  img <- if (inherits(image, "magick-image")) image else magick::image_read(image)
  info <- magick::image_info(img)
  W <- info$width; H <- info$height
  img <- magick::image_resize(img, sprintf("%dx", as.integer(width)))
  f <- width / W                      # preview pixels per image pixel
  w <- width; h <- round(H * f)

  out <- magick::image_draw(img)
  if (grid) {
    gx <- seq(0, 1, by = 0.1)
    graphics::abline(v = gx * w, h = gx * h, col = "#0000FF55", lty = 3)
    graphics::text(gx[-c(1, 11)] * w, 12, format(gx[-c(1, 11)]), col = "blue", cex = 0.9)
    graphics::text(14, gx[-c(1, 11)] * h, format(gx[-c(1, 11)]), col = "blue", cex = 0.9)
  }
  if (!is.null(keys)) {
    keys <- pz_check_keys(keys)
    a <- size[1] / size[2]
    full_w <- max(W, H * a)            # view width in image pixels at zoom = 1
    for (k in seq_len(nrow(keys))) {
      vw <- full_w / keys$zoom[k]; vh <- vw / a
      cx <- keys$x[k] * W; cy <- keys$y[k] * H
      graphics::rect((cx - vw / 2) * f, (cy - vh / 2) * f, (cx + vw / 2) * f, (cy + vh / 2) * f,
                     border = col, lwd = 3)
      graphics::text(cx * f, cy * f, k, col = col, cex = 2.5, font = 2)
    }
  }
  grDevices::dev.off()
  if (!is.null(file)) {
    magick::image_write(out, file)
    return(invisible(out))
  }
  out
}

#' Stills of the keyframe views of a pan-and-zoom video
#'
#' Renders the view held at each keyframe of [pan_zoom_video()], at the video's size and
#' with its caption, exactly as it will appear in the video -- in seconds rather than the
#' minutes a full render takes. Use it to check framing, legibility and captions while
#' tweaking the keyframes; [pan_zoom_preview()] shows instead where the views lie on the
#' whole image.
#'
#' @inheritParams pan_zoom_video
#' @param which keyframes to render (row numbers of `keys`); all by default
#' @param sheet combine the stills into one contact sheet? If `FALSE`, return them as a
#'   multi-image `magick-image`, one per keyframe
#' @param ncol number of columns in the contact sheet
#' @param number label each still with its keyframe number, at the top left?
#' @param file if given, write the contact sheet there (e.g. a `.png`, or `.jpg` to keep it
#'   small), or with `sheet = FALSE` one file per still, numbered: `file = "key.png"` writes
#'   `key-01.png`, `key-02.png`, ...
#' @return the contact sheet, or the stills, as a `magick-image` (invisibly if written to
#'   `file`)
#' @seealso [pan_zoom_preview()], [pan_zoom_video()]
#' @export
#' @examples
#' \dontrun{
#' keys <- read.csv("map-keys.csv")
#' pan_zoom_stills("map.jpg", keys, size = c(720, 720), caption_size = 24)
#' pan_zoom_stills("map.jpg", keys, which = 3)          # tweak one stop, look again
#' }
pan_zoom_stills <- function(image, keys, which = NULL, size = c(1080, 1080), bg = "white",
                            caption_size = 36, caption_color = "white",
                            caption_box = "#00000099", sheet = TRUE, ncol = 3,
                            number = TRUE, file = NULL) {
  if (!requireNamespace("magick", quietly = TRUE)) stop("pan_zoom_stills() needs the magick package")
  size <- as.integer(2 * round(size / 2))
  keys <- pz_check_keys(keys)
  if (is.null(which)) which <- seq_len(nrow(keys))
  if (any(!which %in% seq_len(nrow(keys)))) stop("which must be row numbers of keys, 1 to ", nrow(keys))

  src  <- pz_prepare(image, size, bg)
  view <- pz_clamp(src, data.frame(cx = src$offx + keys$x[which] * src$W,
                                   cy = src$offy + keys$y[which] * src$H,
                                   vw = src$PW / keys$zoom[which]))
  stills <- lapply(seq_along(which), function(i) {
    fr <- pz_render_view(src, view$cx[i], view$cy[i], view$vw[i], size)
    cap <- keys$caption[which[i]]
    if (!is.na(cap) && nzchar(cap))
      fr <- pz_caption(fr, cap, caption_size, caption_color, caption_box)
    if (number)
      fr <- magick::image_annotate(fr, paste0(" ", which[i], " "), gravity = "northwest",
                                   location = "+12+12", size = round(caption_size * 1.2),
                                   color = "white", boxcolor = "#CC0000CC", weight = 700)
    fr
  })
  stills <- do.call(c, stills)

  if (!sheet) {
    if (!is.null(file)) {
      ext <- tools::file_ext(file)
      out <- sprintf("%s-%02d.%s", tools::file_path_sans_ext(file), which, ext)
      for (i in seq_along(out)) magick::image_write(stills[i], out[i], format = ext)
      return(invisible(stills))
    }
    return(stills)
  }
  ncol <- min(ncol, length(stills))
  out <- magick::image_montage(stills, tile = sprintf("%dx", ncol),
                               geometry = sprintf("%dx%d+6+6", size[1], size[2]), bg = "grey30")
  if (!is.null(file)) {
    magick::image_write(out, file, format = tools::file_ext(file))   # a montage has no format
    return(invisible(out))
  }
  out
}

# ---- internals --------------------------------------------------------------------------

pz_check_keys <- function(keys) {
  keys <- as.data.frame(keys)
  need <- c("x", "y", "zoom")
  miss <- setdiff(need, names(keys))
  if (length(miss)) stop("keys needs column(s): ", paste(miss, collapse = ", "))
  if (is.null(keys$move)) keys$move <- 2
  if (is.null(keys$hold)) keys$hold <- 1
  if (is.null(keys$caption)) keys$caption <- NA_character_
  keys$caption <- as.character(keys$caption)
  if (any(keys$zoom <= 0)) stop("zoom must be positive")
  keys
}

# Pad the image to the output's aspect ratio (so zoom = 1 shows all of it) and build a
# pyramid of half-size copies. Coordinates in the result are in padded full-size pixels.
pz_prepare <- function(image, size, bg) {
  img <- if (inherits(image, "magick-image")) image else magick::image_read(image)
  img <- magick::image_flatten(img)            # one frame, no alpha surprises
  info <- magick::image_info(img)
  W <- info$width; H <- info$height
  a <- size[1] / size[2]
  PW <- ceiling(max(W, H * a)); PH <- ceiling(PW / a)
  if (PH < H) { PH <- H; PW <- ceiling(PH * a) }
  padded <- magick::image_extent(img, sprintf("%dx%d", PW, PH), gravity = "center", color = bg)
  levels <- list(padded)
  # halve until the whole padded image is no bigger than the output
  while (magick::image_info(levels[[length(levels)]])$width / 2 >= size[1]) {
    levels[[length(levels) + 1]] <- magick::image_resize(levels[[length(levels)]], "50%")
  }
  list(levels = levels, W = W, H = H, PW = PW, PH = PH,
       offx = (PW - W) / 2, offy = (PH - H) / 2, aspect = a)
}

# One row per output frame: view center (cx, cy) and width (vw), in padded pixels
pz_path <- function(src, keys, fps, ease) {
  ef <- switch(ease,
               smooth = function(t) t * t * (3 - 2 * t),   # smoothstep
               linear = function(t) t)
  kx  <- src$offx + keys$x * src$W
  ky  <- src$offy + keys$y * src$H
  kvw <- src$PW / keys$zoom
  rows <- list()
  add <- function(cx, cy, vw, cap) rows[[length(rows) + 1]] <<-
    data.frame(cx = cx, cy = cy, vw = vw, caption = cap)
  for (k in seq_len(nrow(keys))) {
    if (k > 1) {
      nf <- max(1, round(keys$move[k] * fps))
      t  <- ef(seq_len(nf) / nf)
      add(kx[k - 1] + t * (kx[k] - kx[k - 1]),
          ky[k - 1] + t * (ky[k] - ky[k - 1]),
          exp(log(kvw[k - 1]) + t * (log(kvw[k]) - log(kvw[k - 1]))),
          NA_character_)
    }
    nh <- round(keys$hold[k] * fps)
    if (nh > 0) add(rep(kx[k], nh), rep(ky[k], nh), rep(kvw[k], nh), keys$caption[k])
  }
  pz_clamp(src, do.call(rbind, rows))
}

# Keep views (cx, cy, vw, in padded pixels) inside the padded image
pz_clamp <- function(src, path) {
  path$vw <- pmin(path$vw, src$PW)
  vh <- path$vw / src$aspect
  path$cx <- pmin(pmax(path$cx, path$vw / 2), src$PW - path$vw / 2)
  path$cy <- pmin(pmax(path$cy, vh / 2), src$PH - vh / 2)
  path
}

# Render the view centered at (cx, cy), vw padded pixels wide, at the output size, with
# sub-pixel accuracy.
pz_render_view <- function(src, cx, cy, vw, size) {
  # pick the smallest pyramid level that still has >= 1 pixel per output pixel
  L <- max(0, min(length(src$levels) - 1, floor(log2(vw / size[1]))))
  img <- src$levels[[L + 1]]
  info <- magick::image_info(img)
  f  <- 2^-L
  vw <- vw * f; vh <- vw * size[2] / size[1]
  x0 <- cx * f - vw / 2; y0 <- cy * f - vh / 2
  ix <- max(0, floor(x0)); iy <- max(0, floor(y0))
  cw <- min(info$width - ix,  ceiling(vw + (x0 - ix)) + 2)
  ch <- min(info$height - iy, ceiling(vh + (y0 - iy)) + 2)
  s  <- size[1] / vw                   # output pixels per level pixel
  crop <- magick::image_crop(img, sprintf("%dx%d+%d+%d", cw, ch, ix, iy))
  crop <- magick::image_resize(crop, sprintf("%dx%d!", round(cw * s), round(ch * s)))
  ox <- round((x0 - ix) * s); oy <- round((y0 - iy) * s)
  fr <- magick::image_crop(crop, sprintf("%dx%d+%d+%d", size[1], size[2], ox, oy))
  # guard against a frame a pixel short from rounding at the image edge
  magick::image_extent(fr, sprintf("%dx%d", size[1], size[2]), gravity = "northwest")
}

pz_caption <- function(fr, text, size, color, box) {
  magick::image_annotate(fr, paste0(" ", text, " "), gravity = "south", location = "+0+30",
                         size = size, color = color, boxcolor = box, weight = 700)
}
