# Transition multiple issues to a new state

Changes the state of the issues one after the other with
[`od_issue_transition_state()`](https://alexseymer.github.io/onedevR/reference/od_issue_transition_state.md).
There is no rollback: an issue that fails (for example an unknown number
or a state the workflow does not allow) is reported in `errors` and the
others are still changed. Useful for bulk state transitions (e.g.,
closing related issues, reopening a batch).

## Usage

``` r
od_batch_transition_issues(
  issue_numbers,
  target_state,
  progress = TRUE,
  conn = NULL
)
```

## Arguments

- issue_numbers:

  numeric\|character Vector of UI issue numbers.

- target_state:

  character Target state name (e.g., `"Closed"`, `"In Progress"`).

- progress:

  logical If `TRUE` (default), report progress. Default: `TRUE`.

- conn:

  list Connection list from
  [`od_get_config()`](https://alexseymer.github.io/onedevR/reference/od_get_config.md)
  /
  [`od_connection()`](https://alexseymer.github.io/onedevR/reference/od_connection.md).
  Default: `NULL`.

## Value

list Named list with:

- `transitioned`: List with one element per transitioned issue
  (`issue_number`, `state`)

- `count`: Number of successfully transitioned issues

- `errors`: List of errors encountered (e.g., invalid state, issue not
  found), each with `issue_number`, `target_state` and `error`

- `summary`: Character vector with status message

## See also

Other batch:
[`od_batch_create_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_create_issues.md),
[`od_batch_link_issues_prs()`](https://alexseymer.github.io/onedevR/reference/od_batch_link_issues_prs.md),
[`od_batch_update_issues()`](https://alexseymer.github.io/onedevR/reference/od_batch_update_issues.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Close multiple issues
numbers <- c(10, 15, 20)
result <- od_batch_transition_issues(numbers, "Closed")
} # }
```
