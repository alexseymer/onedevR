## NEWS bullets

- Changed default: `od_create_pull_request()` without `target_project` now
  targets the project the source project was forked from, as `tod` does (the
  source project itself if it is no fork), and takes that project's default
  branch. Pass `target_project` to keep a pull request inside a fork. If the
  fork status cannot be read, nothing is created (#105).
- `target_project = ""` or `NA` is now an error (`""` used to mean the
  connection project).
- New `od_get_pull_request_assignees()` and `od_get_pull_request_labels()`
  (#106).

## _pkgdown.yml (pull requests)

- od_get_pull_request_assignees
- od_get_pull_request_labels

NAMESPACE and man/ need `devtools::document()` (both names are new exports).

## Status

- #105: done, offline only. Not verified live: that `GET /projects/{id}` returns
  `forkedFromId` for a fork (a missing field is read as "no fork"), and that
  `POST /pulls` with the parent as target is accepted.
- #106: done, offline only. Not verified live: the shape of
  `GET /pulls/{id}/labels` (`specId` assumed, as the existing label removal
  does) and whether a non-administrator may `GET /users/{userId}` (if not,
  `name` is `NA` with a warning).
- TOD-PARITY.md (gaps 2 and 3) not edited. No live tests added.
- After `devtools::document()`, `vignettes/coming-from-tod.Rmd` can name the two
  new functions where it says they are "read separately" (test-doc-references
  rejects them while NAMESPACE lacks the exports).
