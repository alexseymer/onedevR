# Reply to a code comment

With `attachments` the request goes to
`/~api/tod/add-code-comment-reply`, `content` may be `""`, and the reply
may have another shape.

## Usage

``` r
od_reply_code_comment(comment_id, content, conn = NULL, attachments = NULL)
```

## Arguments

- comment_id:

  numeric\|character Code comment id, the `id` of
  [`od_get_pull_request_code_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_code_comments.md).

- content:

  character Reply text (Markdown).

- conn:

  list Connection list. Default: `NULL`.

- attachments:

  character Paths of local files to upload. Place a file with
  `[label](attachment:path)` or `![alt](attachment:path)`, using the
  path exactly as given here; files that are not referenced are
  appended. Default: `NULL`.

## Value

list Parsed API response (the id of the reply).

## See also

Other code comments:
[`od_add_pull_request_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_add_pull_request_code_comment.md),
[`od_get_pull_request_code_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_code_comments.md),
[`od_resolve_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_resolve_code_comment.md),
[`od_set_code_comment_resolved()`](https://alexseymer.github.io/onedevR/reference/od_set_code_comment_resolved.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_reply_code_comment(7, "Done.")
} # }
```
