# Encode pan-and-zoom frames as an MP4

The encoding step of
[`pan_zoom_video()`](https://friendly.github.io/myutil/reference/pan_zoom_video.md),
on its own: re-encode frames kept with `keep_frames = TRUE` at another
quality or size, in seconds rather than the minutes that rendering
takes. See the "File size" section of
[`pan_zoom_video()`](https://friendly.github.io/myutil/reference/pan_zoom_video.md).

## Usage

``` r
pan_zoom_encode(
  frames_dir,
  file,
  fps = 30,
  crf = 23,
  size = NULL,
  maxrate = NULL,
  verbose = TRUE
)
```

## Arguments

- frames_dir:

  directory of `frame_00001.jpg`, `frame_00002.jpg`, ...

- file:

  output `.mp4` file

- fps:

  frames per second (must match how the frames were made, or the video
  runs faster or slower)

- crf:

  x264 quality: lower is better and bigger

- size:

  optional output width and height, to scale the frames down, e.g.
  `c(720, 720)`

- maxrate:

  optional cap on the bitrate, e.g. `"3M"`, for a hard limit on file
  size (roughly `maxrate` x seconds / 8, in MB)

- verbose:

  report the result?

## Value

the path to the video, invisibly

## Examples

``` r
if (FALSE) { # \dontrun{
pan_zoom_video("map.jpg", keys, "map-1080.mp4", frames_dir = "frames", keep_frames = TRUE)
pan_zoom_encode("frames", "map-720.mp4", size = c(720, 720))     # for Bluesky
pan_zoom_encode("frames", "map-small.mp4", crf = 28)
} # }
```
