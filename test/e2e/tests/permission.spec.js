const { test, expect } = require('../support/fixtures');
const { seed, fileDiffUrl, login, createReview, openReview, resetCodeReviewSettings, reviewIssueId, editIssue } = require('../support/helpers');

test('a view-only member sees reviews but cannot add one', async ({ page }) => {
  await login(page);
  const { id } = await createReview(page, 'E2E review for viewer');
  await page.context().clearCookies();

  await login(page, 'viewer');
  await page.goto(fileDiffUrl());
  await expect(page.locator(`#review_${id} img`)).toBeVisible();
  await expect(page.locator('img[id^="add_revew_img_"]')).toHaveCount(0);

  // Hiding the icon is not authorization: the server must reject a direct create request.
  // (The test environment disables CSRF protection, so no token is needed.)
  const reviewIcons = page.locator('[id^="review_"] img');
  const before = await reviewIcons.count();
  const response = await page.request.post(`/projects/${seed.project}/code_review/new`, {
    form: { 'review[subject]': 'forged by viewer', 'review[line]': '1', 'review[file_path]': seed.path },
  });
  expect(response.status()).toBe(403);
  await page.goto(fileDiffUrl());
  await page.waitForLoadState('networkidle');
  await expect(reviewIcons).toHaveCount(before);
});

// Logs out (drops the session cookie) and logs in as `who`.
async function switchUser(page, who) {
  await page.context().clearCookies();
  await login(page, who);
}

test('a view-only member gets no reply, edit or delete controls in the review popup', async ({ page }) => {
  await login(page);
  const { id } = await createReview(page, 'E2E permission popup');
  await switchUser(page, 'viewer');

  await page.goto(fileDiffUrl());
  await page.waitForLoadState('networkidle');
  await openReview(page, id);
  const popup = page.locator(`#show_review_${id}`);
  await expect(popup).toContainText('E2E permission popup');
  await expect(popup.getByRole('link', { name: 'Reply' })).toHaveCount(0);
  await expect(popup.getByRole('link', { name: 'Update' })).toHaveCount(0);
  await expect(popup.getByRole('link', { name: 'Delete' })).toHaveCount(0);
  await expect(page.locator(`#reply_${id}`)).toHaveCount(0);
  // The edit box is rendered but stays hidden: no control reveals it.
  await expect(page.locator(`#update-form-${id}`)).toBeHidden();
});

test('a view-only member is refused direct reply, update, destroy, assign and settings requests', async ({ page }) => {
  await login(page);
  await resetCodeReviewSettings(page);
  const { id } = await createReview(page, 'E2E permission direct');
  await switchUser(page, 'viewer');

  const forged = async (url, form) => {
    const response = await page.request.post(url, { form, maxRedirects: 0 });
    expect(response.status(), `${url} as a view-only member`).toBe(403);
  };
  await forged(`/code_reviews/${id}/reply`, { 'reply[comment]': 'forged reply', 'issue[lock_version]': '0' });
  await forged(`/code_reviews/${id}`, { _method: 'patch', 'review[subject]': 'forged subject', 'issue[lock_version]': '0' });
  await forged(`/code_reviews/${id}`, { _method: 'delete' });
  await forged(`/projects/${seed.project}/code_review/assign`, { rev: seed.revision, changeset_id: '1' });
  await forged(`/projects/${seed.settingsProject}/code_review_settings/update`, {
    'setting[tracker_in_review_dialog]': '1', 'setting[hide_code_review_tab]': '1',
  });

  // The review is unchanged and still visible to the view-only member.
  await page.goto(fileDiffUrl());
  await page.waitForLoadState('networkidle');
  await openReview(page, id);
  const popup = page.locator(`#show_review_${id}`);
  await expect(popup).toContainText('E2E permission direct');
  await expect(popup).not.toContainText('forged');

  // The settings are unchanged.
  await switchUser(page, 'user');
  await page.goto(`/projects/${seed.settingsProject}/settings/code_review`);
  await expect(page.locator('#setting_tracker_in_review_dialog')).not.toBeChecked();
  await expect(page.locator('#setting_hide_code_review_tab')).not.toBeChecked();
});

test('review permissions of another project do not open or change a review', async ({ page }) => {
  await login(page);
  const { id } = await createReview(page, 'E2E permission other project');
  await switchUser(page, 'other');

  const show = await page.request.get(`/code_reviews/${id}`, { maxRedirects: 0 });
  expect(show.status()).toBe(403);
  // Naming the user's own project in the former URL does not change the answer.
  const former = await page.request.get(`/projects/${seed.privateProject}/code_review/show?review_id=${id}`);
  expect(former.status()).toBe(403);
  for (const method of ['patch', 'delete']) {
    const response = await page.request.post(`/code_reviews/${id}`, {
      form: { _method: method, 'review[subject]': 'forged', 'issue[lock_version]': '0' }, maxRedirects: 0,
    });
    expect(response.status(), method).toBe(403);
  }

  await switchUser(page, 'user');
  await page.goto(fileDiffUrl());
  await page.waitForLoadState('networkidle');
  await openReview(page, id);
  await expect(page.locator(`#show_review_${id}`)).toContainText('E2E permission other project');
});

test('an anonymous visitor is sent to the login page for a private project', async ({ page }) => {
  await page.goto(`/projects/${seed.privateProject}/code_review/index`);
  await expect(page).toHaveURL(/\/login\?back_url=/);
  await expect(page.locator('#login-form')).toBeVisible();
});

test('a signed-in non-member is forbidden from a private project', async ({ page }) => {
  await login(page, 'outsider');
  const response = await page.goto(`/projects/${seed.privateProject}/code_review/index`);
  expect(response.status()).toBe(403);
});

test('a view-only member cannot open the project settings that hold the code review tab', async ({ page }) => {
  await login(page, 'viewer');
  const response = await page.goto(`/projects/${seed.settingsProject}/settings/code_review`);
  expect(response.status()).toBe(403);

  await switchUser(page, 'user');
  await page.goto(`/projects/${seed.settingsProject}/settings/code_review`);
  await expect(page.locator('#tab-code_review')).toBeVisible();
});

test('a review of a private ticket is hidden from a member who may not view it', async ({ page }) => {
  await login(page);
  const { id } = await createReview(page, 'E2E permission private ticket');
  await editIssue(page, await reviewIssueId(page, id), (p) => p.locator('#issue_is_private').check());
  const open = await createReview(page, 'E2E permission open ticket');
  await switchUser(page, 'viewer');

  // The address of the hidden review's popup, as another user would share it.
  await page.goto(fileDiffUrl(`review_id=${id}`));
  await page.waitForLoadState('networkidle');
  await expect(page.locator(`#review_${open.id}`)).toHaveCount(1);
  await expect(page.locator(`#review_${id}`)).toHaveCount(0);
  await page.goto(`/projects/${seed.project}/code_review/index`);
  await expect(page.locator(`a[href="/code_reviews/${id}"]`)).toHaveCount(0);
  await expect(page.locator('#content')).not.toContainText('E2E permission private ticket');
  const show = await page.request.get(`/code_reviews/${id}`, { maxRedirects: 0 });
  expect(show.status()).toBe(403);
});

test('a private note is not shown in the review popup to a member who may not view it', async ({ page }) => {
  await login(page);
  const { id } = await createReview(page, 'E2E permission private note');
  const issueId = await reviewIssueId(page, id);
  await editIssue(page, issueId, (p) => p.fill('#issue_notes', 'E2E public note'));
  await editIssue(page, issueId, async (p) => {
    await p.fill('#issue_notes', 'E2E private note');
    await p.locator('#issue_private_notes').check();
  });
  await switchUser(page, 'viewer');

  await page.goto(fileDiffUrl());
  await page.waitForLoadState('networkidle');
  await openReview(page, id);
  const popup = page.locator(`#show_review_${id}`);
  await expect(popup).toContainText('E2E public note');
  await expect(popup).not.toContainText('E2E private note');
});
