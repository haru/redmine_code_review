---
title: Review frontend (JavaScript and partials)
type: component
sources: [S003, S016, S021, S022, S023, S024, S025, S029, S038, S039, S043, S052]
updated: 2026-12-23
---

# Review frontend (JavaScript and partials)

`assets/javascripts/code_review.js` adds review UI to Redmine's repository and attachment pages. The application hooks render the `code_review/html_header` (head) and `code_review/body_bottom` (end of body) partials on every page (S016), but the header partial includes `code_review.js` and `code_review.css` only when `@project` is set and has the `code_review` module enabled (S025). Pages without a project, or in projects without the module, do not load the script. See [Plugin overview](./plugin-overview.md) and [When and how the review UI loads](./review-ui-activation.md).

## What it does
- Diff views get pencil icons for adding a review on a line, and icons that open existing reviews. Changeset lists get a progress column, and revision pages list each file's reviews (S022). Attachment views allow reviews on uploaded files (S003).
- The only state kept in `code_review.js` is `crDiff`, read from the diff page's marker (S022). The `review_counts[]` and `code_reviews_*` maps that S003 describes are no longer in the script (S022).

## Inline view scripts
After feature 007 view templates carry no `<script>` blocks or inline handlers: values travel in `data-cr-init` / `data-cr-action` attributes, see [crLoad and data attributes](./review-view-data-attributes.md) and [Why plain JavaScript](./replace-jquery-with-plain-javascript.md) (S043). Before it, templates kept only value hand-off and function calls; handlers and DOM logic live in `code_review.js` and are unit tested (S038, S039). Details: [Why Vitest](./vitest-javascript-unit-tests.md), [Run the JavaScript unit tests](./run-javascript-unit-tests.md).

## JS function → controller action (S022)
| Trigger | Request | Purpose |
|---|---|---|
| `clickPencil()` → `addReview(url)` | GET `code_review#new` | load the review form |
| the form's Apply button | POST `code_review#new` | submit a new review |
| `showReview()` | GET `code_reviews/:id` | display the review popup |
| the popup's Apply button | POST to the form's URL: update (`_method=patch`) or `reply` | change or answer a review (S052) |
| the popup's Delete link (rails-ujs) | DELETE `code_reviews/:id` (S029) | reload on success, alert on failure |

See [Why reviews are addressed by id](./review-urls-by-id.md).

There is no `updateDiff()` function. The diff UI is set up by `crInitDiffView` from the `diff-view` marker of the [update_diff_view partial](./update-diff-view-partial.md) (S022, S023), which `_body_bottom` loads through the `update_diff_view` action (S024; see [activation](./review-ui-activation.md)). S003 gives a different table, with `clickPencil()` as the POST and an `updateDiff()` function; the code shows otherwise (S022).

## Partials
- `code_review/_new_form.html.erb`: the creation form, loaded by `addReview()` (S003).
- `code_reviews/_show.html.erb`: the [review popup](./review-popup-view.md), loaded by `showReview()` (S029).
- `code_review/_update_diff_view.html.erb`: the diff page's `diff-view` marker (S023).
- `code_review/_add_success.html.erb`: the post-create response; its marker closes the form and adds the new icon (S022).

## The new-review form
The form's fields, hidden values and submission are described on [New-review form](./review-new-form-view.md) (S021).

Creation flow: click pencil → GET `new` returns `_new_form` → POST `new` creates the review and its issue → `_add_success` (S003, S022).

Related: [Controller actions](./code-review-controller-actions.md), [Review ↔ Issue delegation](./code-review-issue-delegation.md).
