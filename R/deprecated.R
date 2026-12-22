#' Warn that an exported function has a new name
#'
#' The old name stays as a thin wrapper for two minor versions (see
#' `CONTRIBUTING.md`) and calls this first. Uses base R `.Deprecated()`, so no
#' dependency is needed. The warning has class `deprecatedWarning`.
#'
#' @param old {character} The old function name, without `()`.
#' @param new {character} The function to use instead.
#' @param removal {character} Version in which the old name is removed.
#' @param since {character} Version that introduced the new name.
#' @noRd
.od_deprecated <- function(old, new, since = "0.11.0", removal = "0.13.0") {
  .Deprecated(
    new = new,
    package = "onedevr",
    old = old,
    msg = sprintf(
      "`%s()` is deprecated since onedevr %s; use `%s()` instead. It will be removed in onedevr %s.",
      old, since, new, removal
    )
  )
}
