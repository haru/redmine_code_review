# Source Registry

Append-only IDs (S001, S002…). Dedup key: normalized path or URL.
Sources are immutable inputs — the wiki never edits them.

| ID | Source | Type | First ingested | Last ingested | Pages touched |
|----|--------|------|----------------|---------------|---------------|
| S001 | https://deepwiki.com/haru/redmine_code_review (overview, 3.1, 3.4, 4.2 fetched via headless Chromium; DeepWiki index of 2025-09-23, commit 210e21) | url | 2026-11-21 | 2026-11-21 | plugin-overview.md, code-review-issue-delegation.md, code-review-controller-actions.md, auto-assignment-system.md, auto-assignment-filters.md |
| S002 | https://deepwiki.com/haru/redmine_code_review/2-getting-started (headless Chromium; DeepWiki index of 2025-09-23) | url | 2026-11-21 | 2026-11-21 | install-and-enable-plugin.md, plugin-overview.md |
| S003 | https://deepwiki.com/haru/redmine_code_review/3-core-components (headless Chromium; DeepWiki index of 2025-09-23) | url | 2026-11-21 | 2026-11-21 | review-frontend-javascript.md, code-review-controller-actions.md, plugin-overview.md |
| S004 | https://deepwiki.com/haru/redmine_code_review/4-configuration (headless Chromium; DeepWiki index of 2025-09-23) | url | 2026-11-21 | 2026-11-21 | project-settings.md, auto-assignment-filters.md, plugin-overview.md |
| S005 | init.rb | file | 2026-11-21 | 2026-12-23 | permissions.md, plugin-overview.md, install-and-enable-plugin.md, code-review-controller-actions.md |
| S006 | app/models/code_review_project_setting.rb | file | 2026-11-21 | 2026-11-21 | project-settings.md, auto-assignment-system.md, plugin-overview.md |
| S007 | app/models/code_review.rb | file | 2026-11-21 | 2026-12-23 | code-review-issue-delegation.md |
| S008 | app/controllers/code_review_controller.rb | file | 2026-11-21 | 2026-12-23 | code-review-creation-flow.md, code-review-controller-actions.md, code-review-issue-delegation.md |
| S009 | lib/code_review_auto_assign_settings.rb | file | 2026-11-21 | 2026-11-21 | auto-assignment-filters.md, auto-assignment-system.md |
| S010 | app/models/code_review_assignment.rb | file | 2026-11-21 | 2026-11-21 | code-review-assignment-model.md, auto-assignment-system.md, issue-page-review-rows.md |
| S011 | lib/code_review_change_patch.rb | file | 2026-11-21 | 2026-11-21 | auto-assignment-system.md, auto-assignment-filters.md, code-review-assignment-model.md, auto-assignment-triggers.md, review-statistics-helpers.md |
| S012 | app/controllers/code_review_settings_controller.rb | file | 2026-11-21 | 2026-11-21 | project-settings.md, auto-assignment-filters.md, permissions.md |
| S013 | lib/code_review_changeset_patch.rb | file | 2026-11-21 | 2026-11-21 | auto-assignment-triggers.md, review-statistics-helpers.md, auto-assignment-system.md, auto-assignment-filters.md, plugin-overview.md |
| S014 | lib/code_review_issue_patch.rb | file | 2026-11-21 | 2026-11-21 | code-review-issue-delegation.md, plugin-overview.md |
| S015 | lib/code_review_attachment_patch.rb | file | 2026-11-21 | 2026-11-21 | plugin-overview.md |
| S016 | lib/code_review_application_hooks.rb | file | 2026-11-21 | 2026-11-21 | plugin-overview.md, review-frontend-javascript.md |
| S017 | lib/code_review_issue_hooks.rb | file | 2026-11-21 | 2026-12-25 | manual-assignment-flow.md, code-review-controller-actions.md, code-review-assignment-model.md, plugin-overview.md, issue-page-review-rows.md |
| S018 | lib/code_review_projects_helper_patch.rb | file | 2026-11-21 | 2026-11-21 | permissions.md, project-settings.md |
| S019 | config/routes.rb | file | 2026-11-21 | 2026-12-23 | permissions.md, plugin-overview.md |
| S020 | db/migrate (22 migration files) | directory | 2026-11-21 | 2026-11-21 | database-schema.md, plugin-overview.md, code-review-issue-delegation.md |
| S021 | app/views/code_review/_new_form.html.erb | file | 2026-11-21 | 2026-11-21 | review-frontend-javascript.md, code-review-creation-flow.md, review-new-form-view.md |
| S022 | assets/javascripts/code_review.js | file | 2026-11-21 | 2026-12-23 | review-javascript-internals.md, review-javascript-loading-errors.md, review-frontend-javascript.md, review-attachment-page-view.md, review-revision-page-view.md, review-index-page.md, review-ui-activation.md, update-diff-view-partial.md, review-entry-add-review-link.md |
| S023 | app/views/code_review/_update_diff_view.html.erb | file | 2026-11-21 | 2026-12-23 | update-diff-view-partial.md, review-frontend-javascript.md |
| S024 | app/views/code_review/_body_bottom.html.erb | file | 2026-11-21 | 2026-11-23 | review-ui-activation.md, update-diff-view-partial.md, review-frontend-javascript.md, plugin-overview.md |
| S025 | app/views/code_review/_html_header.html.erb | file | 2026-11-21 | 2026-11-23 | review-ui-activation.md, review-frontend-javascript.md, plugin-overview.md |
| S026 | app/views/code_review/_change_repository_view.html.erb | file | 2026-11-21 | 2026-11-23 | review-ui-activation.md, code-review-controller-actions.md |
| S027 | app/views/code_review/_change_entry_norevision_view.html.erb | file | 2026-11-21 | 2026-12-23 | review-entry-add-review-link.md, review-javascript-internals.md, code-review-controller-actions.md |
| S028 | app/views/code_review/_change_revision_view.html.erb | file | 2026-11-21 | 2026-11-23 | review-revision-page-view.md, review-javascript-internals.md, code-review-controller-actions.md |
| S029 | app/views/code_reviews/_show.html.erb (moved from app/views/code_review/) | file | 2026-11-21 | 2026-12-23 | review-popup-view.md, review-javascript-internals.md, code-review-controller-actions.md |
| S030 | app/views/code_review/_issues_show_details_bottom.html.erb | file | 2026-11-21 | 2026-12-25 | manual-assignment-flow.md, issue-page-review-rows.md |
| S031 | app/views/code_review/index.html.erb | file | 2026-11-21 | 2026-12-23 | review-index-page.md, code-review-controller-actions.md, install-and-enable-plugin.md |
| S032 | app/views/code_review/_change_attachement_view.html.erb | file | 2026-11-21 | 2026-11-23 | review-attachment-page-view.md, review-ui-activation.md, review-javascript-internals.md |
| S033 | app/helpers/code_review_helper.rb | file | 2026-11-21 | 2026-12-23 | manual-assignment-flow.md, update-diff-view-partial.md |
| S034 | specs/001-playwright-e2e-tests/research.md | feature-artifact | 2026-11-22 | 2026-11-22 | e2e-playwright-adoption.md, e2e-isolated-environment.md, run-e2e-tests.md |
| S035 | specs/001-playwright-e2e-tests/plan.md | feature-artifact | 2026-11-22 | 2026-11-22 | e2e-playwright-adoption.md, e2e-isolated-environment.md, run-e2e-tests.md, plugin-overview.md |
| S036 | specs/004-rubocop-ci/research.md | feature-artifact | 2026-11-22 | 2026-11-22 | rubocop-pinned-gemfile-and-renovate.md, run-rubocop.md, rubocop-adoption-cleanup.md, plugin-overview.md |
| S037 | specs/004-rubocop-ci/plan.md | feature-artifact | 2026-11-22 | 2026-11-22 | rubocop-pinned-gemfile-and-renovate.md, rubocop-adoption-cleanup.md |
| S038 | specs/005-javascript-unit-tests-ci/research.md | feature-artifact | 2026-11-23 | 2026-11-23 | vitest-javascript-unit-tests.md, run-javascript-unit-tests.md, review-javascript-internals.md, review-frontend-javascript.md, update-diff-view-partial.md |
| S039 | specs/005-javascript-unit-tests-ci/plan.md | feature-artifact | 2026-11-23 | 2026-11-23 | vitest-javascript-unit-tests.md, run-javascript-unit-tests.md, review-frontend-javascript.md |
| S040 | specs/006-javascript-static-analysis-ci/research.md | feature-artifact | 2026-11-23 | 2026-11-23 | eslint-javascript-static-analysis.md, run-javascript-lint.md, vitest-javascript-unit-tests.md, run-javascript-unit-tests.md |
| S041 | specs/006-javascript-static-analysis-ci/plan.md | feature-artifact | 2026-11-23 | 2026-11-23 | eslint-javascript-static-analysis.md, run-javascript-lint.md |
| S042 | eslint.config.js | file | 2026-11-23 | 2026-11-23 | eslint-javascript-static-analysis.md, run-javascript-lint.md |
| S043 | specs/007-jquery-to-plain-js/research.md | feature-artifact | 2026-11-23 | 2026-11-23 | replace-jquery-with-plain-javascript.md, review-view-data-attributes.md, review-dialog-component.md, review-javascript-internals.md, review-frontend-javascript.md, vitest-javascript-unit-tests.md, install-and-enable-plugin.md, plugin-overview.md, review-popup-view.md, eslint-javascript-static-analysis.md, review-new-form-view.md, review-entry-add-review-link.md |
| S044 | specs/007-jquery-to-plain-js/plan.md | feature-artifact | 2026-11-23 | 2026-11-23 | replace-jquery-with-plain-javascript.md, review-view-data-attributes.md, review-dialog-component.md, vitest-javascript-unit-tests.md |
| S045 | assets/javascripts/code_review_loader.js | file | 2026-11-23 | 2026-11-23 | review-view-data-attributes.md, review-ui-activation.md, review-attachment-page-view.md, review-index-page.md, review-javascript-loading-errors.md |
| S046 | docs/adr/0005-replace-jquery-with-plain-javascript.md | file | 2026-11-23 | 2026-11-23 | review-view-data-attributes.md, plugin-overview.md |
| S047 | test/javascript/ (Vitest test files and support/) | file | 2026-11-23 | 2026-11-23 | run-javascript-unit-tests.md |
| S048 | specs/008-e2e-ci/research.md | feature-artifact | 2026-11-23 | 2026-11-23 | run-e2e-in-ci.md, e2e-playwright-adoption.md, run-e2e-tests.md |
| S049 | specs/008-e2e-ci/plan.md | feature-artifact | 2026-11-23 | 2026-11-23 | run-e2e-in-ci.md, e2e-playwright-adoption.md |
| S050 | docs/adr/0006-run-e2e-tests-in-ci.md (with .github/workflows/build.yml, build-scripts/e2e.sh, test/e2e/README.md as revised after review) | file | 2026-11-23 | 2026-11-23 | run-e2e-in-ci.md, e2e-isolated-environment.md, vitest-javascript-unit-tests.md |
| S051 | build-scripts/e2e-summary.js | file | 2026-11-23 | 2026-11-23 | run-e2e-in-ci.md |
| S052 | specs/009-project-independent-review-url/research.md | feature-artifact | 2026-12-23 | 2026-12-23 | review-urls-by-id.md, permissions.md, code-review-controller-actions.md, review-popup-view.md, code-review-assignment-model.md, manual-assignment-flow.md, update-diff-view-partial.md, review-view-data-attributes.md, review-javascript-internals.md, replace-jquery-with-plain-javascript.md, issue-page-review-rows.md |
| S053 | specs/009-project-independent-review-url/plan.md | feature-artifact | 2026-12-23 | 2026-12-23 | review-urls-by-id.md, permissions.md, code-review-controller-actions.md, review-popup-view.md, plugin-overview.md, review-index-page.md, review-revision-page-view.md |
| S054 | test/e2e/support/seed.rb | file | 2026-12-23 | 2026-12-23 | run-e2e-tests.md |
| S055 | app/controllers/code_reviews_controller.rb | file | 2026-12-23 | 2026-12-23 | review-urls-by-id.md, review-popup-view.md, code-review-issue-delegation.md |
| S056 | app/models/code_review_assignment.rb | file | 2026-12-23 | 2026-12-23 | review-urls-by-id.md |
| S057 | specs/011-remove-obsolete-table-markup/research.md | feature-artifact | 2026-12-25 | 2026-12-25 | issue-page-review-rows.md |
| S058 | specs/011-remove-obsolete-table-markup/plan.md | feature-artifact | 2026-12-25 | 2026-12-25 | issue-page-review-rows.md |
| S059 | specs/012-check-review-visibility/research.md | feature-artifact | 2026-12-25 | 2026-12-25 | review-visibility.md, review-urls-by-id.md, review-popup-view.md, review-index-page.md, review-revision-page-view.md, manual-assignment-flow.md, code-review-creation-flow.md, review-statistics-helpers.md, code-review-issue-delegation.md |
| S060 | specs/012-check-review-visibility/plan.md | feature-artifact | 2026-12-25 | 2026-12-25 | review-visibility.md, permissions.md, code-review-controller-actions.md, update-diff-view-partial.md |
| S061 | docs/adr/0008-limit-reviews-to-visible-issues.md | file | 2026-12-25 | 2026-12-25 | review-visibility.md, review-urls-by-id.md, permissions.md, code-review-controller-actions.md, review-index-page.md, review-statistics-helpers.md, update-diff-view-partial.md, review-revision-page-view.md, code-review-creation-flow.md, code-review-issue-delegation.md, manual-assignment-flow.md, review-popup-view.md |
