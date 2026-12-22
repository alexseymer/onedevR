#' Resolve a OneDev login name to its numeric user id
#'
#' Calls `GET /users/ids/{name}`. Numeric `user` values are returned as-is.
#'
#' @param user {character|numeric} Login name or numeric user id.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {character} Character user id.
#' @endpoint GET /users/ids/{userName}
#' @family users
#' @examples
#' \dontrun{
#' od_resolve_user_id("alice")
#' }
#' @export
od_resolve_user_id <- function(user, conn = NULL) {
  conn <- .od_conn(conn)
  user <- .od_coerce_string(user)
  if (is.na(user) || !nzchar(user)) {
    stop("`user` is missing or empty.", call. = FALSE)
  }
  if (grepl("^[0-9]+$", user)) {
    return(user)
  }

  encoded <- utils::URLencode(user, reserved = TRUE)
  result <- od_request(
    method = "GET",
    endpoint = paste0("/users/ids/", encoded),
    conn = conn
  )
  id <- if (is.list(result)) result$id %||% result else result
  if (is.null(id) || !nzchar(as.character(id)[1])) {
    stop(paste0("Could not resolve OneDev user id for '", user, "'."), call. = FALSE)
  }
  as.character(id)[1]
}

#' Query OneDev users
#'
#' Calls `GET /users`.
#'
#' @param query {character} Optional OneDev user query string. Default: `NULL`.
#' @param count {integer} Maximum number of results (default `100`). OneDev returns at most 100 per request; larger values are fetched in several requests.
#' @param offset {integer} Result offset (default `0`).
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {tibble|list} A tibble of users (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /users
#' @family users
#' @examples
#' \dontrun{
#' od_query_users(count = 20L)
#' }
#' @export
od_query_users <- function(
  query = NULL,
  count = 100L,
  offset = 0L,
  as_tibble = NULL,
  conn = NULL
) {
  conn <- .od_conn(conn)
  query <- .od_coerce_string(query)
  payload <- .od_get_list(
    "/users",
    query = if (nzchar(query)) query else NULL,
    count = count,
    offset = offset,
    conn = conn,
    request = od_request
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Get a single user
#'
#' @param user {character|numeric} Login name or numeric user id.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @param use_internal_id {logical} If `TRUE`, treat `user` as the internal REST id. Default: `FALSE`.
#' @return {list} Parsed user object.
#' @endpoint GET /users/{userId}
#' @family users
#' @examples
#' \dontrun{
#' od_get_user("alice")
#' }
#' @export
od_get_user <- function(user, conn = NULL, use_internal_id = FALSE) {
  conn <- .od_conn(conn)
  user_id <- .od_resolve_entity_id(
    user,
    od_resolve_user_id,
    use_internal_id = use_internal_id,
    conn = conn
  )
  od_request("GET", paste0("/users/", user_id), conn = conn)
}

#' Get the authenticated user (`/users/me`)
#'
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} Parsed user object.
#' @endpoint GET /users/me
#' @family users
#' @examples
#' \dontrun{
#' od_get_me()
#' }
#' @export
od_get_me <- function(conn = NULL) {
  conn <- .od_conn(conn)
  od_request("GET", "/users/me", conn = conn)
}

#' Login name of the current user
#'
#' Returns the login name to use for "me", for example as the value of an
#' `Assignee` field. It asks `GET /users/me`; if the server answers 401, 403 or
#' 404 for that endpoint (some tokens cannot call it), it falls back to the
#' `username` of the connection (`ONEDEV_USERNAME`). Other errors, such as
#' network failures, are not hidden.
#'
#' A username does not change the auth mode when `auth` is set explicitly. To
#' keep token (Bearer) auth and still provide a name, set
#' `ONEDEV_AUTH=bearer` together with `ONEDEV_USERNAME`, or pass
#' `auth = "bearer"` and `username` to [od_connection()].
#'
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {character} Login name.
#' @endpoint GET /users/me
#' @family users
#' @examples
#' \dontrun{
#' od_create_issue("Fix it", fields = list(Assignee = od_whoami()))
#' }
#' @export
od_whoami <- function(conn = NULL) {
  conn <- .od_conn(conn)
  failure <- NULL
  me <- tryCatch(
    od_get_me(conn = conn),
    error = function(e) {
      refused <- if (inherits(e, "od_http_error")) {
        e$status %in% c(401L, 403L, 404L)
      } else {
        grepl("HTTP 40[134]\\]", conditionMessage(e))
      }
      if (!refused) {
        stop(e)
      }
      failure <<- conditionMessage(e)
      NULL
    }
  )
  name <- .od_coerce_string(me$name %||% "")
  if (nzchar(name)) {
    return(name)
  }
  configured <- .od_coerce_string(conn$username %||% "")
  if (nzchar(configured)) {
    return(configured)
  }
  stop(
    "Could not determine the current user: ",
    failure %||% "GET /users/me returned no login name",
    ", and no username is configured. Set ONEDEV_USERNAME (add ONEDEV_AUTH=bearer",
    " to keep token auth) or pass `username` to od_connection().",
    call. = FALSE
  )
}

#' Numeric user id of `user`, or of the current user when `user` is empty
#'
#' The current user is read from `GET /users/me`; when that is refused, the
#' login name from [od_whoami()] is resolved instead. `get_me`, `whoami` and
#' `resolve` are passed in so callers keep their own stubbing points in tests.
#'
#' @noRd
.od_user_id_or_me <- function(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id) {
  if (!is.null(user) && nzchar(as.character(user)[1])) {
    return(resolve(user, conn = conn))
  }
  me <- tryCatch(get_me(conn = conn), error = function(e) NULL)
  id <- as.character(me$id %||% "")[1]
  if (nzchar(id)) {
    return(id)
  }
  resolve(whoami(conn = conn), conn = conn)
}

#' Id of the author to send with a new comment
#'
#' `user` `NULL` or `""` means the current user (one `GET /users/me`, else the
#' login name from `od_whoami()`); if that cannot be determined or resolved the
#' result is `NULL` and the comment is sent without `userId`, as before. A given
#' `user` that cannot be resolved is an error. `get_me`, `whoami` and `resolve`
#' are passed in so callers keep their own stubbing points in tests.
#'
#' @noRd
.od_comment_user_id <- function(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id) {
  if (!is.null(user) && (!is.atomic(user) || length(user) != 1L || is.na(user))) {
    stop("`user` must be a login name or a numeric user id.", call. = FALSE)
  }
  if (is.null(user) || !nzchar(as.character(user))) {
    return(tryCatch(
      .od_user_id_or_me(NULL, conn, get_me = get_me, whoami = whoami, resolve = resolve),
      error = function(e) NULL
    ))
  }
  resolve(user, conn = conn)
}

#' Get email addresses for a user
#'
#' @param user {character|numeric} Login name or numeric user id. Defaults to the authenticated user
#'   via [od_get_me()] when `NULL`. Default: `NULL`.
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {tibble|list} A tibble of email addresses (default), or a list when
#'   `as_tibble = FALSE`.
#' @endpoint GET /users/{userId}/email-addresses
#' @family users
#' @examples
#' \dontrun{
#' od_get_user_emails()
#' }
#' @export
od_get_user_emails <- function(user = NULL, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  user_id <- .od_user_id_or_me(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id)
  if (!nzchar(user_id)) {
    stop("Could not determine user id for email lookup.", call. = FALSE)
  }
  payload <- od_request(
    "GET",
    paste0("/users/", user_id, "/email-addresses"),
    conn = conn
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' List SSH keys for a user
#'
#' **Experimental:** not yet verified against a live OneDev server; the
#' interface and behaviour may change.
#'
#' Retrieves all SSH public keys registered for a user account.
#'
#' @param user {character|numeric} Login name or numeric user id. Defaults to the authenticated user
#'   via [od_get_me()] when `NULL`. Default: `NULL`.
#' @param as_tibble {logical} If `TRUE` (default via `options(onedevr.as_tibble)`), return
#'   a tibble via [od_as_tibble()]. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {tibble|list} A tibble of SSH keys (default), or a list when `as_tibble = FALSE`.
#' @endpoint GET /users/{userId}/ssh-keys
#' @family users
#' @examples
#' \dontrun{
#' od_list_user_ssh_keys()
#' }
#' @export
od_list_user_ssh_keys <- function(user = NULL, as_tibble = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  user_id <- .od_user_id_or_me(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id)
  if (!nzchar(user_id)) {
    stop("Could not determine user id for SSH key lookup.", call. = FALSE)
  }
  payload <- od_request(
    "GET",
    paste0("/users/", user_id, "/ssh-keys"),
    conn = conn
  )
  od_as_tibble(payload, as_tibble = as_tibble)
}

#' Add an SSH key to a user account
#'
#' Registers a new SSH public key for the authenticated or specified user with
#' `POST /ssh-keys` (`content` and `ownerId`; verified live on OneDev 17.2.11).
#' The user-scoped `POST /users/{userId}/ssh-keys` answers HTTP 500 there, and
#' the object `{content, name}` is rejected with HTTP 400 (unrecognized field
#' `name`). OneDev takes the name of the key from its comment.
#'
#' @param content {character} SSH public key content (starting with `ssh-rsa`, `ssh-ed25519`, etc.).
#' @param name {character} Not supported by the server: a value gives a
#'   warning and is not sent. Put the name in the comment of the key. Default: `NULL`.
#' @param user {character|numeric} Login name or numeric user id. Defaults to the authenticated user. Default: `NULL`.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {integer} Id of the new key (use it with [od_delete_user_ssh_key()]).
#' @endpoint POST /ssh-keys
#' @family users
#' @examples
#' \dontrun{
#' od_add_user_ssh_key("ssh-ed25519 AAAA... laptop")
#' }
#' @export
od_add_user_ssh_key <- function(content, name = NULL, user = NULL, conn = NULL) {
  conn <- .od_conn(conn)
  content <- .od_coerce_string(content)
  .od_require(content, "content")

  user_id <- .od_user_id_or_me(user, conn, get_me = od_get_me, whoami = od_whoami, resolve = od_resolve_user_id)
  if (!nzchar(user_id)) {
    stop("Could not determine user id for SSH key registration.", call. = FALSE)
  }

  if (!is.null(name) && !is.na(name[1]) && nzchar(as.character(name)[1])) {
    warning(
      "`name` is not supported by OneDev and is not sent; put the name in the ",
      "comment of the key.",
      call. = FALSE
    )
  }

  od_request(
    method = "POST",
    endpoint = "/ssh-keys",
    body = list(content = content, ownerId = as.integer(user_id)),
    conn = conn
  )
}

#' Delete an SSH key
#'
#' **Experimental:** not yet verified against a live OneDev server (it deletes a
#' credential); the interface and behaviour may change.
#'
#' Removes an SSH public key with `DELETE /ssh-keys/{id}`. SSH key ids are global,
#' so no user is needed; list a user's keys with [od_list_user_ssh_keys()] to find
#' the id.
#'
#' @param ssh_key_id {character|numeric} Numeric SSH key ID.
#' @param conn {list} Connection list from [od_get_config()] / [od_connection()]. Default: `NULL`.
#' @return {list} Parsed API response (typically `NULL` on success).
#' @endpoint DELETE /ssh-keys/{sshKeyId}
#' @family users
#' @examples
#' \dontrun{
#' od_delete_user_ssh_key(1)
#' }
#' @export
od_delete_user_ssh_key <- function(ssh_key_id, conn = NULL) {
  conn <- .od_conn(conn)
  ssh_key_id <- .od_coerce_string(ssh_key_id)
  ssh_key_id <- .od_check_id(ssh_key_id, "ssh_key_id")
  od_request(
    method = "DELETE",
    endpoint = paste0("/ssh-keys/", ssh_key_id),
    conn = conn
  )
}
