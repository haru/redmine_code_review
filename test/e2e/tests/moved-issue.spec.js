const { test, expect } = require('../support/fixtures');
const { seed, changesetDiffUrl, login, createReview, openReview } = require('../support/helpers');

// The project the tickets are moved to (see support/seed.rb). It has no repository, so a
// link that took the project from the ticket could not show the reviewed code.
const DESTINATION = 'E2E Private';

async function moveIssue(page, issueId) {
  await page.goto(`/issues/${issueId}/edit`);
  // Choosing a project reloads the form for that project.
  await Promise.all([
    page.waitForResponse((r) => new URL(r.url()).pathname.endsWith('/edit.js')),
    page.locator('#issue_project_id').selectOption({ label: DESTINATION }),
  ]);
  await page.locator('#issue-form input[type="submit"][name="commit"]').click();
  await expect(page).toHaveURL(new RegExp(`/issues/${issueId}$`));
  await expect(page.locator('#header h1')).toContainText(DESTINATION);
}

test('opens the reviewed code from a review ticket moved to another project', async ({ page }) => {
  const subject = 'E2E moved review';
  await login(page);
  const { id } = await createReview(page, subject);
  await openReview(page, id);
  const href = await page.locator(`#show_review_${id} h2 a`).first().getAttribute('href');
  const issueId = href.match(/\/issues\/(\d+)/)[1];
  const link = page.locator(`div.issue.details a[href="/code_reviews/${id}"]`);
  await page.goto(`/issues/${issueId}`);
  const label = (await link.textContent()).trim();
  expect(label).not.toContain(`${seed.project}:`);

  // The URL stays the same; only the label names the project of the code.
  await moveIssue(page, issueId);
  await expect(link).toHaveText(`${seed.project}:${label}`);
  await link.click();

  await expect(page).toHaveURL(new RegExp(
    `/projects/${seed.project}/repository/${seed.repository}/.*review_id=${id}`));
  await expect(page.locator(`#show_review_${id}`)).toContainText(subject);
});

test('opens the assigned revision from an assignment ticket moved to another project', async ({ page }) => {
  const revision = seed.parentSuggestion.revision;
  await login(page);
  await page.goto(`/projects/${seed.project}/repository/${seed.repository}/revisions/${revision}`);
  await page.locator('#code_review_assignments a.icon-add').click();
  await page.fill('#issue_subject', 'E2E moved assignment');
  await page.getByRole('button', { name: 'Create', exact: true }).click();
  await expect(page).toHaveURL(/\/issues\/\d+$/);
  const issueId = new URL(page.url()).pathname.split('/').pop();
  await moveIssue(page, issueId);

  await page.locator('div.issue.details a[href^="/code_review_assignments/"]').click();

  await expect(page).toHaveURL(new RegExp(
    `/projects/${seed.project}/repository/${seed.repository}/revisions/${revision}$`));
});

// Such an assignment has no changed file of its own, so only its changeset ties it to the
// repository.
test('keeps an assignment made on a whole changeset diff pointing at its source', async ({ page }) => {
  await login(page);
  await page.goto(changesetDiffUrl());
  await page.waitForLoadState('networkidle');
  await page.locator('#code-review-assign-link a.icon-add').click();
  await page.fill('#issue_subject', 'E2E moved whole diff assignment');
  await page.getByRole('button', { name: 'Create', exact: true }).click();
  await expect(page).toHaveURL(/\/issues\/\d+$/);
  const issueId = new URL(page.url()).pathname.split('/').pop();
  await moveIssue(page, issueId);

  const [response] = await Promise.all([
    page.waitForResponse((r) => r.request().isNavigationRequest() && r.status() === 200),
    page.locator('div.issue.details a[href^="/code_review_assignments/"]').click(),
  ]);

  expect(new URL(response.url()).pathname).toContain(
    `/projects/${seed.project}/repository/${seed.repository}/`);
  expect(response.url()).toContain(seed.revision);
});
