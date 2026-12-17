# Post skeets to X

The X side of
[`post_block()`](https://friendly.github.io/myutil/reference/skeets.md):
the same skeet blocks, threads and alt text, posted to X (Twitter) with
OAuth 2.0 user tokens, and logged in `x-posted-log.csv`.

## Usage

``` r
x_login(scopes = x_scopes, redirect_uri = "http://127.0.0.1:1410/")

x_whoami()

x_length(text)

x_check_skeet(s)

x_post_block(s, dry_run = TRUE, force = FALSE)
```

## Arguments

- scopes, redirect_uri:

  OAuth scopes and callback for `x_login()`

- text:

  a post's text

- s:

  a skeet or skeet thread, from
  [`skeet_from_file()`](https://friendly.github.io/myutil/reference/skeets.md)
  or
  [`skeet_from_text()`](https://friendly.github.io/myutil/reference/skeets.md)

- dry_run:

  if `TRUE` (default), only preview and check

- force:

  post even if the checks find problems

## Value

`x_post_block()`: the post URL(s), invisibly; `x_check_skeet()`: a
character vector; `x_length()`: an integer.

## Details

- `x_post_block()` previews a skeet or thread, with X's checks (280
  weighted characters, media, alt text, already posted) and the
  estimated cost, and posts it with `dry_run = FALSE`.

- `x_check_skeet()` returns the problems; `x_length()` is X's weighted
  length of a text (a URL counts 23, an emoji 2).

- `x_login()` is a one-time browser login (run in RStudio) that gets the
  `media.write` scope; `x_whoami()` is a read-only check of which
  account the keys act as.

Keys: `X_CLIENT_ID`, `X_CLIENT_SECRET` and `X_REFRESH_TOKEN` in
`.Renviron`. Refresh tokens rotate, so the current one is cached in
`tools::R_user_dir("xpost", "cache")`. X's API is pay-per-use, and a
post whose text has a URL costs much more.

## Examples

``` r
if (FALSE) { # \dontrun{
s <- skeet_from_file("C:/Dropbox/Twitter/tweets.txt", 5389)
x_post_block(s)                    # preview, with the estimated cost
x_post_block(s, dry_run = FALSE)   # post
} # }
```
