# 0007. Identify reviews by their id, without a project in the URL

- Status: Accepted (superseded in part by [ADR 0008](0008-limit-reviews-to-visible-issues.md))
- Date: 2026-12-23

## Context

A review was opened through `/projects/:id/code_review/show?review_id=N`, so the
page that built the link chose the project. After the review's issue moved to
another project, the issue page named the new project and opened a repository
that does not exist there, or a different one. Permissions were also checked
against the project in the URL while the review was loaded by id alone, so a
permission held in one project worked on reviews of another.

## Decision

- A review is addressed as `/code_reviews/:id` (GET shows it, PATCH updates,
  DELETE deletes, `POST .../reply` replies) and a review assignment as
  `/code_review_assignments/:id`.
- The project is derived from the record, never from the URL or the issue:
  `CodeReview#project`, and for assignments the project of the repository or
  attachment, else the project the issue was created in. Permissions are checked
  in that project.
- The two new controllers only serve records that decide their own project.
  `CodeReviewController` keeps the features addressed by a project.
- The former `show` URL only redirects, without loading the project it names. The
  former update, reply and destroy URLs are removed.

## Consequences

- Links keep working when an issue moves, and saved `show` links still resolve.
- Pages left open from before the upgrade cannot update, reply or delete until
  they are reloaded.
- An assignment with no changeset or attachment, created before this change for
  a repository other than the main one, still opens the main repository. New
  assignments are always tied to a change or a changeset.
- A review whose change was deleted and that records no repository answers 404
  instead of opening another repository.
