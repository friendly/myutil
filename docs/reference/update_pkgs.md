# Update all installed R packages (CRAN + Bioconductor) in one run

Designed to be launched non-interactively (e.g. via
`Rscript -e "myutil::update_pkgs()"`, in the background), instead of
RStudio's Tools \> Check for Package Updates, which is slow and blocks
the GUI.

## Usage

``` r
update_pkgs(
  log_dir = "C:/Dropbox/R/update-pkgs-log",
  source = TRUE,
  skip = NULL
)
```

## Arguments

- log_dir:

  directory to write the run's log file to

- source:

  also update packages whose new version is (so far) only available as
  source, compiling them (needs Rtools)? If `FALSE`, they are listed and
  left for a later run, when CRAN's binaries are out.

- skip:

  character vector of packages not to update, e.g. ones whose new
  version needs software that isn't installed here (e.g. `"rjags"`,
  which needs JAGS), or that you have installed from GitHub on purpose

## Value

the log file path, invisibly

## Details

Which packages need updating is decided by
[`outdated_pkgs()`](https://friendly.github.io/myutil/reference/outdated_pkgs.md)
– a newer *version* on CRAN (or Bioconductor) – not by
[`old.packages()`](https://rdrr.io/r/utils/update.packages.html), which
(also via RStudio's Check for Package Updates and BiocManager) can flag
hundreds of packages whose version hasn't changed, e.g. right after an R
upgrade, and reinstall them all for nothing.

## Windows note on file locks

A package can't be overwritten on disk while its DLL is loaded into a
running R process. This can be a *separate* RStudio/R session holding
the lock, but just as often it's self-inflicted: THIS session's own
package-management machinery depends on things like curl/openssl
(downloads), jsonlite (repo metadata), and cli/glue/rlang/magrittr
(messaging) – so
[`update.packages()`](https://rdrr.io/r/utils/update.packages.html) can
end up unable to overwrite the very packages it needs to run, regardless
of whether RStudio is open. R leaves the old version in place rather
than corrupting anything, so this is safe, just incomplete.

Windows won't replace a DLL that *any* process has loaded, so a child
process can't finish the job while this session is still running. This
function detects other open RStudio sessions (informational only –
doesn't block anything) and, for any packages still out of date after
the main pass, launches a detached `Rscript --vanilla` process that
waits for this R session to exit, then installs them and appends the
results to the same log. So when run as
`Rscript -e "myutil::update_pkgs()"`, the leftovers are finished a few
seconds after it returns. If you call it from an interactive session,
the retry waits until you close that session (up to an hour). If
packages are still out of date after the retry, the lock is coming from
another running R/RStudio session – close it and re-run.

## Note on source-only updates

A package sometimes has a newer *source* version on CRAN than the
Windows *binary* build
([`outdated_pkgs()`](https://friendly.github.io/myutil/reference/outdated_pkgs.md)
marks these `source_only`). This isn't a lock or a failure – CRAN's
Windows binary build for that version just hasn't been published yet,
usually within a few days of the source release. This function runs
non-interactively (`ask = FALSE`), so it never shows the "install from
sources?" prompt – with `source = TRUE` and Rtools installed,
[`update.packages()`](https://rdrr.io/r/utils/update.packages.html)
compiles these silently. The end-of-run summary's "Installed (from
source)" count is exactly this set.
