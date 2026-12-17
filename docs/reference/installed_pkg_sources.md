# Where each installed package came from

Classifies the installed (non-base, non-recommended) packages in a
library by where they were installed from, using the `Repository` and
`Remote*` fields that
[`install.packages()`](https://rdrr.io/r/utils/install.packages.html),
`remotes`/`devtools` and `pak` record in each package's `DESCRIPTION`.
This is what
[`upgrade_r_library()`](https://friendly.github.io/myutil/reference/upgrade_r_library.md)
and
[`restore_installed_pkgs()`](https://friendly.github.io/myutil/reference/restore_installed_pkgs.md)
use to reinstall packages from the right place.

## Usage

``` r
installed_pkg_sources(lib.loc = NULL)
```

## Arguments

- lib.loc:

  library directories to look in; default: all of
  [`.libPaths()`](https://rdrr.io/r/base/libPaths.html)

## Value

A data frame, one row per package, with columns

- `Package`, `Version`

- `Built`: the R version the package was built under

- `source`: one of

  - `"cran"`: from CRAN

  - `"repo"`: from another CRAN-like repository, such as an r-universe
    (URL in `spec`)

  - `"rforge"`: from R-Forge

  - `"bioc"`: from Bioconductor

  - `"github"`, `"gitlab"`, ...: from a remote, via
    `remotes`/`devtools`/`pak` (`spec` is `user/repo`, or
    `user/repo/subdir`)

  - `"local"`: from a local source or zip file; cannot be reinstalled
    automatically

  - `"obsolete"`: built under R \< 4.0.0, so it cannot be loaded by a
    current R

  - `"skip"`: not an installable package (the `translations` folder that
    R itself ships)

- `spec`: what to install from, for the `repo` and remote sources

- `LibPath`: the library the package is in

## See also

[`upgrade_r_library()`](https://friendly.github.io/myutil/reference/upgrade_r_library.md),
[`save_installed_pkgs()`](https://friendly.github.io/myutil/reference/save_installed_pkgs.md)

## Examples

``` r
src <- installed_pkg_sources()
table(src$source)
#> 
#>   cran github  local   repo   skip 
#>   1169     10      8      5      1 
subset(src, source != "cran")
#>           Package    Version Built source                                spec
#> 8    BiocGenerics     0.58.1 4.6.0   repo https://bioc-release.r-universe.dev
#> 10    BiocVersion     3.23.1 4.6.0   repo         https://bioc.r-universe.dev
#> 229    biplot2d3d      1.0.1 4.6.1 github             Andros-Spica/biplot2d3d
#> 254       candisc      1.1.3 4.6.2  local                                <NA>
#> 302     crancache 0.0.0.9001 4.6.1 github                     r-lib/crancache
#> 479    ggCheysson 1.2.0.9000 4.6.1 github                 friendly/ggCheysson
#> 484      ggbiplot      0.6.6 4.6.1   repo     https://friendly.r-universe.dev
#> 501     ggmosaic2      0.6.0 4.6.2  local                                <NA>
#> 504         ggord      1.1.8 4.6.0   repo     https://fawda123.r-universe.dev
#> 506     ggpattern    1.4.0-3 4.6.1 github                  trevorld/ggpattern
#> 514       ggradar        0.2 4.6.1 github                ricardo-bion/ggradar
#> 520     ggsprings 0.5.0.9700 4.6.2  local                                <NA>
#> 551         graph     1.90.0 4.6.0   repo https://bioc-release.r-universe.dev
#> 559   gridpattern   1.6.0-10 4.6.1 github                trevorld/gridpattern
#> 573       heplots      1.9.0 4.6.2  local                                <NA>
#> 651         limma     3.68.5 4.6.1  local                                <NA>
#> 713    milestoneR      0.4.2 4.6.2  local                                <NA>
#> 758   mvinfluence      0.9.5 4.6.2  local                                <NA>
#> 763        myutil     1.12.0 4.6.2  local                                <NA>
#> 924   revdepcheck 1.0.0.9002 4.6.1 github                   r-lib/revdepcheck
#> 1039       spida2 0.2.3.9008 4.6.1 github                     gmonette/spida2
#> 1058     strapgod 0.0.4.9000 4.6.1 github               DavisVaughan/strapgod
#> 1112 translations      4.6.2 4.6.2   skip                                <NA>
#> 1130      ungeviz      0.1.0 4.6.1 github                    wilkelab/ungeviz
#>                   LibPath
#> 8    C:/R/R-4.6.2/library
#> 10   C:/R/R-4.6.2/library
#> 229  C:/R/R-4.6.2/library
#> 254  C:/R/R-4.6.2/library
#> 302  C:/R/R-4.6.2/library
#> 479  C:/R/R-4.6.2/library
#> 484  C:/R/R-4.6.2/library
#> 501  C:/R/R-4.6.2/library
#> 504  C:/R/R-4.6.2/library
#> 506  C:/R/R-4.6.2/library
#> 514  C:/R/R-4.6.2/library
#> 520  C:/R/R-4.6.2/library
#> 551  C:/R/R-4.6.2/library
#> 559  C:/R/R-4.6.2/library
#> 573  C:/R/R-4.6.2/library
#> 651  C:/R/R-4.6.2/library
#> 713  C:/R/R-4.6.2/library
#> 758  C:/R/R-4.6.2/library
#> 763  C:/R/R-4.6.2/library
#> 924  C:/R/R-4.6.2/library
#> 1039 C:/R/R-4.6.2/library
#> 1058 C:/R/R-4.6.2/library
#> 1112 C:/R/R-4.6.2/library
#> 1130 C:/R/R-4.6.2/library
```
