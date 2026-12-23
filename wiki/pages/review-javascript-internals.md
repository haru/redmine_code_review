---
title: code_review.js internals
type: component
sources: [S021, S022, S029, S032, S038, S043, S052]
updated: 2026-12-23
---

# code_review.js internals

What `assets/javascripts/code_review.js` really does (S022). It registers its `data-cr-init` and `data-cr-action` handlers at the end of the file (S022); see [crLoad and data-cr-* attributes](./review-view-data-attributes.md). The overview is on [Review frontend](./review-frontend-javascript.md), the form on [New-review form](./review-new-form-view.md); the page bootstrap is on [update_diff_view partial](./update-diff-view-partial.md).

## Adding a review
1. `crInitDiffView` reads the marker into the top-level `crDiff` state, then `setAddReviewButton` walks every `table.filecontent`. The line number comes from the `data-txt` of the number `th` (the second on diff views, else the first) or of the link inside it. Each such cell becomes `#review_span_<line>_<fileIndex>`, holding the pencil `add_revew_img_…` (the spelling is in the code) unless the page is read-only (S022).
2. `clickPencil` parses `line` and `file_count` (the table index) from the pencil id and appends them to the add-review URL. The other values are already in that URL, encoded with `URLSearchParams` (S022).
3. When `path` is empty (a diff across all files), it takes the file name from the table's `th.filename` and adds `diff_all=true`; a missing name throws (S022). Attachment pages leave `path` empty, so they take this branch (S032; see [Attachment page integration](./review-attachment-page-view.md)).
4. `addReview` GETs the URL into `#review-form` and `formPopup` opens the [dialog](./review-dialog-component.md). Closing it by any route empties the form. The form's Apply button POSTs it (S022, S021).
5. The `review-added` marker makes `crInitReviewAdded` close the form and add the icon. It throws if the line's span is not on the page (S022).

## Showing a review
`setShowReviewButton` adds a review or closed-review icon to the line's span and a `#show_review_<id>` div under `#code_review`, carrying the [review's own URL](./review-urls-by-id.md) in `data-cr-url` (S022, S052). It does nothing if the line has no span (S022). `showReview` opens the div as a dialog and GETs that URL into it; the content is the [review popup](./review-popup-view.md) (S022, S029). `popupReview` scrolls to the icon first, and throws when the review has no icon on the page (S022).

The popup's Apply button POSTs the update or reply form into the same div (S022).

## Listing pages
- `crInitRevisionsView` adds a progress column to the changeset table, and throws for a revision with no entry in the counts (S022).
- `crInitRevisionView` lists a file's reviews under each `li.change`, skipping folders, entries without a link and paths not in the data (S022; see [Revision page integration](./review-revision-page-view.md)).
- `crInitEntryLink` appends the [add-review link](./review-entry-add-review-link.md) to the entry tabs, and throws when `#tab-entry` is missing (S022).

## Other handlers
The delete link's rails-ujs result and the arrow-key guard are document listeners bound once, behind `crDiffListenersBound`. HTTP failures of loads are described on [loading and error display](./review-javascript-loading-errors.md) (S022).

## History
Before [feature 007](./replace-jquery-with-plain-javascript.md) this was one jQuery file that used `eval` to parse the pencil id and did not null-check the entry tab (S038, S043). Feature 005 removed dead functions and moved view logic into the script (S038); see [Why Vitest](./vitest-javascript-unit-tests.md).
