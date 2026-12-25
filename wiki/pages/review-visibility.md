---
title: Who may see a review
type: decision
sources: [S059, S060, S061]
updated: 2026-12-25
---

# Who may see a review

A review's content lives in its issue, so it is shown, counted, opened and changed only if the user may view that issue; targets named by id must be visible too (S060). Recorded in `docs/adr/0008-limit-reviews-to-visible-issues.md` (S059).

## Rules (S059, S060)
- `CodeReviewTarget.authorize!` checks `change_id`, `changeset_id` and `attachment_id`: visible, in a project, and in the request's project. Callers: `code_review#new`, `assign`, `update_attachment_view` and the hook before a new issue is saved. The hook does not require the same project, but requires `assign_code_review` in the target's project (S061).
- A refused target id and an unknown one both raise `::Unauthorized` (403, or login), so existence is not revealed. Review ids differ: unknown is 404, hidden is 403 (S061). Neither opens a popup on the diff or attachment view (S061).
- `target_visible?` (`CodeReviewTargetVisibility`) decides whether paths, file names, revisions and links to the code are shown: `view_changesets` in the repository's project, or `Attachment#visible?` (S061).
- `code_review_assignments#show` requires both the issue and the target to be visible (S061).
- Saving a review relates and adds watchers only for issues the user may view (S061).
- `CodeReview#visible?` and `CodeReviewAssignment#visible?` follow `Issue#visible?`; the scope `CodeReview.visible` filters in SQL where counts and pages matter. Neither includes the review project's permission.
- Replies use core's `visible_journals_with_index`, which applies the private-note rules.

## Rejected alternatives (S059)
- Answering 404 for both: anonymous users need a separate login branch, and `render_404` in a hook does not stop the save.
- A `before_action` patched into `IssuesController`, or checking after the save: another core patch, or the ticket already exists.
- `Journal.visible` for replies: keeps entries whose only details are hidden.
- Passing the parent issue through `safe_attributes=`: it would also require `manage_subtasks`.

## Gotchas (S059)
- `new` must check both `change_id` (form) and `review[change_id]` (save).
- A hidden parent issue is handed to core as `0`, so it fails like an unknown number; the typed value is kept for the form.
- Review counts depend on `User.current`; tests of them must set it and load the `enabled_modules` fixtures.
- `Changeset.visible` needs the repository module enabled.
- `browse_repository` without `view_changesets` can read a diff but is offered no add-review or request control (S061).

Related: [Permissions](./permissions.md), [Why reviews are addressed by id](./review-urls-by-id.md), [Review ↔ Issue delegation](./code-review-issue-delegation.md).
