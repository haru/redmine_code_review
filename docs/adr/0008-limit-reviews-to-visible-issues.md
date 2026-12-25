# 0008. Limit reviews to the tickets the user may view

- Status: Accepted
- Date: 2026-12-25

> Supersedes in part [ADR 0007](0007-identify-reviews-by-id-without-project.md) (Identify reviews by their id):
> permissions of the review project alone no longer open or change a review.

## Context

The content of a review (subject, description, status, replies) is stored in an
issue, which may be private, hold private notes, or have moved to a project the
user cannot access. The plugin checked only the permissions of the review
project, so reviews disclosed and changed what the issue page would not. Ids of
changes, changesets and attachments were also accepted without checking that
the user may view what they name.

## Decision

- A review or an assignment is shown, counted, opened or changed only if the
  user may view its issue (`Issue#visible?`, `Issue.visible_condition`). Actions
  on one review need this in addition to the permission in the review project.
  The core permissions to edit or delete issues are not required.
- Its path, file name, revision and committer are shown, and its link to the
  code is followed, only if the user may also view them: `view_changesets` in
  the project of the repository, or `Attachment#visible?` for a file.
- Replies follow the core rules for journals, including private notes.
- A change, changeset or attachment named by id must be visible to the user and
  belong to the project of the request. Creating the request ticket of an
  assignment is the exception: the ticket may be created in another project, and
  the user needs `assign_code_review` in the project of the target instead.
- Saving a review relates it to, and adds watchers from, only tickets the user
  may view.
- A refused target id (change, changeset or attachment) is answered like an
  unknown one. A review id is not: an unknown review is 404, one whose issue is
  hidden is 403 (or asks to log in). The diff and attachment views open no popup
  in either case.

## Consequences

- After a review ticket moves, the user also needs to see it in its new project.
- A role with `browse_repository` but without `view_changesets` can read diffs
  but is offered no way to add a review or a request on them.
- Progress on the revisions list differs between users.
- Unknown target ids answer 403 (or ask to log in) instead of 404.
