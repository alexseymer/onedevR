# Edit an issue comment

Replaces the text of a comment. The comment id is the `id` of an element
of
[`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md),
not the issue number.

## Usage

``` r
od_edit_issue_comment(
  comment_id,
  content = NULL,
  conn = NULL,
  attachments = NULL
)
```

## Arguments

- comment_id:

  character\|numeric Comment id.

- content:

  character New comment text (Markdown), sent unchanged. It replaces the
  old text. `NULL` (only with `attachments`) sends no text. Default:
  `NULL`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

- attachments:

  character Paths of local files to upload. Place a file with
  `[label](attachment:path)` or `![alt](attachment:path)`, using the
  path exactly as given here; files that are not referenced are
  appended. Default: `NULL`.

## Value

list Parsed API response (`NULL` for an empty reply).

## Details

With `attachments` the request goes to `/~api/tod/edit-issue-comment`.
Leave `content` out (`NULL`) to keep the text and have the files
appended to it, as `tod issue edit-comment --attach` does. `""` does not
empty a comment: the server keeps the old text.

## See also

Other issues:
[`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md),
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md),
[`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md),
[`od_ensure_issue_branch()`](https://alexseymer.github.io/onedevR/reference/od_ensure_issue_branch.md),
[`od_get_board()`](https://alexseymer.github.io/onedevR/reference/od_get_board.md),
[`od_get_issue()`](https://alexseymer.github.io/onedevR/reference/od_get_issue.md),
[`od_get_issue_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_comments.md),
[`od_get_issue_field_specs()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_field_specs.md),
[`od_get_issue_fields()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_fields.md),
[`od_get_issue_link_names()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_link_names.md),
[`od_get_issue_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_get_issue_pull_requests.md),
[`od_get_iteration()`](https://alexseymer.github.io/onedevR/reference/od_get_iteration.md),
[`od_issue_set_confidential()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_confidential.md),
[`od_issue_set_description()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_description.md),
[`od_issue_set_fields()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_fields.md),
[`od_issue_set_iterations()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_iterations.md),
[`od_issue_set_own_estimated_time()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_own_estimated_time.md),
[`od_issue_set_title()`](https://alexseymer.github.io/onedevR/reference/od_issue_set_title.md),
[`od_issue_transition_state()`](https://alexseymer.github.io/onedevR/reference/od_issue_transition_state.md),
[`od_link_issue_to_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_link_issue_to_pull_request.md),
[`od_link_issues()`](https://alexseymer.github.io/onedevR/reference/od_link_issues.md),
[`od_list_boards()`](https://alexseymer.github.io/onedevR/reference/od_list_boards.md),
[`od_list_iterations()`](https://alexseymer.github.io/onedevR/reference/od_list_iterations.md),
[`od_log_issue_work()`](https://alexseymer.github.io/onedevR/reference/od_log_issue_work.md),
[`od_query_board_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_board_issues.md),
[`od_query_issues()`](https://alexseymer.github.io/onedevR/reference/od_query_issues.md),
[`od_resolve_issue_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_issue_id.md),
[`od_resolve_iteration_ids()`](https://alexseymer.github.io/onedevR/reference/od_resolve_iteration_ids.md),
[`od_unlink_issue_from_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_unlink_issue_from_pull_request.md),
[`od_unlink_issues()`](https://alexseymer.github.io/onedevR/reference/od_unlink_issues.md)

## Examples

``` r
if (FALSE) { # \dontrun{
id <- od_get_issue_comments(145)$id[1]
od_edit_issue_comment(id, "Corrected text")
# Keep the text and append a file
od_edit_issue_comment(id, attachments = "build.log")
} # }
```
