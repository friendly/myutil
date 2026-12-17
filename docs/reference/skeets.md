# Post skeets to Bluesky (and X) from a tweet file

Tools for posting "skeets" written as blocks in a text file, such as
`Dropbox/Twitter/tweets.txt`. A block is a run of non-blank lines: text
lines, image or video paths, each followed by an `ALT:` line, and `----`
lines that split it into a thread. A `Reply to: <url>` line, with the
link to someone's Bluesky post, makes it a reply to that post (a thread:
its first part replies, the rest follow on). Normally run through
`Dropbox/R/bluesky/post-skeet.R`; see `README-posting.md` there.

## Usage

``` r
skeet_from_text(text)

skeet_from_file(file, line)

find_skeets(file, pattern, ignore.case = TRUE)

lint_skeets(file, log = FALSE)

skeets_today(file = "milestones_tweets.txt", date = Sys.Date(), preview = TRUE)

check_skeet(s, log = TRUE)

is_animated_gif(path)

gif_to_mp4(gif, mp4 = sub("\\.gif$", ".mp4", gif), fps = 16)

post_block(s, dry_run = TRUE, force = FALSE, reply_to = NULL)
```

## Arguments

- text:

  the block, as one string

- file:

  a text file of skeet blocks; a bare name not found in the working
  directory is looked for in `Dropbox/Twitter`

- line:

  any line number inside the block

- pattern:

  a regular expression

- ignore.case:

  passed to [`grepl()`](https://rdrr.io/r/base/grep.html)

- log:

  check the posted log for text posted before? `lint_skeets()` skips
  this by default, since milestones come round every year

- date:

  a date, or a string such as `"2026-12-09"`; only its month and day are
  used

- preview:

  print and check each skeet found (a dry run of `post_block()`)

- s:

  a skeet or skeet thread, from `skeet_from_file()` or
  `skeet_from_text()`

- path:

  an image file

- gif, mp4:

  paths of the GIF and the MP4 to write

- fps:

  frame rate of the MP4

- dry_run:

  if `TRUE` (default), only preview and check

- force:

  post even if the checks find problems

- reply_to:

  optional link to a Bluesky post to reply to, as copied from the app
  (`https://bsky.app/profile/<handle>/post/<id>`) or an `at://` URI.
  Overrides a `Reply to:` line in the block. The preview (even a dry
  run) looks up the post, which needs the login, and shows whose post it
  is and how it starts

## Value

`skeet_from_*()`: an object of class `"skeet"` or `"skeet_thread"`;
`find_skeets()`: a data frame of line ranges; `check_skeet()`: a
character vector; `post_block()`: the post URL(s), invisibly;
`lint_skeets()`: a data frame with one row per problem (`start`, `end`,
`first`, `problem`); `skeets_today()`: a list of skeets, named by their
first lines, invisibly.

## Details

- `skeet_from_file()` reads the block containing `line`;
  `skeet_from_text()` parses a block given as a string; `find_skeets()`
  lists the blocks matching a pattern.

- `check_skeet()` returns a character vector of problems (length,
  images, alt text, an `ALT:` line with no image before it, already
  posted).

- `lint_skeets()` checks every block in a file at once, so problems can
  be fixed before the day a skeet is posted.

- `skeets_today()` finds the skeets for a date (today by default):
  blocks whose event line starts with that month and day, as in
  `Dec 08, 1508`, after any emoji. It previews each one; post one with
  `post_block(s[[i]], dry_run = FALSE)`.

- `post_block()` previews a skeet or thread and, with `dry_run = FALSE`,
  posts it to Bluesky and logs it in `posted-log.csv`.
  [`x_post_block()`](https://friendly.github.io/myutil/reference/x_post_block.md)
  does the same for X.

- `gif_to_mp4()` converts an animated GIF to MP4, since a GIF posted as
  an image shows only its first frame; `is_animated_gif()` tells which
  you have.

Login: `BSKY_APP_USER` and `BSKY_APP_PASS` (an app password) in
`.Renviron`.

## Examples

``` r
if (FALSE) { # \dontrun{
s <- skeet_from_file("C:/Dropbox/Twitter/tweets.txt", 5389)
post_block(s)                    # preview
post_block(s, dry_run = FALSE)   # post

# a reply to someone else's post (or put "Reply to: <link>" in the block)
post_block(s, reply_to = "https://bsky.app/profile/lecartographe.bsky.social/post/3n4iit7vwbk2n")

lint_skeets("milestones_tweets.txt")     # problems anywhere in the file
s <- skeets_today()                      # today's milestones, previewed
post_block(s[[1]], dry_run = FALSE)
} # }
```
