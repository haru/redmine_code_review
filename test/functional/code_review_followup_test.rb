# frozen_string_literal: true

require File.expand_path(File.dirname(__FILE__) + "/../test_helper")

# A private source project with one change, and a member who may not view private tickets.
module CodeReviewFollowupSetup
  def setup_source
    User.current = nil
    @source = Project.find(1)
    @source.update!(is_public: false)
    @source.enable_module!(:repository)
    @source.enable_module!(:code_review)
    @change = create_change_in(@source, path: "/some/path.rb")
    @changeset = @change.changeset
    @visible = Issue.generate!(project: @source, subject: "Visible ticket")
    @hidden = Issue.generate!(project: @source, subject: "Hidden ticket", is_private: true)
  end

  def sign_in(permissions: CodeReviewAccessHelpers::REVIEW_PERMISSIONS)
    @user = member_of(1, permissions: permissions)
    @request.session[:user_id] = @user.id
  end

  def review_on(issue, attributes = {})
    FactoryBot.create(:code_review, { project: @source, issue: issue, change: @change, rev: @changeset.revision,
                                      file_path: "/some/path.rb" }.merge(attributes))
  end

  def diff_params(extra = {})
    { id: 1, repository_id: "access1", rev: @changeset.revision, path: "/some/path.rb", action_type: "diff" }.merge(extra)
  end

  def shown_review_ids
    JSON.parse(cr_marker(response.body, "diff-view")["data-cr-reviews"]).map { |r| r["id"] }
  end
end

class CodeReviewFollowupTest < ActionController::TestCase
  include CodeReviewAccessHelpers
  include CodeReviewFollowupSetup

  tests CodeReviewController

  setup do
    setup_source
    sign_in
  end

  test "diff view does not ask to open the popup of a hidden or unknown review" do
    [ review_on(@hidden).id, 999_999 ].each do |id|
      post :update_diff_view, params: diff_params(review_id: id)
      assert_response :success
      assert_nil cr_marker(response.body, "diff-view")["data-cr-popup-review-id"]
    end
  end

  test "diff view asks to open the popup of a visible review" do
    review = review_on(@visible)
    post :update_diff_view, params: diff_params(review_id: review.id)
    assert_equal review.id.to_s, cr_marker(response.body, "diff-view")["data-cr-popup-review-id"]
  end

  test "attachment view does not ask to open the popup of a hidden review" do
    attachment = FactoryBot.create(:attachment, container: Issue.generate!(project: @source))
    review = FactoryBot.create(:code_review, project: @source, issue: @hidden, attachment: attachment,
                                             action_type: "attachment")
    post :update_attachment_view, params: { id: 1, attachment_id: attachment.id, review_id: review.id }
    assert_nil cr_marker(response.body, "diff-view")["data-cr-popup-review-id"]
  end

  test "diff view without a path lists only visible reviews" do
    shown = review_on(@visible)
    review_on(@hidden)
    post :update_diff_view, params: diff_params.except(:path)
    assert_equal [ shown.id ], shown_review_ids
  end

  test "diff view offers no action on a changeset the user may not view" do
    sign_in(permissions: CodeReviewAccessHelpers::REVIEW_PERMISSIONS - %i[view_changesets])
    post :update_diff_view, params: diff_params
    assert_response :success
    assert_equal "true", cr_marker(response.body, "diff-view")["data-cr-readonly"]
    assert_select "#code-review-assign-link a", 0
  end

  test "diff view of an unknown revision is not found" do
    post :update_diff_view, params: diff_params(rev: "999999")
    assert_response :not_found
  end

  test "new review form for an unknown revision is not found" do
    get :new, params: diff_params(rev: "999999", change_id: @change.id)
    assert_response :not_found
  end

  test "review list of hidden reviews only looks empty" do
    CodeReview.where(project_id: 1).delete_all
    review_on(@hidden)
    get :index, params: { id: 1 }
    assert_equal 0, assigns(:review_count)
    assert_select "p.nodata"
    assert_select "#optionform", 0
  end

  test "review list hides the path and revision of code the user may not view" do
    review_on(@visible)
    sign_in(permissions: CodeReviewAccessHelpers::REVIEW_PERMISSIONS - %i[view_changesets])
    get :index, params: { id: 1 }
    assert_response :success
    assert_includes response.body, "Visible ticket"
    assert_not_includes response.body, "/some/path.rb"
  end

  test "review list survives a deleted attachment" do
    attachment = FactoryBot.create(:attachment, container: Issue.generate!(project: @source))
    FactoryBot.create(:code_review, project: @source, issue: @visible, attachment: attachment,
                                    action_type: "attachment")
    attachment.destroy!
    get :index, params: { id: 1 }
    assert_response :success
    assert_includes response.body, "Visible ticket"
  end

  test "progress of a revision counts visible reviews only" do
    closed = IssueStatus.where(is_closed: true).first
    review_on(@hidden)
    get :update_revisions_view, params: { id: 1, repository_id: "access1", changeset_ids: @changeset.identifier.to_s }
    assert_equal 0, @changeset.reload.completed_review_pourcent
    @visible.update_columns(status_id: closed.id)
    review_on(@visible)
    User.current = @user
    assert_equal 100, Changeset.find(@changeset.id).completed_review_pourcent
  end

  test "parent suggestion skips a hidden parent" do
    visible_parent = Issue.generate!(project: @source)
    [ @hidden, visible_parent ].each do |parent|
      @changeset.issues << Issue.generate!(project: @source, parent_issue_id: parent.id)
    end
    get :new, params: diff_params(change_id: @change.id)
    assert_equal visible_parent, assigns(:parent_candidate)
  end

  test "adding a review neither relates nor watches for tickets the user may not view" do
    CodeReviewProjectSetting.find_or_create(@source).update!(auto_relation: 1)
    @changeset.issues << @hidden
    author = User.generate!
    request_ticket = Issue.generate!(project: @source, author: author, is_private: true)
    request_ticket.update_columns(assigned_to_id: @user.id, project_id: 2)
    Project.find(2).update!(is_public: false)
    FactoryBot.create(:code_review_assignment, issue: request_ticket, change: @change)

    assert_difference "CodeReview.count" do
      assert_no_difference "IssueRelation.count" do
        post :new, params: { id: 1, action_type: "diff",
                             review: { line: 1, change_id: @change.id, subject: "s", comment: "c" } }
      end
    end
    # Not Watcher.count: Redmine itself may let the reviewer watch their own new ticket.
    assert_not_includes CodeReview.last.issue.watcher_user_ids, author.id
  end

  test "a relation that cannot be saved is explained in the form" do
    CodeReviewProjectSetting.find_or_create(@source).update!(auto_relation: 1)
    @changeset.issues << @visible
    assert_no_difference "CodeReview.count" do
      post :new, params: { id: 1, action_type: "diff",
                           review: { line: 1, change_id: @change.id, subject: "s", comment: "c",
                                     parent_id: @visible.id } }
    end
    assert_select "#errorExplanation"
  end
end

class CodeReviewsFollowupTest < ActionController::TestCase
  include CodeReviewAccessHelpers
  include CodeReviewFollowupSetup

  tests CodeReviewsController

  setup { setup_source }

  test "show does not redirect to code the user may not view" do
    review = review_on(@visible)
    sign_in(permissions: CodeReviewAccessHelpers::REVIEW_PERMISSIONS - %i[view_changesets])
    get :show, params: { id: review.id }
    assert_response :forbidden
  end

  test "show does not name an attachment the user may not view" do
    attachment = FactoryBot.create(:attachment, container: @hidden)
    review = FactoryBot.create(:code_review, project: @source, issue: @visible, attachment: attachment,
                                             action_type: "attachment")
    sign_in
    get :show, params: { id: review.id }
    assert_response :forbidden
    assert_not_includes response.location.to_s, attachment.filename
  end

  test "destroy does not report success when the ticket was not deleted" do
    review = review_on(@visible)
    sign_in
    Issue.any_instance.stubs(:destroy).returns(false)
    assert_raises(ActiveRecord::RecordNotDestroyed) { delete :destroy, params: { id: review.id } }
  end
end

class CodeReviewAssignmentsFollowupTest < ActionController::TestCase
  include CodeReviewAccessHelpers
  include CodeReviewFollowupSetup

  tests CodeReviewAssignmentsController

  setup do
    setup_source
    sign_in
  end

  test "show refuses an assignment whose ticket is hidden" do
    assignment = FactoryBot.create(:code_review_assignment, issue: @hidden, changeset: @changeset)
    get :show, params: { id: assignment.id }
    assert_response :forbidden
  end

  test "show does not name an attachment the user may not view" do
    attachment = FactoryBot.create(:attachment, container: @hidden)
    assignment = FactoryBot.create(:code_review_assignment, issue: @visible, attachment: attachment)
    get :show, params: { id: assignment.id }
    assert_response :forbidden
  end

  test "show redirects for a visible assignment" do
    assignment = FactoryBot.create(:code_review_assignment, issue: @visible, changeset: @changeset)
    get :show, params: { id: assignment.id }
    assert_response :redirect
  end
end

class CodeReviewIssuesFollowupTest < ActionController::TestCase
  include CodeReviewAccessHelpers
  include CodeReviewFollowupSetup

  tests IssuesController

  setup { setup_source }

  test "a review request needs assign_code_review in the project of the target" do
    sign_in(permissions: CodeReviewAccessHelpers::REVIEW_PERMISSIONS - %i[assign_code_review])
    assert_no_difference [ "Issue.count", "CodeReviewAssignment.count" ] do
      post :create, params: { project_id: 1, issue: { tracker_id: 1, subject: "request" },
                              code: { changeset_id: @changeset.id } }
    end
    assert_response :forbidden
  end

  test "ticket page does not name code the user may not view" do
    review_on(@visible)
    sign_in(permissions: CodeReviewAccessHelpers::REVIEW_PERMISSIONS - %i[view_changesets])
    get :show, params: { id: @visible.id }
    assert_response :success
    assert_not_includes response.body, "/some/path.rb"
  end
end

class CodeReviewRevisionPageTest < ActionController::TestCase
  include CodeReviewAccessHelpers
  include CodeReviewFollowupSetup

  tests RepositoriesController

  setup do
    setup_source
    sign_in
  end

  test "revision page names only visible tickets" do
    [ @visible, @hidden ].each do |issue|
      review_on(issue)
      FactoryBot.create(:code_review_assignment, issue: issue, changeset: @changeset)
    end
    get :revision, params: { id: 1, repository_id: "access1", rev: @changeset.revision }
    assert_response :success
    assert_select "#code_review_assignments a[href=?]", "/issues/#{@visible.id}"
    assert_select "#code_review_assignments a[href=?]", "/issues/#{@hidden.id}", 0
    assert_not_includes response.body, "Hidden ticket"
  end
end
