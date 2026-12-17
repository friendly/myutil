# Pan-and-zoom video of a large image

Makes an MP4 that moves a virtual camera over a still image – typically
showing the whole image, zooming into a detail, panning across others
and zooming back out (the "Ken Burns" effect). Useful for historical
maps and charts whose details are too small to read when the whole image
is shown.

## Usage

``` r
pan_zoom_video(
  image,
  keys,
  file = "pan-zoom.mp4",
  size = c(1080, 1080),
  fps = 30,
  bg = "white",
  ease = c("smooth", "linear"),
  crf = 23,
  caption_size = 36,
  caption_color = "white",
  caption_box = "#00000099",
  frames_dir = NULL,
  keep_frames = FALSE,
  verbose = TRUE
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

- file:

  output `.mp4` file

- size:

  output width and height in pixels. Square (the default) suits
  Bluesky's feed; use e.g. `c(1920, 1080)` for widescreen

- fps:

  frames per second

- bg:

  color around the image when the frame is wider (or taller) than the
  image

- ease:

  easing between keyframes: `"smooth"` (slow in, slow out) or `"linear"`

- crf:

  x264 quality: lower is better and bigger. See "File size" below

- caption_size, caption_color, caption_box:

  font size, text color and background box color for captions

- frames_dir:

  directory for the frame images; a temporary directory by default,
  deleted afterwards unless `keep_frames = TRUE`

- keep_frames:

  keep the frame images?

- verbose:

  report progress?

## Value

the path to the video, invisibly

## Workflow

1.  Find coordinates with `pan_zoom_preview(image)`, which draws a 10%
    grid.

2.  Write the keyframes (a CSV file is handy) and check them with
    `pan_zoom_preview(image, keys)`, which draws each view as a numbered
    rectangle. See each view as the video will show it, caption
    included, with
    [`pan_zoom_stills()`](https://friendly.github.io/myutil/reference/pan_zoom_stills.md):
    seconds, rather than minutes for the video. Tweak and repeat.

3.  Render with
    `pan_zoom_video(image, keys, file, keep_frames = TRUE, frames_dir = "frames")`.
    Rendering is the slow part (about 0.12 s a frame at 1080 x 1080).

4.  If the file is too big, re-encode the kept frames with
    [`pan_zoom_encode()`](https://friendly.github.io/myutil/reference/pan_zoom_encode.md),
    which takes seconds, rather than rendering again.

## File size

Measured on a 43.5 s tour (1305 frames, 8 stops) of a 5149 x 5951 scan
of a detailed 1884 map (Carte figurative des expeditions de voyageurs
...):

|      |     |      |
|------|-----|------|
| size | crf | MB   |
| 1080 | 20  | 51.2 |
| 1080 | 23  | 32.9 |
| 1080 | 26  | 21.2 |
| 1080 | 28  | 15.8 |
| 720  | 20  | 20.6 |
| 720  | 23  | 13.9 |
| 720  | 26  | 9.3  |

What matters, and what doesn't:

- **Camera motion costs almost everything; holds are nearly free.** In
  the tour above (crf 23), the 645 moving frames took 31.5 MB (50 KB a
  frame), the 660 held frames 1.4 MB (2 KB a frame). So long pauses are
  cheap; long, slow pans over detailed areas are what make a file big.
  Shorten `move` times, or pan over fewer busy areas.

- **`crf`** is the main dial: 20 -\> 28 cut the file by 70%. At 1080,
  crf 28 still kept the hatching in the map's squares, and the text was
  as sharp as at crf 20.

- **Output size**: 720 x 720 is about 40% of 1080 x 1080 at the same
  crf. Fine hatching softens, but text stays readable.

- **Bluesky re-encodes uploads** and (for the video checked) offers only
  360p and 720p versions, so 1080 detail never reaches the feed. For
  Bluesky, 720 at crf 20-23 is plenty; keep 1080 for a blog, slides or
  YouTube. Bluesky's limits are 100 MB and 3 minutes.

- **No help**: 24 instead of 30 fps (32.8 vs 32.9 MB: fewer frames, but
  each one is bigger), and x264's `preset = "slow"` (33.4 MB).

- For a hard limit, re-encode with a capped bitrate:
  `pan_zoom_encode(..., maxrate = "3M")` gave 12.7 MB for the same tour
  at 1080.

Rule of thumb, for a detailed map: about 1.5 MB per second of camera
motion at 1080 / crf 23, and about 0.6 MB at 720 / crf 23. Plainer
images are smaller.

## See also

[`pan_zoom_preview()`](https://friendly.github.io/myutil/reference/pan_zoom_preview.md),
[`pan_zoom_encode()`](https://friendly.github.io/myutil/reference/pan_zoom_encode.md),
[`gif_to_mp4()`](https://friendly.github.io/myutil/reference/skeets.md),
[`post_block()`](https://friendly.github.io/myutil/reference/skeets.md)

## Examples

``` r
if (FALSE) { # \dontrun{
keys <- data.frame(
  x    = c(0.50, 0.23, 0.59, 0.50),
  y    = c(0.50, 0.13, 0.19, 0.50),
  zoom = c(1,    4,    4,    1),
  move = c(0,    2,    4,    2),
  hold = c(2,    3,    2,    2)
)
pan_zoom_preview("map.jpg", keys)
pan_zoom_video("map.jpg", keys, "map-tour.mp4")
} # }
```
