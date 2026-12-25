---
title: Review rows on the issue page
type: component
sources: [S010, S017, S030, S052, S057, S058]
updated: 2026-12-25
---

# Review rows on the issue page

`CodeReviewIssueHooks` renders the `code_review/issues_show_details_bottom` partial on the issue view via `render_on :view_issues_show_details_bottom` (S017).

## What the partial shows
It adds up to two rows. Each needs `view_code_review` on the review's or assignment's own project, not the issue's (S030, S052). When the two differ, the label starts with `<project identifier>:` (S052). The partial does `extend CodeReviewHelper`, because the hook renders without the plugin's helpers (S052).
- **Code review:** a link labelled `[repository:]path[@revision]:line N` (attachment review: `filename[@revision]:line N`) to `code_reviews/:id` (S030).
- **Review assigned for:** a link to `code_review_assignments/:id`, labelled with the path if it has one, else the revision, else the attachment filename (S030).

Because `path` is `file_path`, which `create_with_changeset` never fills but the manual hook does, auto-assigned issues show the revision and manually assigned ones a path (S030, S010, S017). The path labels show the stored path as it is, without URL decoding (S030).

## Markup
Each row is `div.attribute` holding `div.label` and `div.value`, directly under core's `div.attributes`, outside the two-column `splitcontent`. Core CSS styles it, so the plugin adds none (S057, S058). The hook position and core's attribute markup are the same in Redmine 6.0.0, 6.0.9, 6.1.3, 7.0.0 and master (S057).

The rows used to be `<tr>` / `<td>`. A browser drops those outside a table, so both rows ran together on one line (S057).

Rejected (S057):
- Only removing the table attributes: the layout stays broken.
- Core's `issue_fields_rows` with `rows.left`: half-width values, and a long path breaks the two-column layout.
- `IssueFieldsRows.new.cells`: depends on core internals.
- An identifying class per row: tests find a row by its link.

## Testing gotchas
- Core renders the "% Done" value as a `<table>`, so assert `div.attributes > tr`, not `div.attributes tr` (S057).
- `assert_select` currently uses the HTML4 parser, which keeps a stray `<tr>`. HTML5 drops it, so also assert the `div.attribute` structure (S057).
- In E2E, looking for `<tr>` proves nothing because the browser has already dropped it. Check that label and value align with core's Status attribute (S057).
- An issue with both rows cannot be made through the UI alone, so Minitest covers that case (S057).

Related: [Manual assignment flow](./manual-assignment-flow.md), [Why reviews are addressed by id](./review-urls-by-id.md), [Run the E2E tests](./run-e2e-tests.md).
