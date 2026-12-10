# Stream: issues (#68 - #75)

## 1. NEWS bullets

* `od_create_issue()` gains `project`, `confidential` and `own_estimated_time`.
  It now sends only the documented `POST /issues` body (`projectId`) instead of
  trying two shapes, rejects invalid input before any request, and looks up
  iteration names in the project the issue is created in.
* New setters `od_issue_set_confidential()`, `od_issue_set_own_estimated_time()`
  and `od_issue_set_iterations()`.
* `od_issue_transition_state()` gains `comment` and `fields` and sends only the
  documented body `{state, fields, comment}`. `conn` is now the fifth argument:
  pass it by name.
* New `od_link_issues()`, `od_unlink_issues()`, `od_get_issue_link_names()`.
* New `od_edit_issue_comment()` and `od_edit_pull_request_comment()`.
* New `od_log_issue_work()`, `od_ensure_issue_branch()` and
  `od_get_issue_field_specs()`.
* `od_create_issue()` has `conn` after the new arguments: pass it by name.
* Fix: `od_batch_create_issues()` with a tibble sent list columns (`fields`,
  `iteration_ids`) wrapped in one list too many, and missing optional values as
  `NA`.

## 2. Exported names per _pkgdown.yml section

* issues: od_issue_set_confidential, od_issue_set_own_estimated_time,
  od_issue_set_iterations, od_link_issues, od_unlink_issues,
  od_get_issue_link_names, od_edit_issue_comment, od_log_issue_work,
  od_ensure_issue_branch, od_get_issue_field_specs
* pull requests: od_edit_pull_request_comment

## 3. Status (all offline only, nothing checked against a server)

* I1 (#68) done. Time unit of `ownEstimatedTime` not verified.
* I2 (#69) done. Time unit not verified: the plan asks to confirm it in the REST
  help; the docs say "probably minutes" (inferred from `POST /issue-works`;
  `tod` uses hours on its own endpoint). The value is sent unconverted.
* I3 (#70) done.
* I4 (#71) done. Reply format of the three tod operations not verified.
* I5 (#72) done. Raw text body assumed, as for title and description.
* I6 (#73) done. An empty `text/plain` body is sent without a note.
* I7 (#74) done.
* I8 (#75) done. No recorded sample available: the response shape (map of field
  name to `type`, `enum`, `description`, `requiredOnCreate`; `items.enum` for
  multi-value fields) is an assumption.

Live tests, NEWS.md, _pkgdown.yml, NAMESPACE, man/ and TOD-PARITY.md are left to
the coordinator.
