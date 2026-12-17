# Stills of the keyframe views of a pan-and-zoom video

Renders the view held at each keyframe of
[`pan_zoom_video()`](https://friendly.github.io/myutil/reference/pan_zoom_video.md),
at the video's size and with its caption, exactly as it will appear in
the video – in seconds rather than the minutes a full render takes. Use
it to check framing, legibility and captions while tweaking the
keyframes;
[`pan_zoom_preview()`](https://friendly.github.io/myutil/reference/pan_zoom_preview.md)
shows instead where the views lie on the whole image.

## Usage

``` r
pan_zoom_stills(
  image,
  keys,
  which = NULL,
  size = c(1080, 1080),
  bg = "white",
  caption_size = 36,
  caption_color = "white",
  caption_box = "#00000099",
  sheet = TRUE,
  ncol = 3,
  number = TRUE,
  file = NULL
)
```

## Arguments

- image:

  path to the image (or a `magick-image`)

- keys:

  a data frame of keyframes, one row per camera stop, in order, with
  columns

  `x`, `y`

  : center of the view, as fractions of the image width and height, from
    the top left

  `zoom`

  : magnification: 1 shows the whole image, 4 shows a quarter of the
    full view's width

  `move`

  : seconds to travel from the previous keyframe to this one (ignored
    for the first row). Default 2

  `hold`

  : seconds to stay at this keyframe. Default 1

  `caption`

  : optional text shown at the bottom while holding at this keyframe

  See
  [`pan_zoom_preview()`](https://friendly.github.io/myutil/reference/pan_zoom_preview.md)
  to check the keyframes before rendering.

- which:

  keyframes to render (row numbers of `keys`); all by default

- size:

  output width and height in pixels. Square (the default) suits
  Bluesky's feed; use e.g. `c(1920, 1080)` for widescreen

- bg:

  color around the image when the frame is wider (or taller) than the
  image

- caption_size, caption_color, caption_box:

  font size, text color and background box color for captions

- sheet:

  combine the stills into one contact sheet? If `FALSE`, return them as
  a multi-image `magick-image`, one per keyframe

- ncol:

  number of columns in the contact sheet

- number:

  label each still with its keyframe number, at the top left?

- file:

  if given, write the contact sheet there (e.g. a `.png`, or `.jpg` to
  keep it small), or with `sheet = FALSE` one file per still, numbered:
  `file = "key.png"` writes `key-01.png`, `key-02.png`, ...

## Value

the contact sheet, or the stills, as a `magick-image` (invisibly if
written to `file`)

## See also

[`pan_zoom_preview()`](https://friendly.github.io/myutil/reference/pan_zoom_preview.md),
[`pan_zoom_video()`](https://friendly.github.io/myutil/reference/pan_zoom_video.md)

## Examples

``` r
if (FALSE) { # \dontrun{
keys <- read.csv("map-keys.csv")
pan_zoom_stills("map.jpg", keys, size = c(720, 720), caption_size = 24)
pan_zoom_stills("map.jpg", keys, which = 3)          # tweak one stop, look again
} # }
```
