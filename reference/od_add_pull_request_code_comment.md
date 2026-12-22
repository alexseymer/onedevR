# Add a code comment to a pull request

Calls `POST /~api/tod/add-pull-request-code-comment`; the server works
out the commits the comment is anchored to. The line range must be
visible on the right side of the pull request patch (added lines, or
unchanged lines inside the context).

## Usage

``` r
od_add_pull_request_code_comment(
  pull_request_number,
  content,
  file,
  from_line,
  to_line = from_line,
  conn = NULL,
  attachments = NULL
)
```

## Arguments

- pull_request_number:

  character\|numeric UI number or reference (`42`, `"#42"`,
  `"group/project#42"`, `"PROJ-42"`).

- content:

  character Comment text (Markdown).

- file:

  character Path of the file in the repository.

- from_line:

  numeric First line, 1-based.

- to_line:

  numeric Last line. Default: `from_line`.

- conn:

  list Connection list. Default: `NULL`.

- attachments:

  character Paths of local files to upload. Place a file with
  `[label](attachment:path)` or `![alt](attachment:path)`, using the
  path exactly as given here; files that are not referenced are
  appended. Default: `NULL`.

## Value

list\|character Parsed server reply (may be `NULL`).

## Details

With `attachments`, `content` may be `""`.

## See also

Other code comments:
[`od_get_pull_request_code_comments()`](https://alexseymer.github.io/onedevR/reference/od_get_pull_request_code_comments.md),
[`od_reply_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_reply_code_comment.md),
[`od_resolve_code_comment()`](https://alexseymer.github.io/onedevR/reference/od_resolve_code_comment.md),
[`od_set_code_comment_resolved()`](https://alexseymer.github.io/onedevR/reference/od_set_code_comment_resolved.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_add_pull_request_code_comment(42, "Name this constant.", "R/utils.R", 12)
} # }
```
