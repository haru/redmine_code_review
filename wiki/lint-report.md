# Wiki Lint Report — 2026-12-23

| # | Check | Severity | Page | Finding | Suggested fix |
|---|-------|----------|------|---------|---------------|
| 1 | stale | semantic | plugin-overview.md | "The plugin is version 1.2.2"; `version.rb` says 1.2.3 | Ingest `version.rb` |
| 2 | stale | semantic | install-and-enable-plugin.md | "version 1.2.2 per S005"; `version.rb` says 1.2.3 | Ingest `version.rb` |
| 3 | stale | semantic | code-review-creation-flow.md | S008 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 4 | stale | semantic | review-attachment-page-view.md | S008, S022, S023 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 5 | stale | semantic | review-new-form-view.md | S022 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 6 | stale | semantic | review-ui-activation.md | S005, S008, S022 re-ingested after the page's `updated` date; claims still match the code | Refresh the page date on the next ingest that touches it |
| 7 | citations | semantic | review-new-form-view.md | The Hidden fields, Visible fields, Tracker select, Status and Errors bullets have no source ID of their own | Add (S021) to each |
| 8 | citations | semantic | auto-assignment-system.md | "The `Change` and `Changeset` patches also add `has_many` associations and count helpers" is uncited | Cite S011, S013 |
| 9 | citations | semantic | auto-assignment-triggers.md | "Two separate hooks can call `CodeReviewAssignment.create_with_changeset`. They behave differently" is uncited | Cite S011, S013 |
| 10 | page-length | structural | vitest-javascript-unit-tests.md | 607 words; SCHEMA.md splits pages over 600 | Split on the next ingest of its source |
