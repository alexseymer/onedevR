# gaps-run: #107, #109, #111

## 1. NEWS bullets

* New `od_wait_for_build()`: follows the log of a build while it runs, passes
  each line to `callback` and returns the final status, as `tod build run` does
  (#107).
* New `od_get_current_branch()`: the branch of a local checkout, for example for
  `od_create_pull_request()`; a detached HEAD is an error (#109).
* `od_get_config()` now falls back to `ONEDEV_SERVER_URL` /
  `ONEDEV_ACCESS_TOKEN` and then to the `tod` config file (read only, including
  `trust-certs-file`). The credentials always come from the same source as the
  server: unlike `tod`, a token is never combined with a server configured
  elsewhere (#111).

## 2. Exports per _pkgdown.yml section

* "Builds and jobs": `od_wait_for_build` (roxygen family: streaming)
* git section (family: git): `od_get_current_branch`

## 3. Status

* #107: done offline, not verified live (marked experimental).
* #109: done. `dir` argument on the four functions (option 2) not added.
* #111: done. No live test needed beyond the one below.

## For the coordinator

* Run `devtools::document()` (NAMESPACE, man/).
* `DESCRIPTION`: raise `httr2 (>= 1.0.0)` to `httr2 (>= 1.1.0)`.
  `od_wait_for_build()` uses `req_perform_connection()` (new in 1.0.4, stable
  since 1.1.0). Only tested with 1.3.0.
* `vignettes/coming-from-tod.Rmd` names `od_wait_for_build` without parentheses
  so that `test-doc-references.R` passes before `document()`; add `()` after.
* TOD-PARITY.md gaps 4, 6, 8: not edited here.
* New `tests/testthat/setup-isolate-config.R` points HOME at an empty directory
  and unsets the `tod` variables for all tests (also live ones).

## Live checks (#107)

* `od_wait_for_build(od_run_job(<sandbox job>, branch = "main"), message,
  use_internal_id = TRUE)` on a job that prints, sleeps ~60 s and prints again:
  the first line appears before the job ends; the result is "SUCCESSFUL".
* A failing job returns "FAILED"; a cancelled one "CANCELLED".
* An already finished build: the stream still ends with a status frame (if not,
  the function raises `od_stream_error`).
* A build still queued (WAITING/PENDING): the stream stays open until it ends.
* `timeout = 5` on a long job raises `od_timeout_error` and the build goes on.
* A job silent for more than 10 minutes, if there is a reverse proxy in front.
* `od_wait_for_build(od_run_job_local(<job>), message)`.

## Live check (#111)

* With only a `tod` config file (no ONEDEV_HOST), `od_get_me()` works.
