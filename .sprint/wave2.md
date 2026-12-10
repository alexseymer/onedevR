# Stream wave2 (#79, #80, #66)

## 1. NEWS bullets

* New `od_pull_request_add_label()`, `od_pull_request_remove_label()`,
  `od_pull_request_set_merge_strategy()` and `od_pull_request_set_auto_merge()`
  (#79).
* `od_create_pull_request()` gains `labels` and `merge_strategy` (#80).
* Fix: `od_create_pull_request()` returned the internal id that `POST /pulls`
  answers with. Passed on (for example to `od_merge_pull_request()`) it named
  another pull request. It now returns the pull request itself; if fetching it
  fails, it warns and returns `list(id = ...)`.
* `attachments` (local files, like `tod --attach`) for `od_create_issue()`,
  `od_create_pull_request()`, `od_issue_set_description()`,
  `od_pull_request_set_description()`, `od_add_issue_comment()`,
  `od_add_pull_request_comment()`, `od_edit_issue_comment()`,
  `od_edit_pull_request_comment()`, `od_approve_pull_request()`,
  `od_request_pull_request_changes()`, `od_add_pull_request_code_comment()`,
  `od_reply_code_comment()`, `od_resolve_code_comment()` and
  `od_unresolve_code_comment()` (#66). With `attachments` the request goes to
  `/~api/tod/*`; comments then do not accept `user`, `od_create_issue()` does
  not accept `own_estimated_time`, and replies may have another shape.

## 2. _pkgdown.yml

Pull requests: `od_pull_request_add_label` (covers remove),
`od_pull_request_set_merge_strategy`, `od_pull_request_set_auto_merge`.

## 3. Status (offline only)

* #79 done. Unverified: whether `GET /label-specs` is allowed for normal users;
  field `specId` in `GET /pulls/{id}/labels`; the merge strategy body is sent as
  a quoted JSON string (enum), unlike title and description.
* #80 done. A label failure after creation warns; creation is never retried.
* #66 done, with two deviations: `own_estimated_time` with `attachments` is an
  error (tod takes hours, REST probably minutes); `od_batch_create_issues()`
  does not pass `spec$attachments` (optional in the plan).
* Not done here: live tests, `devtools::document()`, NAMESPACE (4 new exports),
  _pkgdown.yml, TOD-PARITY.md.

## Open point for resolve.R (not edited)

`.od_ref()` accepts a list and takes its first element as the number:
`od_merge_pull_request(list(id = 36L))` means #36. This applies to the
`list(id = ...)` fallback of both create functions and to whole item objects.
`.od_ref()` should reject anything that is not a length-one atomic value.
