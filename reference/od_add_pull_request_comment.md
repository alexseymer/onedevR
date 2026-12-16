# Add a comment to a pull request

Posts to `POST /pull-request-comments` with `requestId`, `content` and
`userId`. Without an author OneDev answers HTTP 500 (verified live, as
for issue comments), so the current user is sent by default. If the
current user cannot be determined, the comment is posted through
`/~api/tod/add-pull-request-comment`, where the server takes the author
from the token.

## Usage

``` r
od_add_pull_request_comment(
  pull_request_number,
  content,
  conn = NULL,
  user = NULL,
  attachments = NULL
)
```

## Arguments

- pull_request_number:

  character\|numeric UI number.

- content:

  character Comment body (Markdown).

- conn:

  list Connection list. Default: `NULL`.

- user:

  character\|numeric Optional author: login name or numeric user id,
  sent as `userId`. Default: `NULL`, which uses the current user. If the
  current user cannot be determined, the tod operation is used (see
  Details). A `user` that is given but cannot be resolved is an error.

- attachments:

  character Paths of local files to upload. Place a file with
  `[label](attachment:path)` or `![alt](attachment:path)`, using the
  path exactly as given here; files that are not referenced are
  appended. Default: `NULL`.

## Value

list Parsed API response.

## Details

With `attachments` the request goes to `/~api/tod/*` instead of the REST
API: `user` is then an error, `content` may be `""`, and the reply may
have another shape.

## See also

Other pull requests:
[`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md),
[`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md),
[`od_discard_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_discard_pull_request.md),
[`od_edit_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_edit_pull_request_comment.md),
[`od_get_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request.md),
[`od_get_pull_request_assignees()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_assignees.md),
[`od_get_pull_request_builds()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_builds.md),
[`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md),
[`od_get_pull_request_description_requirement()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_description_requirement.md),
[`od_get_pull_request_issues()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_issues.md),
[`od_get_pull_request_labels()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_labels.md),
[`od_get_pull_request_patch()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_patch.md),
[`od_get_pull_request_reviews()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_reviews.md),
[`od_merge_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_merge_pull_request.md),
[`od_pull_request_add_assignee()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_assignee.md),
[`od_pull_request_add_label()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_add_label.md),
[`od_pull_request_set_assignees()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_assignees.md),
[`od_pull_request_set_auto_merge()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_auto_merge.md),
[`od_pull_request_set_description()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_description.md),
[`od_pull_request_set_labels()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_labels.md),
[`od_pull_request_set_merge_strategy()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_merge_strategy.md),
[`od_pull_request_set_title()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_title.md),
[`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md),
[`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md),
[`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_add_pull_request_comment(1, "LGTM")
} # }
```
