# Read OneDev connection settings from the environment

Reads `ONEDEV_*` variables (see `.Renviron.example` / `.env.example`)
and, as a fallback, the settings of the `tod` CLI, and returns a
connection list used by high-level `od_*` helpers. Prefer an explicit
[`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md)
(optionally registered with
[`od_set_connection()`](https://alexseymer.github.io/onedevR/reference/od_set_connection.md))
for scripts; this is the fallback when no connection is passed or
registered.

## Usage

``` r
od_get_config(validate = TRUE)
```

## Arguments

- validate:

  logical If `TRUE` (default), error when host or credentials are
  missing. Default: `TRUE`.

## Value

list A named list with fields `host`, `api_base_url`, `token`,
`username`, `password`, `auth`, `repo_url`, `project_id`,
`project_path`, `default_issue_state`, `ca_file`, and `insecure_ssl`.

## Details

Auth: Bearer via `ONEDEV_API_TOKEN` (or aliases). Basic Auth when
`ONEDEV_USERNAME` is set (password from `ONEDEV_PASSWORD`, or the token
as password). Override with `ONEDEV_AUTH=bearer|basic`.

## Server and credentials

The first of these that names a server is used, and the credentials are
taken from the same one only, so that a token is never sent to a server
it was not configured for:

1.  `ONEDEV_HOST`, with `ONEDEV_API_TOKEN` (or `ONEDEV_TOKEN`,
    `ONEDEV_ISSUE_REPORTER_API_KEY`) or `ONEDEV_USERNAME` /
    `ONEDEV_PASSWORD`.

2.  `ONEDEV_SERVER_URL`, with `ONEDEV_ACCESS_TOKEN` (the names `tod`
    uses).

3.  The `tod` config file, `$XDG_CONFIG_HOME/tod/config` or
    `~/.config/tod/config`, with `server-url` and `access-token`. It is
    only read, never written.

Unlike `tod`, which lets a variable override a single setting of its
file, this never mixes them: for example, `ONEDEV_ACCESS_TOKEN` without
`ONEDEV_SERVER_URL` is not used. With the second and third,
authentication is always Bearer.

`ONEDEV_TRUST_CERTS_FILE` applies to all three; without it, the third
also takes `trust-certs-file` from the file. The other `ONEDEV_*`
settings (project, issue state, TLS verification) apply to all three.

## See also

Other connection:
[`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md),
[`od_get_connection()`](https://alexseymer.github.io/onedevR/reference/od_get_connection.md),
[`od_set_connection()`](https://alexseymer.github.io/onedevR/reference/od_set_connection.md)

## Examples

``` r
if (FALSE) { # \dontrun{
Sys.setenv(
  ONEDEV_HOST = "https://git.example.test",
  ONEDEV_API_TOKEN = "token",
  ONEDEV_PROJECT_PATH = "group/my-project"
)
od_get_config()
} # }
```
