# Get the OneDev project of a local Git checkout

Works like `tod project current`: with one git remote, its URL names the
project; with several, the first remote that points at the server (HTTP
or SSH clone root, or the connection host) is used. Remote URLs must be
`http://`, `https://` or `ssh://` URLs. Other `od_*` functions never
infer the project from a checkout by themselves.

## Usage

``` r
od_get_current_project(dir = ".", conn = NULL)
```

## Arguments

- dir:

  character Directory inside the checkout. Default: `"."`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

character Project path, e.g. `"group/project"`.

## Details

**Experimental:** not verified against a live server.

## See also

Other git:
[`od_checkout_issue()`](https://alexseymer.github.io/onedevR/reference/od_checkout_issue.md),
[`od_checkout_pull_request()`](https://alexseymer.github.io/onedevR/reference/od_checkout_pull_request.md),
[`od_get_current_branch()`](https://alexseymer.github.io/onedevR/reference/od_get_current_branch.md),
[`od_get_current_issue_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_issue_number.md),
[`od_get_current_pull_request_number()`](https://alexseymer.github.io/onedevR/reference/od_get_current_pull_request_number.md),
[`od_get_git_remote()`](https://alexseymer.github.io/onedevR/reference/od_get_git_remote.md)

## Examples

``` r
if (FALSE) { # \dontrun{
od_connection(
  host = "https://git.example.test",
  token = Sys.getenv("ONEDEV_API_TOKEN"),
  project_path = od_get_current_project(".")
)
} # }
```
