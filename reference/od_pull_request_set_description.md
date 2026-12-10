# Set a pull request description

Calls `POST /pulls/{requestId}/description`, with the same body order as
[`od_pull_request_set_title()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_title.md).

## Usage

``` r
od_pull_request_set_description(pull_request_number, description, conn = NULL)
```

## Arguments

- pull_request_number:

  character\|numeric UI number.

- description:

  character New description (Markdown).

- conn:

  list Connection list. Default: `NULL`.

## Value

list Parsed API response (may be `NULL`).

## See also

Other pull requests:
[`od_add_pull_request_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_comment.md),
[`od_approve_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_approve_pull_request.md),
[`od_create_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_create_pull_request.md),
[`od_discard_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_discard_pull_request.md),
[`od_get_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request.md),
[`od_get_pull_request_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_comments.md),
[`od_get_pull_request_issues()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_issues.md),
[`od_get_pull_request_reviews()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_reviews.md),
[`od_merge_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_merge_pull_request.md),
[`od_pull_request_set_title()`](https://alexseymer.github.io/onedevR/reference/od_pull_request_set_title.md),
[`od_query_pull_requests()`](https://alexseymer.github.io/onedevR/reference/od_query_pull_requests.md),
[`od_request_pull_request_changes()`](https://alexseymer.github.io/onedevR/reference/od_request_pull_request_changes.md),
[`od_resolve_pull_request_id()`](https://alexseymer.github.io/onedevR/reference/od_resolve_pull_request_id.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_pull_request_set_description(109, "Updated body")
} # }
```
