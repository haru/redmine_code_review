---
title: Review index page
type: component
sources: [S007, S008, S019, S020, S022, S031, S045, S053, S059, S061]
updated: 2026-12-25
---

# Review index page

`index.html.erb` is the project's list of reviews, rendered by the controller's `index` action (S031, S008).

## Behavior (S031)
- A "show closed reviews" checkbox appears only when the project has at least one review the user may view (`@review_count > 0`) (S059). The checkbox has `data-cr-action="toggle-closed"` and the index URL in `data-cr-url`, with no inline handler (S031). On `change`, `crActionToggleClosed` POSTs `{show_closed: <checked>}` to that URL with `crLoad` and puts the response into `#content` (S022, S045); the route allows POST (S019). The controller reads `params['show_closed'] == 'true'` and renders without the layout for XHR requests (S008).
- If the list is empty it shows the "no data" text. So a project with only closed reviews and the box unticked shows the checkbox together with "no data".
- Columns: `#` (links to the issue), status, subject, path, line, revision, committer, reviewer, date. Every column except line is sortable.
- The path cell shows the stored path, HTML-escaped, shortens a path longer than 55 characters to its first 15 characters, `...` and its last 35, shows the full path as the link title, and links to [`code_reviews/:id`](./review-urls-by-id.md) (S031, S053).
- Committer is the changeset author, and reviewer is the issue author (S031, S007).

Path, revision and committer cells are empty when the user may not view the code (`target_visible?`) (S061).

## Gotchas
- The shortened path is output with `raw`, so it is not HTML-escaped (S031).
- The date column sorts by `updated_at` but displays `created_at` (S031).
- The sort keys `path` and `user_id` are not columns of `code_reviews` any more (`file_path` replaced the first, and `user_id` was dropped) (S020, S008). They can only resolve to columns of the joined tables, and I did not check which, so the Path and Reviewer sorts may not sort what their headers say.
- The list and its count use `CodeReview.visible`, which joins `issues`, so the query has no hand-written issue join (S059).
- The pagination total counts all visible reviews, including closed ones that are hidden, while the list is filtered. Pages can therefore come up short or empty (S008).
- The list preloads each review's issue, project, status, author, attachment and repository (S061).

Related: [Controller actions](./code-review-controller-actions.md), [Install and enable the plugin](./install-and-enable-plugin.md).
