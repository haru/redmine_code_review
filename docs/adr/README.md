# Architecture Decision Records

Index of ADRs for `redmine_code_review`. This log is append-only: once an ADR is added, its content is never edited or deleted. A decision that changes later gets a new ADR that supersedes the old one; link the two together.

File naming: `NNNN-short-title.md`, numbered sequentially (e.g. `0001-example-decision.md`).

## Index

- [0001 Adopt Playwright for end-to-end tests](0001-adopt-playwright-for-e2e-tests.md) — Accepted, 2026-11-22 (superseded in part by 0006)
- [0002 Pin RuboCop with a dedicated Gemfile and update it with Renovate](0002-pin-rubocop-with-dedicated-gemfile-and-renovate.md) — Accepted, 2026-11-22
- [0003 Adopt Vitest for JavaScript unit tests](0003-adopt-vitest-for-javascript-unit-tests.md) — Accepted, 2026-11-22 (superseded in part by 0005)
- [0004 Adopt ESLint for JavaScript static analysis](0004-adopt-eslint-for-javascript-static-analysis.md) — Accepted, 2026-11-23
- [0005 Replace jQuery with plain JavaScript](0005-replace-jquery-with-plain-javascript.md) — Accepted, 2026-11-23
- [0006 Run the E2E suite in CI inside the build job](0006-run-e2e-tests-in-ci.md) — Accepted, 2026-11-23
- [0007 Identify reviews by their id, without a project in the URL](0007-identify-reviews-by-id-without-project.md) — Accepted, 2026-12-23 (superseded in part by 0008)
- [0008 Limit reviews to the tickets the user may view](0008-limit-reviews-to-visible-issues.md) — Accepted, 2026-12-25
