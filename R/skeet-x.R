# skeet-x.R: posting to X (Twitter) with OAuth 2.0 user tokens. Started 2026-12-01 as
# Dropbox/R/bluesky/x-post.R; moved into myutil 2026-12-03. Plan and notes: x-posting-notes.md
# in that folder. Needs httr2, curl and stringi (Suggests). Keys come from .Renviron only.
#
# Keys in C:/Users/friendly/Documents/.Renviron (RStudio's ~/.Renviron):
#   X_CLIENT_ID, X_CLIENT_SECRET, X_ACCESS_TOKEN (expires ~2 h), X_REFRESH_TOKEN
# Refresh tokens ROTATE: each refresh returns a new one and the old one stops working.
# The current pair is cached in x_token_file() and preferred over .Renviron after first use.


x_api <- "https://api.x.com/2"

# base R has %||% only from 4.4.0
`%||%` <- function(a, b) if (is.null(a)) b else a

x_load_env <- function() {
  need_pkgs(c("httr2", "curl", "stringi"))
  if (!nzchar(Sys.getenv("X_CLIENT_ID"))) {
    # R's home differs by machine and by how R is started (see bsky_read_renviron())
    home <- Sys.getenv("USERPROFILE", "C:/Users/friendly")
    cand <- c(Sys.getenv("R_ENVIRON_USER"), path.expand("~/.Renviron"),
              file.path(home, ".Renviron"), file.path(home, "Documents", ".Renviron"),
              Sys.glob(file.path(home, "OneDrive*", "Documents", ".Renviron")))
    for (f in unique(cand[nzchar(cand) & file.exists(cand)])) {
      readRenviron(f)
      if (nzchar(Sys.getenv("X_CLIENT_ID"))) break
    }
  }
  need <- c("X_CLIENT_ID", "X_CLIENT_SECRET")
  miss <- need[!nzchar(Sys.getenv(need))]
  if (length(miss)) stop("Missing in .Renviron: ", paste(miss, collapse = ", "))
  invisible(TRUE)
}

x_token_file <- function() {
  d <- tools::R_user_dir("xpost", "cache")
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  file.path(d, "token.rds")
}

# The cached token, or one built from .Renviron (with unknown expiry) on first use
x_token_cached <- function() {
  f <- x_token_file()
  if (file.exists(f)) return(readRDS(f))
  list(access_token  = Sys.getenv("X_ACCESS_TOKEN"),
       refresh_token = Sys.getenv("X_REFRESH_TOKEN"),
       expires_at    = NA)
}

x_refresh <- function(tok) {
  if (!nzchar(tok$refresh_token %||% "")) stop("No refresh token: regenerate tokens in the X developer portal.")
  resp <- httr2::request(paste0(x_api, "/oauth2/token")) |>
    httr2::req_auth_basic(Sys.getenv("X_CLIENT_ID"), Sys.getenv("X_CLIENT_SECRET")) |>
    httr2::req_body_form(grant_type = "refresh_token",
                  refresh_token = tok$refresh_token,
                  client_id = Sys.getenv("X_CLIENT_ID")) |>
    httr2::req_error(is_error = function(r) FALSE) |>
    httr2::req_perform()
  if (httr2::resp_status(resp) >= 400)
    stop("Token refresh failed (HTTP ", httr2::resp_status(resp), "): ", httr2::resp_body_string(resp),
         "\nIf the refresh token was already used, regenerate tokens in the portal, update ",
         "X_REFRESH_TOKEN in .Renviron, and delete ", x_token_file())
  j <- httr2::resp_body_json(resp)
  new <- list(access_token  = j$access_token,
              refresh_token = j$refresh_token %||% tok$refresh_token,
              expires_at    = Sys.time() + as.numeric(j$expires_in %||% 7200) - 60,
              scope         = j$scope)
  saveRDS(new, x_token_file())     # save at once: the old refresh token is now dead
  new
}

# A working access token: cached if still valid, else refreshed
x_token <- function(force_refresh = FALSE) {
  x_load_env()
  tok <- x_token_cached()
  fresh <- !is.na(tok$expires_at) && Sys.time() < tok$expires_at
  if (force_refresh || !fresh) {
    # first use: the .Renviron access token may still be valid; try it before refreshing
    if (!force_refresh && is.na(tok$expires_at) && nzchar(tok$access_token) &&
        x_me_status(tok$access_token) == 200) return(tok)
    tok <- x_refresh(tok)
  }
  tok
}

# One-time browser login that asks for exactly the scopes we need (the portal's
# "Generate" button doesn't offer media.write). Run in RStudio: it opens x.com, where you click
# "Authorize app". Needs http://127.0.0.1:1410/ in the app's Callback URLs.
x_scopes <- c("tweet.read", "tweet.write", "users.read", "media.write", "offline.access")

#' @rdname x_post_block
#' @export
x_login <- function(scopes = x_scopes, redirect_uri = "http://127.0.0.1:1410/") {
  x_load_env()
  client <- httr2::oauth_client(
    id         = Sys.getenv("X_CLIENT_ID"),
    secret     = Sys.getenv("X_CLIENT_SECRET"),
    token_url  = paste0(x_api, "/oauth2/token"),
    auth       = "header",
    name       = "datavisFriendlyTweets")
  t <- httr2::oauth_flow_auth_code(client,
         auth_url     = "https://x.com/i/oauth2/authorize",
         scope        = paste(scopes, collapse = " "),
         pkce         = TRUE,
         redirect_uri = redirect_uri)
  new <- list(access_token  = t$access_token,
              refresh_token = t$refresh_token,
              expires_at    = as.POSIXct(t$expires_at %||% (as.numeric(Sys.time()) + 7200)) - 60,
              scope         = t$scope)
  saveRDS(new, x_token_file())
  cat("Saved token to", x_token_file(), "\nScopes:", new$scope %||% "?", "\n")
  invisible(TRUE)
}

x_me_status <- function(access_token) {
  httr2::request(paste0(x_api, "/users/me")) |>
    httr2::req_auth_bearer_token(access_token) |>
    httr2::req_error(is_error = function(r) FALSE) |>
    httr2::req_perform() |>
    httr2::resp_status()
}

# Read-only key check: which account do these keys act as?
#' @rdname x_post_block
#' @export
x_whoami <- function() {
  tok <- x_token()
  resp <- httr2::request(paste0(x_api, "/users/me")) |>
    httr2::req_auth_bearer_token(tok$access_token) |>
    httr2::req_error(is_error = function(r) FALSE) |>
    httr2::req_perform()
  cat("HTTP", httr2::resp_status(resp), "\n")
  j <- httr2::resp_body_json(resp)
  if (!is.null(j$data)) cat(sprintf("Keys act as @%s (%s), id %s\n", j$data$username, j$data$name, j$data$id))
  else print(j)
  if (!is.null(tok$scope)) cat("Scopes:", tok$scope, "\n")
  cat("Token cache:", x_token_file(), if (file.exists(x_token_file())) "(saved)" else "(not yet: .Renviron token still valid)", "\n")
  invisible(j)
}

# ============================================================================================
# Posting (added 2026-12-01). Uses the block parser from bsky-post.R (skeet / skeet_thread),
# so the same blocks, ALT lines, "----" threads and comments work for X.
# Endpoints (docs.x.com, read 2026-12-01):
#   images/GIFs : POST /2/media/upload (multipart: media, media_category = tweet_image|tweet_gif)
#   video (mp4) : POST /2/media/upload/initialize (JSON) -> /{id}/append (multipart, segment_index,
#                 media) -> /{id}/finalize; poll GET /2/media/upload?command=STATUS&media_id=
#   alt text    : POST /2/media/metadata  {"id":..., "metadata":{"alt_text":{"text":...}}}
#   post        : POST /2/tweets  {text, media:{media_ids:[...]}, reply:{in_reply_to_tweet_id}}
# ============================================================================================

# skeet-bsky.R keeps a video apart from images (s$video, s$video_alt); X posts any media the
# same way (x_upload tells a video by its extension), so fold a video into the image list
x_media <- function(s) {
  if (length(s$video)) { s$image <- c(s$image, s$video); s$alt <- c(s$alt, s$video_alt) }
  s
}

X_MAX_CHARS   <- 280          # weighted length, see x_length()
X_MAX_IMAGES  <- 4
X_MAX_ALT     <- 1000
X_IMG_BYTES   <- 4900000      # tweet_image limit is 5 MB
X_GIF_BYTES   <- 15000000     # tweet_gif limit
X_HANDLE      <- "datavisFriendly"
x_log_file <- function() file.path(dropbox_dir(), "R/bluesky/x-posted-log.csv")
X_URL_RE      <- "https?://[^\\s]+"

# X's "weighted length" (twitter-text v3), approximately:
#  - each URL counts 23, whatever its length
#  - an emoji (incl. flags, ZWJ sequences, VS16) counts 2
#  - other characters count 1 if in U+0000-10FF, U+2000-200D, U+2010-201F, U+2032-2037, else 2
#    (so Latin with accents, Greek and Cyrillic count 1; CJK and many symbols, e.g. "→", count 2)
#' @rdname x_post_block
#' @export
x_length <- function(text) {
  t <- stringi::stri_trans_nfc(text)
  nurl <- stringi::stri_count_regex(t, X_URL_RE)
  t <- stringi::stri_replace_all_regex(t, X_URL_RE, "")
  g <- stringi::stri_split_boundaries(t, type = "character")[[1]]
  if (!length(g)) return(23L * nurl)
  emoji <- stringi::stri_detect_regex(g, "[\\p{Extended_Pictographic}\\p{Regional_Indicator}\\x{FE0F}]")
  w <- vapply(seq_along(g), function(i) {
    if (emoji[i]) return(2L)
    cp <- utf8ToInt(g[i])
    as.integer(sum(ifelse(cp <= 0x10FF | (cp >= 0x2000 & cp <= 0x200D) |
                          (cp >= 0x2010 & cp <= 0x201F) | (cp >= 0x2032 & cp <= 0x2037), 1L, 2L)))
  }, 0L)
  sum(w) + 23L * nurl
}

is_video <- function(path) grepl("\\.(mp4|mov)$", path, ignore.case = TRUE)

#' @rdname x_post_block
#' @export
x_check_skeet <- function(s) {
  p <- as.character(s$stray_alt)                   # ALT: lines with no image (see parse_part)
  if (!is.null(s$reply_to)) p <- c(p, "a Bluesky reply (\"Reply to:\" line): not for X")
  if (!nzchar(s$text) && !length(s$image)) p <- c(p, "no text and no images")
  n <- x_length(s$text)
  if (n > X_MAX_CHARS) p <- c(p, sprintf("text is %d X-characters (max %d)", n, X_MAX_CHARS))
  vid <- is_video(s$image) | vapply(s$image, function(f) file.exists(f) && is_animated_gif(f), NA)
  if (any(vid) && length(s$image) > 1)
    p <- c(p, "a video or animated GIF must be the only media in its post")
  if (length(s$image) > X_MAX_IMAGES) p <- c(p, sprintf("%d images (max %d)", length(s$image), X_MAX_IMAGES))
  miss <- s$image[!file.exists(s$image)]
  if (length(miss)) p <- c(p, paste("image not found:", miss))
  noalt <- s$image[!nzchar(s$alt)]
  if (length(noalt)) p <- c(p, paste("no ALT text for", basename(noalt)))
  long <- s$image[nchar(s$alt) > X_MAX_ALT]
  if (length(long)) p <- c(p, sprintf("ALT text over %d characters for %s", X_MAX_ALT, basename(long)))
  bh <- regmatches(s$text, gregexpr("@[A-Za-z0-9.-]+\\.bsky\\.social", s$text))[[1]]
  if (length(bh)) p <- c(p, paste("Bluesky handle(s) mean nothing on X:", paste(bh, collapse = ", ")))
  if (file.exists(x_log_file())) {
    log <- utils::read.csv(x_log_file(), encoding = "UTF-8")
    if (s$text %in% log$text) p <- c(p, "this text was posted to X before (see x-posted-log.csv)")
  }
  p
}

x_print <- function(s, label = attr(s, "source")) {
  cat("----", if (!is.null(label)) label, "---- [X]\n")
  cat(s$text, "\n")
  cat(sprintf("[%d X-characters, max %d]\n", x_length(s$text), X_MAX_CHARS))
  for (i in seq_along(s$image)) {
    sz <- if (file.exists(s$image[i])) sprintf("%.0f KB", file.size(s$image[i]) / 1024) else "MISSING"
    cat(sprintf("Image %d: %s (%s)\n   ALT: %s\n", i, basename(s$image[i]), sz,
                if (nzchar(s$alt[i])) s$alt[i] else "<none>"))
  }
}

# Perform a request with the current token; stop with X's error message on failure
x_req <- function(path) {
  httr2::request(paste0(x_api, path)) |>
    httr2::req_auth_bearer_token(x_token()$access_token) |>
    httr2::req_error(is_error = function(r) FALSE)
}
x_perform <- function(req, what) {
  resp <- httr2::req_perform(req)
  st <- httr2::resp_status(resp)
  if (st >= 400) stop(what, " failed (HTTP ", st, "): ", httr2::resp_body_string(resp), call. = FALSE)
  if (length(httr2::resp_body_raw(resp))) httr2::resp_body_json(resp) else list()
}

x_wait_processing <- function(id, info) {
  while (!is.null(info) && info$state %in% c("pending", "in_progress")) {
    Sys.sleep(info$check_after_secs %||% 1)
    j <- x_req(sprintf("/media/upload?command=STATUS&media_id=%s", id)) |>
      x_perform("media status")
    info <- j$data$processing_info
  }
  if (!is.null(info) && identical(info$state, "failed"))
    stop("X could not process the media: ", jsonlite::toJSON(info, auto_unbox = TRUE), call. = FALSE)
  invisible(TRUE)
}

x_upload_simple <- function(path) {
  anim <- is_animated_gif(path)
  f <- if (anim) path else fit_image(path, X_IMG_BYTES)
  if (anim && file.size(f) > X_GIF_BYTES) stop(basename(path), " is over X's 15 MB GIF limit")
  j <- x_req("/media/upload") |>
    httr2::req_body_multipart(media = curl::form_file(f),
                       media_category = if (anim) "tweet_gif" else "tweet_image") |>
    x_perform(paste("upload of", basename(path)))
  x_wait_processing(j$data$id, j$data$processing_info)
  j$data$id
}

x_upload_video <- function(path, chunk = 4 * 1024^2) {
  size <- file.size(path)
  j <- x_req("/media/upload/initialize") |>
    httr2::req_body_json(list(media_type = "video/mp4", total_bytes = size, media_category = "tweet_video")) |>
    x_perform("video upload (initialize)")
  id <- j$data$id
  con <- file(path, "rb"); on.exit(close(con))
  seg <- 0L
  repeat {
    bytes <- readBin(con, "raw", chunk)
    if (!length(bytes)) break
    x_req(sprintf("/media/upload/%s/append", id)) |>
      httr2::req_body_multipart(segment_index = as.character(seg),
                         media = curl::form_data(bytes, type = "application/octet-stream")) |>
      x_perform(sprintf("video upload (segment %d)", seg))
    seg <- seg + 1L
  }
  j <- x_req(sprintf("/media/upload/%s/finalize", id)) |> httr2::req_method("POST") |>
    x_perform("video upload (finalize)")
  x_wait_processing(id, j$data$processing_info)
  id
}

x_set_alt <- function(id, alt) {
  if (!nzchar(alt)) return(invisible(FALSE))
  x_req("/media/metadata") |>
    httr2::req_body_json(list(id = id, metadata = list(alt_text = list(text = substr(alt, 1, X_MAX_ALT))))) |>
    x_perform("setting alt text")
  invisible(TRUE)
}

x_upload <- function(path, alt) {
  id <- if (is_video(path)) x_upload_video(path) else x_upload_simple(path)
  x_set_alt(id, alt)
  id
}

x_post_one <- function(s, reply_to = NULL) {
  ids <- vapply(seq_along(s$image), function(i) x_upload(s$image[i], s$alt[i]), "")
  body <- list()
  if (nzchar(s$text)) body$text <- s$text
  if (length(ids)) body$media <- list(media_ids = as.list(ids))
  if (!is.null(reply_to)) body$reply <- list(in_reply_to_tweet_id = reply_to)
  j <- x_req("/tweets") |> httr2::req_body_json(body) |> x_perform("creating the post")
  j$data$id
}

x_status_url <- function(id) sprintf("https://x.com/%s/status/%s", X_HANDLE, id)

x_log_post <- function(source, url, text) {
  row <- data.frame(posted = format(Sys.time(), "%Y-%m-%d %H:%M"), source = source, url = url, text = text)
  utils::write.table(row, x_log_file(), sep = ",", row.names = FALSE, qmethod = "double",
                     col.names = !file.exists(x_log_file()), append = file.exists(x_log_file()), fileEncoding = "UTF-8")
}

# X API pay-per-use prices (docs.x.com/x-api/getting-started/pricing, read 2026-12-01; they
# change, so check console.x.com). A post whose text has a URL costs over 13x a plain one.
# Media upload had no listed price.
X_PRICE <- list(post = 0.015, post_url = 0.200, alt = 0.005)

x_cost <- function(parts) {
  has_url <- vapply(parts, function(s) grepl(X_URL_RE, s$text, perl = TRUE), NA)
  n_alt <- sum(vapply(parts, function(s) sum(nzchar(s$alt)), 0))
  list(total = sum(ifelse(has_url, X_PRICE$post_url, X_PRICE$post)) + n_alt * X_PRICE$alt,
       n_url = sum(has_url))
}

#' Post skeets to X
#'
#' The X side of [post_block()]: the same skeet blocks, threads and alt text, posted to X
#' (Twitter) with OAuth 2.0 user tokens, and logged in `x-posted-log.csv`.
#'
#' * `x_post_block()` previews a skeet or thread, with X's checks (280 weighted characters,
#'   media, alt text, already posted) and the estimated cost, and posts it with
#'   `dry_run = FALSE`.
#' * `x_check_skeet()` returns the problems; `x_length()` is X's weighted length of a text
#'   (a URL counts 23, an emoji 2).
#' * `x_login()` is a one-time browser login (run in RStudio) that gets the `media.write`
#'   scope; `x_whoami()` is a read-only check of which account the keys act as.
#'
#' Keys: `X_CLIENT_ID`, `X_CLIENT_SECRET` and `X_REFRESH_TOKEN` in `.Renviron`. Refresh tokens
#' rotate, so the current one is cached in `tools::R_user_dir("xpost", "cache")`.
#' X's API is pay-per-use, and a post whose text has a URL costs much more.
#'
#' @param s a skeet or skeet thread, from [skeet_from_file()] or [skeet_from_text()]
#' @param dry_run if `TRUE` (default), only preview and check
#' @param force post even if the checks find problems
#' @param text a post's text
#' @param scopes,redirect_uri OAuth scopes and callback for `x_login()`
#' @return `x_post_block()`: the post URL(s), invisibly; `x_check_skeet()`: a character
#'   vector; `x_length()`: an integer.
#' @export
#' @examples
#' \dontrun{
#' s <- skeet_from_file("C:/Dropbox/Twitter/tweets.txt", 5389)
#' x_post_block(s)                    # preview, with the estimated cost
#' x_post_block(s, dry_run = FALSE)   # post
#' }
x_post_block <- function(s, dry_run = TRUE, force = FALSE) {
  parts <- if (inherits(s, "skeet_thread")) unclass(s) else list(s)
  parts <- lapply(parts, x_media)
  src <- if (is.null(attr(s, "source"))) "pasted" else attr(s, "source")
  n <- length(parts)
  if (n > 1) cat("==== X THREAD of", n, "parts (", src, ") ====\n")
  p <- character()
  for (i in seq_len(n)) {
    x_print(parts[[i]], if (n > 1) sprintf("part %d/%d", i, n) else src)
    pi <- x_check_skeet(parts[[i]])
    if (length(pi)) p <- c(p, if (n > 1) paste0("part ", i, ": ", pi) else pi)
  }
  cost <- x_cost(parts)
  cat(sprintf("Estimated X cost: $%.3f%s\n", cost$total,
              if (cost$n_url) sprintf(" (%d part(s) with a URL at $%.2f each)", cost$n_url, X_PRICE$post_url) else ""))
  if (length(p)) {
    cat("Problems (X):\n", paste0("  - ", p, collapse = "\n"), "\n", sep = "")
    if (!force) { cat("Not posted to X.\n"); return(invisible(NULL)) }
  } else cat("Checks OK (X).\n")
  if (dry_run) { cat("Dry run: not posted to X.\n"); return(invisible(NULL)) }

  urls <- character(); prev <- NULL
  for (i in seq_len(n)) {
    id <- x_post_one(parts[[i]], reply_to = prev)
    prev <- id
    urls[i] <- x_status_url(id)
    x_log_post(if (n > 1) sprintf("%s, thread part %d/%d", src, i, n) else src, urls[i], parts[[i]]$text)
    cat(if (n > 1) sprintf("Posted to X, part %d/%d: %s\n", i, n, urls[i]) else sprintf("Posted to X: %s\n", urls[i]))
  }
  invisible(urls)
}

