# Set an issue title

The text is sent unchanged: the endpoint stores the body as it arrives,
so a JSON string would keep literal quotes. Prefer UTF-8 from R; Windows
`cmd` may mangle non-ASCII in CLI wrappers.

## Usage

``` r
od_issue_set_title(issue_number, title, conn = NULL)
```

## Arguments

- issue_number:

  character\|numeric UI number.

- title:

  character New title.

- conn:

  list Connection list. Default: `NULL`.

## Value

list Parsed API response.

## See also

Other issues:
[`od_add_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_comment.md),
[`od_add_issue_iterations()`](https://alexseymer.github.io/onedevR/reference/od_add_issue_iterations.md),
[`od_create_issue()`](https://alexseymer.github.io/onedevR/reference/od_create_issue.md),
[`od_edit_issue_comment()`](https://alexseymer.github.io/onedevR/reference/od_edit_issue_comment.md),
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
od_issue_set_title(145, "New title")
} # }
```
