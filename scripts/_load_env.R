# Shared dotenv + connection helpers for scripts/ (sourced, not installed).
load_dotenv <- function(path = ".env") {
  if (!file.exists(path)) {
    return(invisible(FALSE))
  }
  lines <- readLines(path, warn = FALSE)
  for (line in lines) {
    line <- sub("#.*$", "", line)
    line <- trimws(line)
    if (!nzchar(line) || !grepl("=", line, fixed = TRUE)) {
      next
    }
    parts <- strsplit(line, "=", fixed = TRUE)[[1]]
    key <- trimws(parts[[1]])
    val <- trimws(paste(parts[-1], collapse = "="))
    val <- sub("^['\"]", "", sub("['\"]$", "", val))
    if (nzchar(key)) {
      do.call(Sys.setenv, stats::setNames(list(val), key))
    }
  }
  invisible(TRUE)
}

load_dotenv(".env")
if (!nzchar(Sys.getenv("ONEDEV_RUN_LIVE_TESTS"))) {
  Sys.setenv(ONEDEV_RUN_LIVE_TESTS = "1")
}
