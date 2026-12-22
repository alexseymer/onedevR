# Set a code comment as resolved or unresolved

With `attachments` the request goes to the `/~api/tod/*` operation of
the same name.

## Usage

``` r
od_set_code_comment_resolved(
  comment_id,
  resolved = TRUE,
  note = NULL,
  conn = NULL,
  attachments = NULL
)
```

## Arguments

- comment_id:

  numeric\|character Code comment id, the `id` of
  [`od_get_pull_request_code_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_code_comments.md).

- resolved:

  logical `TRUE` (default) marks the comment resolved, `FALSE` reopens
  it.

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
[`od_resolve_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_resolve_code_comment.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_set_code_comment_resolved(7, note = "Fixed in the last commit.")
od_set_code_comment_resolved(7, resolved = FALSE)
} # }
```
