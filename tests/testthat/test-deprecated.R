test_that(".od_deprecated warns with the old and the new name and the removal version", {
  expect_warning(
    .od_deprecated("od_old_name", "od_new_name"),
    "`od_old_name()` is deprecated since onedevr 0.11.0; use `od_new_name()` instead. It will be removed in onedevr 0.13.0.",
    fixed = TRUE,
    class = "deprecatedWarning"
  )
})

test_that(".od_deprecated takes the versions as arguments", {
  expect_warning(
    .od_deprecated("a", "b", since = "1.0.0", removal = "1.2.0"),
    "deprecated since onedevr 1.0.0; use `b()` instead. It will be removed in onedevr 1.2.0.",
    fixed = TRUE
  )
})

test_that("deprecated code comment names warn and delegate", {
  calls <- list()
  mockery::stub(od_set_code_comment_resolved, ".od_set_code_comment_state", function(id, action, ...) {
    calls[[length(calls) + 1L]] <<- action
    NULL
  })
  mockery::stub(od_resolve_code_comment, "od_set_code_comment_resolved", od_set_code_comment_resolved)
  mockery::stub(od_unresolve_code_comment, "od_set_code_comment_resolved", od_set_code_comment_resolved)
  expect_warning(od_resolve_code_comment(7, conn = list()), "od_set_code_comment_resolved", class = "deprecatedWarning")
  expect_warning(od_unresolve_code_comment(7, conn = list()), "od_set_code_comment_resolved", class = "deprecatedWarning")
  expect_equal(unlist(calls), c("resolve", "unresolve"))
  expect_error(od_set_code_comment_resolved(7, resolved = NA, conn = list()), "resolved")
})

test_that("deprecated package names warn and delegate", {
  mockery::stub(od_get_pack, "od_get_package", function(package_id, conn) paste("pkg", package_id))
  mockery::stub(od_get_pack_blobs, "od_get_package_blobs", function(package_id, as_tibble, conn) "blobs")
  mockery::stub(od_get_pack_labels, "od_get_package_labels", function(package_id, as_tibble, conn) "labels")
  expect_warning(r <- od_get_pack(3, conn = list()), "od_get_package", class = "deprecatedWarning")
  expect_equal(r, "pkg 3")
  expect_warning(r <- od_get_pack_blobs(3, conn = list()), "od_get_package_blobs", class = "deprecatedWarning")
  expect_equal(r, "blobs")
  expect_warning(r <- od_get_pack_labels(3, conn = list()), "od_get_package_labels", class = "deprecatedWarning")
  expect_equal(r, "labels")
})
