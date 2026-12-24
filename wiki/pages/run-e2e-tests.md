---
title: Run the E2E tests
type: howto
sources: [S034, S035, S048, S054]
updated: 2026-12-23
---

# Run the E2E tests

Usage and seed data of the Playwright suite; parts are as planned (S035). Design background: [E2E isolated environment](./e2e-isolated-environment.md), [Why Playwright for E2E tests](./e2e-playwright-adoption.md).

In CI the suite runs through `build-scripts/e2e.sh` on every `build`-job matrix row; the
local procedure below is unchanged (S048). See [Run the E2E tests in CI](./run-e2e-in-ci.md).

## Run
- One command: `test/e2e/run.sh`; `npm test` in `test/e2e` maps to it (S035).
- Planned scope: a smoke test (login, My page), review creation from a diff screen, and the registered review appearing in the review list (S035). Budget: preparation, run and cleanup within 5 minutes (S035).
- Writes are limited to `tmp/e2e/`, `test/e2e/test-results/` and appends to `log/test.log`; core directories (`config/`, `db/`, `tmp/pids/`, `public/`) are not changed (S035).
- Failures raise explicitly: missing tools or a busy port stop the run (S034).

## Seed data as planned (S034)
1. `REDMINE_LANG=en bin/rake redmine:load_default_data` loads trackers, statuses, roles and priorities.
2. `bin/rails runner` on `support/seed.rb` creates the user, project, membership, the Git repository (with its changesets) and a `CodeReviewProjectSetting`. The setting row is required: the review UI does not show without it (see [When and how the review UI loads](./review-ui-activation.md)).
3. Values such as the revision hash are written to `tmp/e2e/seed.json`, so tests open the diff directly instead of clicking through pages.
- A dedicated member user is used instead of an admin so permission checks are exercised; the language is fixed to `en` for stable selectors and texts (S034).
- Rejected: seeding through the UI (slow, brittle) and reusing the plugin's YAML fixtures (tied to unit-test IDs, not linked to a real Git repository) (S034).

## What the seed creates now (S054)
| User (same password) | Membership |
|---|---|
| `e2e-reviewer` | all six [review permissions](./permissions.md) (added to the Manager role) in `e2e-project`, `e2e-private` and `e2e-settings` |
| `e2e-viewer` | view-only role in `e2e-project` and `e2e-settings` |
| `e2e-outsider` | none |
| `e2e-other` | every review permission, in `e2e-private` only; for checking that they [do not carry over to another project's review](./review-urls-by-id.md) |

- `e2e-private` is private. `e2e-settings` keeps settings and auto-assign scenarios away from the main project; its setting is created, with auto-assign off, before the commits are imported, so the import makes no assignment.
- Also seeded: an issue with a `.patch` attachment, and a parent and child issue with the child linked to the first commit, for the parent suggestion.
- The seed raises if the DB is outside the E2E workspace, Git is unavailable, or a repository does not import exactly two changesets (`fetch_changesets` fails silently). On Redmine master, `scm_git_path_regexp` must be set in `config/configuration.yml`.

## Driving the review UI (S035)
1. Open `/projects/e2e-project/repository/e2e/diff/src/hello.rb?rev=<sha>`.
2. Click the pencil icon `img[id^="add_revew_img_"]` (the "revew" spelling is in the plugin code; see [code_review.js internals](./review-javascript-internals.md)).
3. In the dialog form `#review_form`, fill `#review_subject` and click Apply.
4. Assert that a review icon appears on the diff line.
- Use Playwright's auto-waiting and web-first assertions only; no fixed sleeps, to avoid flakiness (S035).
- Each spec creates its own data, so results do not depend on test order (S035).
