# Get the code comments of a pull request

Calls `GET /~api/tod/get-pull-request-code-comments`. Each comment is
anchored to lines of a file and comes with `id`, `filePath`,
`startLine`, `endLine` (1-based on the pull request head), `user`,
`date`, `content`, `resolved` and `replies`.

## Usage

``` r
od_get_pull_request_code_comments(
  pull_request_number,
  as_tibble = NULL,
  conn = NULL
)
```

## Arguments

- pull_request_number:

  character\|numeric UI number or reference (`42`, `"#42"`,
  `"group/project#42"`, `"PROJ-42"`).

- as_tibble:

  logical If `TRUE` (default via `options(onedevr.as_tibble)`), return a
  tibble via
  [`od_as_tibble()`](https://alexseymer.github.io/onedevR/reference/od_as_tibble.md).
  Default: `NULL`.

- conn:

  list Connection list. Default: `NULL`.

## Value

tibble\|list A tibble of code comments (default), or a list when
`as_tibble = FALSE`.

## See also

Other code comments:
[`od_add_pull_request_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_code_comment.md),
[`od_reply_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_reply_code_comment.md),
[`od_resolve_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_resolve_code_comment.md),
[`od_set_code_comment_resolved()`](https://alexseymer.github.io/onedevR/reference/od_set_code_comment_resolved.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_get_pull_request_code_comments(42)
} # }
```
