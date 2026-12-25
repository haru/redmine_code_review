---
title: Revision page integration
type: component
sources: [S022, S024, S028, S053, S059, S061]
updated: 2026-12-25
---

# Revision page integration

`_change_revision_view.html.erb` is rendered on a repository `revision` page (S024). It does nothing unless `@changeset` is set (S028).

## Assignments block (S028)
For users with `assign_code_review`, it renders `#code_review_assignments`: a link (`#<issue id>`, with the issue's CSS classes and a status title) for each of the changeset's `visible_assignments`, and an "Add" link to the `assign` action with `rev`, `changeset_id` and the repository id. `crInitRevisionView` moves the block right after `#changes-legend` (S022). Clicking "Add" starts the [manual assignment flow](./manual-assignment-flow.md).

## Review data for the file list (S028)
The partial emits a `<div data-cr-init="revision-view">` with no script (S028). It carries:
- `data-cr-urlprefix`: the revision's `.../<identifier>/entry` URL;
- `data-cr-reviews`: one JSON object keyed by `'/<path>'` (a leading `/` is added), whose value lists `{id, link, closed}` per review; `link` is an HTML link (`#<issue id> <subject>(<status>)` to [`code_reviews/:id`](./review-urls-by-id.md)) (S028, S053).

`crInitRevisionView` strips the prefix (and any query string) from each `li.change` link to recover the path, then appends a `<ul>` of `code_review_summary` items, with the closed or open review icon, under the entry (S022). Folders and entries without a link are skipped (S022). The script gives every change it has a key for a `<ul>`, even an empty one (S022, S028); at present the partial emits no reviews, see Gotchas. See [crLoad and data-cr-* attributes](./review-view-data-attributes.md) for the marker mechanism.

## Gotchas (S028)
- Only assignments with a visible issue are emitted, and the review list is filtered the same way (S059; see [Who may see a review](./review-visibility.md)). The per-file list iterates `@changeset.changes`, not the file changes, and has shown nothing since before that filter was added (S059).
- No eager loading: every review's `issue`, `subject` and `status`, and every assignment's `issue`, is loaded one at a time inside the loops.
- `link` is built server-side with `link_to` and inserted with `innerHTML` (S022, S028), so its escaping is Rails' `link_to`.

Related: [When and how the review UI loads](./review-ui-activation.md), [code_review.js internals](./review-javascript-internals.md).
