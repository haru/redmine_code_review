---
title: Why reviews are addressed by id, without a project
type: decision
sources: [S052, S053, S055, S056, S059, S061]
updated: 2026-12-25
---

# Why reviews are addressed by id, without a project

A review is `/code_reviews/:id` and a review assignment is `/code_review_assignments/:id`. The project comes from the record, not from the URL, and permissions are checked there. So links still open the right code after the issue moves, and a permission held in one project no longer works on another's review (S053). The user must also be able to view the issue, so after a move the review project's permissions alone are no longer enough: see [Who may see a review](./review-visibility.md) (S059).

## Decisions and rejected alternatives (S052)
- **URL form:** like core's `/issues/:id`. Rejected: `/code_review/show?review_id=N`, which keeps two id spaces told apart by parameters, and `/issues/:id/code_review`, which does not identify a review by its own id.
- **Two new controllers:** `CodeReviewController` assumes the project in the URL, so mixing in record-based actions risks skipping a permission check through a wrong `before_action` condition. Rejected: one controller split by `only:` / `except:`, and redirecting the former write URLs.
- **Former URLs:** `show` only redirects; `update`, `reply` and `destroy` were removed, so they answer 404.
- **HTTP methods:** PATCH updates, POST replies, DELETE deletes. The popup used to send update and reply by GET, which has no CSRF check.
- **URLs given to scripts:** the server builds one URL per review, so sub-directory installs work. Rejected: appending an id to a base URL.
- **Links:** kept as `controller:` / `action:` hashes. The wiki macro also renders in mail, where a `_path` helper would give a broken relative link.

## Source project of an assignment (S052)
Assignments linked to neither a change, a changeset nor an attachment arise in normal use: the "Add" link on a whole-revision diff, or on a file the revision did not change. For these, the project the issue was created in is used, read from the first `project_id` journal entry. Rejected: answering 404 (breaks links of issues that never moved), using the issue's current project (keeps the bug), and a new column with a data migration (no more information to fill it). New assignments are always tied to a change or a changeset.

## Known limits (S052)
- An older unlinked assignment made for a repository other than the main one opens the main repository.
- One made after picking another project on the new-issue form treats that project as the source.
- A review whose change is gone and that records no repository answers 404, also after a repository was deleted and registered again.
- When the issue holding a reviewed attachment moves, the attachment follows it but the review keeps its project. A user with review permissions only in the destination project gets 403 in the popup, because permissions are checked in the review's project (S055). Its icon still appears on the attachment page if the user may view the review's issue (S061).
- A subtask moved along with its parent gets no `project_id` journal entry, so an older unlinked assignment on it counts as never moved: permission is checked in, and its main repository opened from, the new project (S056).
- `ReviewMailer` still builds the former URL; nothing calls it, so it was left alone.

Related: [Controller actions](./code-review-controller-actions.md), [Permissions](./permissions.md), [CodeReviewAssignment model](./code-review-assignment-model.md), [crLoad and data-cr-* attributes](./review-view-data-attributes.md).
