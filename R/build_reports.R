#' Coerce a build/PR reference for tod query parameters
#' @noRd
.od_tod_reference <- function(x, name) {
  .od_check_scalar(x, name)
  ref <- if (is.numeric(x)) {
    format(x[1], scientific = FALSE, trim = TRUE)
  } else {
    .od_coerce_string(x)
  }
  .od_require(ref, name)
  ref
}

#' Get code problems reported in a build
#'
#' Returns problems at or above `severity` for the named report
#' (`tod build get-code-problems`).
#'
#' @param build_number {character|numeric} Build reference (`100`, `"#100"`, or
#'   `"project#100"`).
#' @param report_name {character} Code problem report name.
#' @param severity {character} Minimum severity: `"CRITICAL"`, `"HIGH"`,
#'   `"MEDIUM"`, or `"LOW"` (default `"CRITICAL"`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`),
#'   return a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {tibble|list} Code problems.
#' @endpoint GET /tod/get-build-code-problems
#' @family builds
#' @examples
#' \dontrun{
#' od_get_build_code_problems(100, "spotbugs", severity = "HIGH")
#' }
#' @export
od_get_build_code_problems <- function(
  build_number,
  report_name,
  severity = c("CRITICAL", "HIGH", "MEDIUM", "LOW"),
  as_tibble = NULL,
  conn = NULL
) {
  conn <- .od_conn(conn)
  reference <- .od_tod_reference(build_number, "build_number")
  report_name <- .od_coerce_string(report_name)
  .od_require(report_name, "report_name")
  severity <- toupper(.od_coerce_string(severity))
  severity <- match.arg(severity, c("CRITICAL", "HIGH", "MEDIUM", "LOW"))

  payload <- .od_tod(
    "get-build-code-problems",
    query = list(
      currentProject = .od_current_project(conn),
      reference = reference,
      reportName = report_name,
      severityLevel = severity
    ),
    conn = conn
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get a unit test report from a build
#'
#' Fetches the report payload (`tod build get-unit-test-report` without
#' `--artifact`).
#'
#' @param build_number {character|numeric} Build reference (`100`, `"#100"`, or
#'   `"project#100"`).
#' @param report_name {character} Unit test report name.
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`),
#'   return a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {tibble|list} Unit test report data.
#' @endpoint GET /tod/get-build-unit-test-report
#' @family builds
#' @examples
#' \dontrun{
#' od_get_build_unit_test_report(100, "jest")
#' }
#' @export
od_get_build_unit_test_report <- function(
  build_number,
  report_name,
  as_tibble = NULL,
  conn = NULL
) {
  conn <- .od_conn(conn)
  reference <- .od_tod_reference(build_number, "build_number")
  report_name <- .od_coerce_string(report_name)
  .od_require(report_name, "report_name")

  payload <- .od_tod(
    "get-build-unit-test-report",
    query = list(
      currentProject = .od_current_project(conn),
      reference = reference,
      reportName = report_name
    ),
    conn = conn
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Download a unit test report artifact from a build
#'
#' Same tod endpoint as [od_get_build_unit_test_report()], with `artifactPath`
#' set (`tod build get-unit-test-report --artifact`).
#'
#' @param build_number {character|numeric} Build reference (`100`, `"#100"`, or
#'   `"project#100"`).
#' @param report_name {character} Unit test report name.
#' @param artifact {character} Artifact path within the report.
#' @param path {character} Local destination file path.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()].
#'   Default: `NULL`.
#' @return {character} Normalized destination path, invisibly.
#' @endpoint GET /tod/get-build-unit-test-report
#' @family builds
#' @examples
#' \dontrun{
#' od_download_unit_test_artifact(100, "jest", "output.xml", tempfile())
#' }
#' @export
od_download_unit_test_artifact <- function(
  build_number,
  report_name,
  artifact,
  path,
  conn = NULL
) {
  conn <- .od_conn(conn)
  reference <- .od_tod_reference(build_number, "build_number")
  report_name <- .od_coerce_string(report_name)
  artifact <- .od_coerce_string(artifact)
  path <- as.character(path)[1]
  .od_require(report_name, "report_name")
  .od_require(artifact, "artifact")
  .od_require(path, "path")

  raw <- .od_request_raw(
    method = "GET",
    endpoint = "/tod/get-build-unit-test-report",
    query = list(
      currentProject = .od_current_project(conn),
      reference = reference,
      reportName = report_name,
      artifactPath = artifact
    ),
    conn = conn,
    accept = "*/*"
  )
  .od_write_file(raw, path)
}
