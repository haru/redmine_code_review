---
title: Manual assignment flow
type: component
sources: [S005, S008, S017, S028, S030, S033, S052, S059, S061]
updated: 2026-12-25
---

# Manual assignment flow

How a reviewer assigns a review task by hand, as opposed to [auto-assignment](./auto-assignment-triggers.md).

## Steps
1. The controller's `assign` action redirects to Redmine's new-issue form, pre-filled with a subject, the project's `assignment_tracker_id` and a `code` hash (`action_type`, `rev`, `rev_to`, `path`, `change_id`, `changeset_id`, `attachment_id`) (S008).
2. `CodeReviewIssueHooks#view_issues_form_details_bottom` reads `code` from the request and emits hidden `code[...]` form fields for each non-blank value. The ids are converted with `to_i` (S017).
3. Before the issue is saved, `controller_issues_new_before_save` refuses the request unless every id in `code` is visible (S059) and the user has `assign_code_review` in the target's project; that project may differ from the ticket's (S061, S017; see [Who may see a review](./review-visibility.md)).
4. After the issue is saved, `controller_issues_new_after_save` builds a `CodeReviewAssignment` from `code` (issue id, change, changeset, attachment, `file_path`, `rev`, `rev_to`, `action_type`) and calls `save!` (S017).

## Where the "Add" link comes from
Two places render it. On diff, entry and attachment pages, the `show_assignments` helper builds an "Assignments:" label, one issue link per existing assignment (`#id`, CSS classes, title `issue(status)`), and an "Add" link to `assign` carrying `action_type`, `rev`, `rev_to`, `path`, `change_id`, `attachment_id` and `changeset_id` (S033). The diff view passes `changeset_id` only when there is no change, so every new assignment is tied to one of the two, never both, which would be counted twice (S052). On the revision page the block is inline, and passes `rev`, `changeset_id` and `repository_id` instead (S028; see [Revision page integration](./review-revision-page-view.md)). The helper's link has no `repository_id`, so `find_repository` falls back to the project's main repository (S033, S008).

## Gotchas (S017)
- The hooks fire for **any** new issue whose request carries a `code` parameter. The before-save hook checks visibility and `assign_code_review` for each id given (S059, S061), but no hook checks the tracker (S017). Redmine's normal permission checks for creating an issue still apply, but nothing ties `code` to the `assign` action.
- `save!` runs inside the issue-create hook, so a failed assignment save raises from that hook instead of being reported on the form.
- Unlike the auto path, `file_path` and `action_type` are filled here (see [CodeReviewAssignment model](./code-review-assignment-model.md)).

## Issue page
The saved assignment, and any code review, appear on the issue page: see [Review rows on the issue page](./issue-page-review-rows.md) (S030).

Related: [Why reviews are addressed by id](./review-urls-by-id.md), [Controller actions](./code-review-controller-actions.md), [Plugin overview](./plugin-overview.md).
