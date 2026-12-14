## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new release.

## Test environments

* local Ubuntu 24.04 (Docker rocker/r-ver), R 4.4.3, with LaTeX:
  `R CMD check --as-cran` with `_R_CHECK_CRAN_INCOMING_REMOTE_=true`

## Notes

* All functions except a few pure helpers need a running 'Bareun' server and
  an API key, so their examples are wrapped in `\dontrun{}`. Examples that do
  not need a server (settings, dictionary builders, result helpers) run.
* Tests that need a running 'Bareun' server are skipped on CRAN.
* There are no published references describing the methods in this package.
