# Stream pulls

## 1. NEWS bullets

- Fix: `od_approve_pull_request()` and `od_request_pull_request_changes()` now
  POST to the id of the pull request update, not of the pull request, which
  could review another pull request's revision. Both gain `summary` and
  `update_id` (#76).
- `od_merge_pull_request()` gains `commit_message`, `od_discard_pull_request()`
  gains `comment` (#77).
- New `od_pull_request_add_assignee()`, `od_pull_request_remove_assignee()`,
  `od_pull_request_add_reviewer()`, `od_pull_request_remove_reviewer()` (#81).
- New `od_get_pull_request_code_comments()` and
  `od_add_pull_request_code_comment()` (#82).
- New `od_reply_code_comment()`, `od_resolve_code_comment()`,
  `od_unresolve_code_comment()` (#83).
- New `od_get_pull_request_builds()` (#84).
- New `od_get_pull_request_description_requirement()`,
  `od_get_pull_request_commit_requirement()`,
  `od_get_commit_message_requirement()` (#86).

## 2. _pkgdown.yml

Pages with `@rdname` are listed by their topic only.

- Pull requests: `od_pull_request_add_assignee` (covers remove and reviewers),
  `od_get_pull_request_builds`, `od_get_pull_request_description_requirement`
  (covers commit requirement)
- Code comments (new section, or under Pull requests):
  `od_get_pull_request_code_comments`, `od_add_pull_request_code_comment`,
  `od_reply_code_comment`, `od_resolve_code_comment` (covers unresolve)
- Repository: `od_get_commit_message_requirement`

## 3. Status

- #76 done. Not verified live: field `latestUpdateId` in the get-pull-request
  reply; ids in `GET /pulls/{id}/updates` (used to check a pinned `update_id`).
- #77 done. Not verified live: that the text is stored without quotes.
- #81 done.
- #82 done. Not verified live: reply shapes.
- #83 done. Not verified live: whether `POST /code-comment-replies` sets the
  author itself. No `userId` is sent (not in `/~api/help`). If it answers
  HTTP 500, add the author or use tod `add-code-comment-reply?commentId=`.
  Whether resolve/unresolve accept a request without a body.
- #84 done through tod. Not verified live: whether REST `current-builds` differs,
  and whether the columns match `od_query_builds()`.
- #86 done. Not verified live: that the server accepts omitted (rather than
  empty) project and target branch parameters.

Live tests (test-live.R) were not written.
