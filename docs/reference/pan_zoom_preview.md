# Preview the keyframes of a pan-and-zoom video

Draws the view of each keyframe of
[`pan_zoom_video()`](https://friendly.github.io/myutil/reference/pan_zoom_video.md)
as a numbered rectangle on a reduced copy of the image, with a 10% grid
to help choose coordinates.

## Usage

``` r
pan_zoom_preview(
  image,
  keys = NULL,
  size = c(1080, 1080),
  width = 1000,
  grid = TRUE,
  bg = "white",
  col = "red",
  file = NULL
)
```

## Arguments

- image:

  path to the image (or a `magick-image`)

- keys:

  keyframes, as for
  [`pan_zoom_video()`](https://friendly.github.io/myutil/reference/pan_zoom_video.md).
  May be `NULL` to show just the grid

- size:

  output width and height in pixels. Square (the default) suits
  Bluesky's feed; use e.g. `c(1920, 1080)` for widescreen

- width:

  width of the preview image in pixels

- grid:

  draw a grid at every 10% of the width and height?

- bg:

  color around the image when the frame is wider (or taller) than the
  image

- col:

  color for the keyframe rectangles

- file:

  if given, write the preview there (e.g. a `.png`); otherwise it is
  returned

## Value

the preview as a `magick-image` (invisibly if written to `file`)
