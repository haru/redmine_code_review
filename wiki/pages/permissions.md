---
title: Permissions and menu registration
type: component
sources: [S005, S008, S012, S018, S019, S052, S053, S060, S061]
updated: 2026-12-25
---

# Permissions and menu registration

Defined in `init.rb` inside the `code_review` project module (S005).

| Permission | Controller actions | Access |
|---|---|---|
| `view_code_review` | `code_review#update_diff_view`, `update_attachment_view`, `update_revisions_view`, `index`; `code_reviews#show`; `code_review_assignments#show` | `read: true` |
| `add_code_review` | `code_review#new`, `forward_to_revision`, `preview`; `code_reviews#reply` | members only |
| `edit_code_review` | `code_reviews#update` | members only |
| `delete_code_review` | `code_reviews#destroy` | members only |
| `assign_code_review` | `code_review#assign` | members only |
| `code_review_setting` | `code_review_settings#show`, `update`, `add_filter`, `edit_filter`, `sort` | members only |

Every row is from S005. A controller action that has no entry here is unreachable even when it has a route (see [Controller actions](./code-review-controller-actions.md)).

> Gotcha: `code_review_setting` lists `code_review_settings#show`, but `CodeReviewSettingsController` defines no `show` action, only `update`, `add_filter`, `edit_filter` and `sort` (S005, S012). The reason is the project settings tab: `ProjectsHelper#project_settings_tabs` adds a `code_review` tab whose action is `code_review_settings#show` and shows it only if the user is allowed that action, then renders the `code_review_settings/show` partial itself, so no `show` action is needed (S018). Holding `code_review_setting` is what makes the tab visible.

A permission is not enough to see a particular review: the issue and any target named by id must be visible too, see [Who may see a review](./review-visibility.md) (S060). Showing paths or following links to the code also needs `view_changesets` or a visible attachment, and filing a request ticket needs `assign_code_review` in the target's project (S061).

## Routes
`config/routes.rb` has two kinds of routes (S019, S053). Single records, with the project taken from the record (see [Why reviews are addressed by id](./review-urls-by-id.md)):
- `code_reviews/:id`: GET, PATCH, DELETE; `code_reviews/:id/reply`: POST.
- `code_review_assignments/:id`: GET.

Features of a project, by wildcard:
- `projects/:id/code_review/:action` to `code_review#*`, for **GET and POST only**.
- `projects/:id/code_review_settings/:action` to `code_review_settings#*`, for GET, POST, PUT and PATCH.

On the wildcard routes the action name is a URL segment, so any public action on those controllers is routable and the permission map decides what a user can reach (S019, S005). `code_review#show` has no permission entry: it skips the project filters and only redirects the former URL (S008, S052). A commented-out Rails 2 `map.connect` line is left in the file (S019).

## Menu item
The `:project_menu` entry points at `code_review#index` and is placed `:after => :repository`. It shows only when `project.repository` is present and the setting's `hide_code_review_tab` is false, and it calls `CodeReviewProjectSetting.find_or_create(project)` on each evaluation (S005). See [Project settings](./project-settings.md).

## Wiki macro
`{{review(id)}}` renders a link to `code_reviews#show`. It returns nil for a missing or zero id. The `return nil unless review` guard can never trigger, because `CodeReview.find` raises `RecordNotFound` for an unknown id (S005).

Related: [Plugin overview](./plugin-overview.md).
