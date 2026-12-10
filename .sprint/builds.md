# Sprint stream: builds

## 1. NEWS bullets

* Add `od_get_build_code_problems()` for tod `build get-code-problems`.
* Add `od_get_build_unit_test_report()` and `od_download_unit_test_artifact()` for tod `build get-unit-test-report`.
* Add `od_get_build_spec_schema()` and `od_check_build_spec()` for tod `build get-spec-schema` / `check-spec`.
* Add `od_get_build_changes_since_success()` for tod `build get-changes-since-success`.
* Add `od_get_pull_request_patch()` for tod `pr get-patch` (shared internal `.od_patch()`).
* Add `od_get_valid_labels()` and `od_get_unix_timestamp()` for tod misc helpers.
* Extract `.od_write_file()` for shared download write path used by `od_download()`, artifact helpers, and unit-test artifact download.

## 2. Exported names per `_pkgdown.yml` section

### builds
- od_get_build_code_problems
- od_get_build_unit_test_report
- od_download_unit_test_artifact
- od_get_build_spec_schema
- od_check_build_spec
- od_get_build_changes_since_success

### pull requests
- od_get_pull_request_patch

### utilities
- od_get_valid_labels
- od_get_unix_timestamp

## 3. Feature status

| Feature | Issue | Status | Notes |
|---------|-------|--------|-------|
| B1 code problems | #87 | done | Query params from tod: currentProject, reference, reportName, severityLevel |
| B2 unit test report | #88 | done | Report via `.od_tod`; artifact via `.od_request_raw` + `.od_write_file` |
| M1 labels / timestamp | #78 | done | Timestamp returned as double milliseconds |
| B4 build spec | #90 | done | Schema GET `/build-spec-schema.yml`; check POST text/plain |
| P9 PR patch | #85 | done | Internal `.od_patch()`; commits from get-pull-request-patch-info |
| B3 changes since success | #89 | done | Clear error when no previous successful build |

Coordinator still needs: `devtools::document()`, NAMESPACE/man, NEWS.md, `_pkgdown.yml`, TOD-PARITY.md rows, live tests.
