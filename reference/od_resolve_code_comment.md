# Deprecated code comment functions

`od_resolve_code_comment()` and `od_unresolve_code_comment()` are
deprecated since onedevr 0.11.0 and will be removed in 0.13.0. Use
[`od_set_code_comment_resolved()`](https://alexseymer.github.io/onedevR/reference/od_set_code_comment_resolved.md)
(`resolved = TRUE` / `FALSE`).

## Usage

``` r
od_resolve_code_comment(
  comment_id,
  note = NULL,
  conn = NULL,
  attachments = NULL
)

od_unresolve_code_comment(
  comment_id,
  note = NULL,
  conn = NULL,
  attachments = NULL
)
```

## Arguments

- comment_id:

  numeric\|character Code comment id, the `id` of
  [`od_get_pull_request_code_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_code_comments.md).

- note:

  character Optional note explaining the change (Markdown). Default:
  `NULL`.

- conn:

  list Connection list. Default: `NULL`.

- attachments:

  character Paths of local files to upload. Place a file with
  `[label](attachment:path)` or `![alt](attachment:path)`, using the
  path exactly as given here; files that are not referenced are
  appended. Default: `NULL`.

## Value

list Parsed API response (may be `NULL`).

## See also

Other code comments:
[`od_add_pull_request_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_code_comment.md),
[`od_get_pull_request_code_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_code_comments.md),
[`od_reply_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_reply_code_comment.md),
[`od_set_code_comment_resolved()`](https://alexseymer.github.io/onedevR/reference/od_set_code_comment_resolved.md)
