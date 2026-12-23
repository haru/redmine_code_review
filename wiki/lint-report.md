# Wiki Lint Report — 2026-12-23

| # | Check | Severity | Page | Finding | Suggested fix |
|---|-------|----------|------|---------|---------------|
| 1 | contradictions | semantic | review-view-data-attributes.md | The methods bullet lists `showReview` among the POST calls, then says "`showReview` is GET". The code uses GET (introduced by the 2026-12-23 ingest) | Remove `showReview` from the POST list |
| 2 | contradictions | semantic | replace-jquery-with-plain-javascript.md | "the update and reply forms still send GET" (S043) conflicts with review-urls-by-id.md and review-popup-view.md: they now send PATCH (as POST) and POST (S052) | Say this was true for feature 007 and link to review-urls-by-id.md |
| 3 | stale | semantic | plugin-overview.md | "The plugin is version 1.2.2"; `version.rb` says 1.2.3 | Ingest `version.rb` |
| 4 | stale | semantic | install-and-enable-plugin.md | "version 1.2.2 per S005"; `version.rb` says 1.2.3 | Ingest `version.rb` |
| 5 | stale | semantic | code-review-creation-flow.md | S008 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 6 | stale | semantic | code-review-issue-delegation.md | S008 re-ingested after the page's `updated` date; claims still hold; "the controller's `destroy` action" is now `CodeReviewsController#destroy` | Refresh the page date on the next ingest that touches it |
| 7 | stale | semantic | review-attachment-page-view.md | S008, S022, S023 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 8 | stale | semantic | review-javascript-loading-errors.md | S022 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 9 | stale | semantic | review-new-form-view.md | S022 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 10 | stale | semantic | review-ui-activation.md | S005, S008, S022 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 11 | citations | semantic | code-review-controller-actions.md | "Repository views, rendered as partials…" lost its citation when the 2026-12-23 ingest removed "(S001)" from the lead-in | Add (S001) |
| 12 | citations | semantic | review-new-form-view.md | The Hidden fields, Visible fields, Tracker select, Status and Errors bullets have no source ID of their own | Add (S021) to each |
| 13 | citations | semantic | auto-assignment-system.md | "The `Change` and `Changeset` patches also add `has_many` associations and count helpers" is uncited | Cite S011, S013 |
| 14 | citations | semantic | auto-assignment-triggers.md | "Two separate hooks can call `CodeReviewAssignment.create_with_changeset`. They behave differently" is uncited | Cite S011, S013 |
| 15 | page-length | structural | vitest-javascript-unit-tests.md | 607 words; SCHEMA.md splits pages over 600 | Split on the next ingest of its source |
