---
title: Review popup (_show partial)
type: component
sources: [S005, S007, S008, S029, S043, S052, S053, S022, S055, S059, S061]
updated: 2026-12-25
---

# Review popup (`_show.html.erb`)

`code_reviews/_show.html.erb`, rendered by `CodeReviewsController`'s `show` (XHR), `reply` and `update` actions, and shown in a [dialog](./review-dialog-component.md) by `showReview` (S029, S053; see [code_review.js internals](./review-javascript-internals.md)).

## Layout (S029)
- A flash area: `error_messages_for` for `review` and `reply`, plus `@notice` and `@error` (set by the controller, for example the locking-conflict message) (S029, S008).
- A toolbar. **Update** (shown if `authorize_for('code_reviews', 'update')`) reveals a hidden edit form. **Delete** (if `destroy`) is a remote DELETE link with a confirm, whose result `code_review.js` handles: success reloads the page without `review_id`, failure shows an alert (S029, S022).
- A title linking to the issue (tracker, `#id`, status), the subject, an author avatar with created and updated times, and the comment rendered with `textilizable` (wiki markup) (S029).
- The issue's journals the user may view (`visible_journals_with_index`, so private notes follow core rules), as a history (S059). A branch for ChiliProject (`respond_to?('render_journal')`) and one for Redmine use different partials. Only the Redmine branch is relevant here, since the plugin requires Redmine >= 6.0 (S029, S005).
- A reply form, shown if `authorize_for('code_reviews', 'reply')` (S029).

## Forms (S029)
- **Edit:** hidden `review[lock_version]` and `issue[lock_version]`; subject; a status select if the user has allowed statuses; comment. Apply sends the serialized form with `crLoad` as a POST carrying `_method=patch` (S029, S052). Cancel hides the form.
- **Reply:** the same hidden fields, an optional status select (`review[status_id]`), and `reply[comment]`. Apply POSTs it to `code_reviews/:id/reply` (S029, S052).
- The controller reads `params[:issue][:lock_version]` for optimistic locking, which is why both forms carry it. On a stale value or a validation failure, `reply` and `update` reload the review and issue, set `@error`, and re-render this partial with status 200, keeping the typed text in an open form (S055). `reply` accepts only `status_id` under `review`; `update` accepts `subject`, `comment`, `status_id` and `lock_version` (S055).

## Permission mapping
In `init.rb`, `update` belongs to `edit_code_review`, `destroy` to `delete_code_review`, and `reply` to `add_code_review` (S005). So reply needs the add permission, not a separate one. These checks only hide the buttons, and `CodeReviewsController` enforces the same permissions in the review's own project (S005, S052; see [reviews by id](./review-urls-by-id.md)). Every action also requires that the user may view the review's issue (S061; see [Who may see a review](./review-visibility.md)).

## Consequences
A reply with a status selected changes the review's issue status, because `reply` assigns `status_id` through the review's delegation to the issue and then saves the issue (S055, S007, S029).
