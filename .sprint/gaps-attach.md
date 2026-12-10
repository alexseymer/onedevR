# gaps-attach (#108)

## NEWS bullets

* `od_issue_set_description()`, `od_pull_request_set_description()`,
  `od_edit_issue_comment()` and `od_edit_pull_request_comment()`: the text
  argument is now optional. With `attachments` and no text, no text is sent and
  the files are appended to the existing text, as `tod ... --attach` does (#108).
* `od_edit_issue_comment()` and `od_edit_pull_request_comment()`: `""` together
  with `attachments` now sends an empty text (empties the comment before the
  files are added). Before, the key was dropped. Leave the text out to append.

## Exports per `_pkgdown.yml` section

No new exports.

## Status

#108: done offline, **not confirmed against a server** (step 1 of the plan).

Check live in a scratch project, for each of the four functions, on an item
that already has text:

1. `f(id, attachments = file)`: old text kept, link to the file appended, the
   server accepts the payload `{}`.
2. `f(id, "", attachments = file)`: only the file link remains. For comments,
   check that OneDev accepts `{"content":""}` and does not reject it or treat it
   as "no text" (`tod` never sends it).
3. `f(id, "new [x](attachment:path)", attachments = file)`: text replaced, link
   resolved.

## For the integrator

* `man/` needs `devtools::document()` (new defaults and docs for the four
  functions); `R CMD check` reports codoc mismatches until then.
* `TOD-PARITY.md`: rows `issue edit`, `issue edit-comment`, `pr edit`,
  `pr edit-comment` say "attaching without new text: see gaps"; remove that,
  and gap 5 in "Open gaps", and update totals.
