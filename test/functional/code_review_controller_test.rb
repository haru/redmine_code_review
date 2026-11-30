# Code Review plugin for Redmine
# Copyright (C) 2009-2022  Haruyuki Iida
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.
require File.expand_path(File.dirname(__FILE__) + "/../test_helper")

class CodeReviewControllerTest < ActionController::TestCase
  fixtures :code_reviews, :projects, :users, :repositories,
    :changesets, :changes, :members, :member_roles, :roles, :issues, :issue_statuses,
    :enumerations, :issue_categories, :trackers, :projects, :projects_trackers,
    :code_review_project_settings, :attachments, :code_review_assignments,
    :code_review_user_settings

  def setup
    @controller = CodeReviewController.new
    @request = ActionController::TestRequest.create(self.class.controller_class)
    @request.env["HTTP_REFERER"] = "/"
    enabled_module = EnabledModule.new
    enabled_module.project_id = 1
    enabled_module.name = "code_review"
    enabled_module.save
    enabled_module = EnabledModule.new
    enabled_module.project_id = 2
    enabled_module.name = "code_review"
    enabled_module.save

    User.current = nil
    roles = Role.all
    roles.each { |role|
      role.permissions << :view_code_review
      role.save
    }
  end

  context "index" do
    should "show review list" do
      @request.session[:user_id] = 1
      get :index, params: { id: 1 }
      assert_response :success
    end

    should "not show review list if module was not enabled." do
      @request.session[:user_id] = 1
      get :index, params: { id: 3 }
      assert_response :forbidden
    end

    should "show all review list if show_closed is true" do
      @request.session[:user_id] = 1
      get :index, params: { id: 1, show_closed: true }
      assert_response :success
    end
  end

  context "new" do
    should "create form when get mthod" do
      @request.session[:user_id] = 1
      get :new, params: { id: 1, action_type: "diff", rev: 5 }
      assert_response :success
      assert_template "_new_form"
    end

    should "use the tracker given in the dialog" do
      @request.session[:user_id] = 1
      get :new, params: { id: 1, action_type: "diff", rev: 5, issue: { tracker_id: 2 } }
      assert_response :success
      assert_equal(2, assigns(:review).issue.tracker_id)
    end

    should "create new review" do
      @request.session[:user_id] = 1
      count = CodeReview.all.length
      post :new, params: { id: 1, review: { line: 1, change_id: 1,
                                                comment: "aaa", subject: "bbb" }, action_type: "diff" }
      assert_response :success
      assert_template "_add_success"
      assert_equal(count + 1, CodeReview.all.length)

      get :new, params: { id: 1, action_type: "diff", rev: 5 }
      assert_response :success
      assert_template "_new_form"
    end

    should "new review has repository_id when action_type is diff and repository_id param is specified." do
      @request.session[:user_id] = 1
      count = CodeReview.all.length
      post :new, params: { id: 1, review: { line: 1,
                                                comment: "aaa", subject: "bbb" }, action_type: "diff", repository_id: 1 }
      assert_response :success
      assert_template "_add_success"
      assert_equal(count + 1, CodeReview.all.length)
      review = assigns(:review)
      assert_equal("1", review.repository_identifier)
    end

    should "create new review when changeset has related issue" do
      @request.session[:user_id] = 1
      project = Project.find(1)
      change = Change.find(3)
      changeset = change.changeset
      issue = Issue.generate!(project: project)
      changeset.issues << issue
      changeset.save
      count = CodeReview.all.length
      post :new, params: { id: 1, review: { line: 1, change_id: 3,
                                                comment: "aaa", subject: "bbb" }, action_type: "diff" }
      assert_response :success
      assert_template "_add_success"
      assert_equal(count + 1, CodeReview.all.length)

      settings = CodeReviewProjectSetting.all
      settings.each { |setting|
        setting.destroy
      }
      post :new, params: { id: 1, review: { line: 1, change_id: 1,
                                                comment: "aaa", subject: "bbb" }, action_type: "diff" }
      assert_response :ok
    end

    should "save safe_attributes" do
      @request.session[:user_id] = 1
      project = Project.find(1)
      change = Change.find(3)
      changeset = change.changeset
      issue = Issue.generate!(project: project)
      changeset.issues << issue
      changeset.save
      post :new, params: { id: 1, review: { line: 10, change_id: 3,
                                                comment: "aaa", subject: "bbb", parent_id: 1, status_id: 1 }, action_type: "diff" }
      assert_response :success
      assert_template "_add_success"

      review = assigns :review
      assert_equal(1, review.project_id)
      assert_equal(3, review.change_id)
      assert_equal("bbb", review.subject)
      assert_equal(1, review.parent_id)
      assert_equal("aaa", review.comment)
      assert_equal(1, review.status_id)
    end

    should "create review for attachment" do
      @request.session[:user_id] = 1
      project = Project.find(1)
      issue = Issue.generate!(project: project)
      attachment = create(:attachment, container: issue)
      count = CodeReview.all.length
      post :new, params: { id: 1, review: { line: 1, comment: "aaa",
                                                subject: "bbb", attachment_id: attachment.id }, action_type: "diff" }
      assert_response :success
      assert_template "_add_success"
      assert_equal(count + 1, CodeReview.all.length)
    end
  end

  def test_show
    @request.session[:user_id] = 1
    get :show, params: { id: 1, review_id: 9 }
    assert_response :found
    # assert_template '_show'
  end

  context "show" do
    should "be success with review_id" do
      @request.session[:user_id] = 1
      get :show, params: { id: 1, review_id: 9 }
      assert_response :found
      # assert_template '_show'
    end
    should "be success with assignment_id" do
      @request.session[:user_id] = 1
      get :show, params: { id: 1, assignment_id: 1 }
      assert_response :found
      # assert_template '_show'
    end
  end

  def test_destroy
    project = Project.find(1)
    Issue.generate!(project: project)
    review = FactoryBot.create(:code_review, project: project)
    count = CodeReview.all.length
    @request.session[:user_id] = 1
    get :destroy, params: { id: 1, review_id: review.id }
    assert_response :success
    assert_equal(count - 1, CodeReview.all.length)
  end

  context "assign" do
    should "build the request issue from the change" do
      @request.session[:user_id] = 1
      get :assign, params: { id: 1, change_id: 1 }
      assert_response :redirect
      assert_match(/issues\/new/, @response.location)
      assert_includes(CGI.unescape(@response.location), "code[change_id]=1")
    end
  end

  context "reply" do
    should "create reply for review" do
      @request.session[:user_id] = 1

      review = CodeReview.find(9)
      get :reply, params: { id: 1, review_id: 9,
                            reply: { comment: "aaa" }, issue: { lock_version: review.issue.lock_version } }
      assert_response :success
      assert_template "_show"
      assert_nil assigns(:error)
    end

    should "not create reply if anyone replied sametime" do
      @request.session[:user_id] = 1

      review = CodeReview.find(9)
      get :reply, params: { id: 1, review_id: 9,
                            reply: { comment: "aaa" }, issue: { lock_version: review.issue.lock_version + 1 } }
      assert_response :success
      assert_template "_show"
      assert_not_nil assigns(:error)
    end
  end

  def test_edit_form_cancel_hides_the_whole_edit_box
    @request.session[:user_id] = 1
    review = CodeReview.find(9)
    get :reply, params: { id: 1, review_id: 9,
                          reply: { comment: "aaa" }, issue: { lock_version: review.issue.lock_version } }
    assert_response :success
    # The box shown by the Update link is #update-form-<id>; hiding only the form inside it
    # would leave an empty frame behind.
    assert_select "div#update-form-9 button[data-cr-action=display][data-cr-hide='#update-form-9']", text: "Cancel"
  end

  def test_reply_lock_error
    @request.session[:user_id] = 1
    get :reply, params: { id: 1, review_id: 9,
                          reply: { comment: "aaa" }, issue: { lock_version: 1 } }
    assert_response :success
    assert_template "_show"
    assert assigns(:error)
  end

  #  def test_close
  #    @request.session[:user_id] = 1
  #    review_id = 9
  #    review = CodeReview.find(review_id)
  #    review.reopen
  #    review.save
  #    assert !review.is_closed?
  #    get :close, :id => 1, :review_id => review_id
  #    assert_response :success
  #    assert_template '_show'
  #    review = CodeReview.find(review_id)
  #    assert review.is_closed?
  #  end
  #
  #  def test_reopen
  #    @request.session[:user_id] = 1
  #    review = CodeReview.find(1)
  #    review.close
  #    review.save
  #    assert review.is_closed?
  #    get :reopen, :id => 1, :review_id => 1
  #    assert_response :success
  #    assert_template '_show'
  #    review = CodeReview.find(1)
  #    assert !review.is_closed?
  #  end

  def test_update
    @request.session[:user_id] = 1
    review_id = 9
    review = CodeReview.find(review_id)
    assert_equal("Unable to print recipes", review.comment)
    post :update, params: { id: 1, review_id: review_id,
                           review: { comment: "bbb", lock_version: review.lock_version },
                           issue: { lock_version: review.issue.lock_version } }
    assert_response :success
    review = CodeReview.find(review_id)
    assert_equal("bbb", review.comment)
  end

  def test_update_lock_error
    @request.session[:user_id] = 1
    review_id = 9
    review = CodeReview.find(review_id)
    review.save!
    assert_equal("Unable to print recipes", review.comment)
    post :update, params: { id: 1, review_id: review_id,
                           review: { comment: "bbb", lock_version: review.lock_version },
                           issue: { lock_version: 1 } }
    assert_not_nil assigns(:error)
    assert_response :success
    review = CodeReview.find(review_id)
    assert_equal("Unable to print recipes", review.comment)
  end

  def test_update_diff_view
    @request.session[:user_id] = 1
    review_id = 9
    review = CodeReview.find(review_id)
    assert_equal("Unable to print recipes", review.comment)
    post :update_diff_view, params: { id: 1, review_id: review_id, rev: 1, path: "/test/some/path/in/the/repo" }
    assert_response :success
  end

  def test_forward_to_revision
    @request.session[:user_id] = 1
    post :forward_to_revision, params: { id: 1, path: "/subversion_test/folder/helloworld.rb" }
    assert_response :redirect
    assert_match(%r{\Ahttp://test\.host/projects/[^/]+/repository/\d+/revisions/\d+/entry/+subversion_test/folder/helloworld\.rb\z}, response.location)
  end

  def test_update_attachment_view
    @request.session[:user_id] = 1
    review_id = 9
    review = CodeReview.find(review_id)
    assert_equal("Unable to print recipes", review.comment)
    post :update_attachment_view, params: { id: 1, attachment_id: 1 }
    assert_response :success
  end

  def test_preview
    @request.session[:user_id] = 1
    review = {}
    review[:comment] = "aaa"
    post :preview, params: { id: 1, review: review }
    assert_response :success
  end

  def test_assign
    @request.session[:user_id] = 1
    post :assign, params: { id: 1 }
    assert_response :redirect
  end

  context "update_revisions_view" do
    setup do
      @request.session[:user_id] = 1
    end

    should "succeed if changeset_ids is nil" do
      get :update_revisions_view, params: { id: 1 }
      assert_response :success
      assert_equal(0, assigns(:changesets).length)
    end

    should "succeed if changeset_ids is not nil" do
      get :update_revisions_view, params: { id: 1, changeset_ids: "1,2,3" }
      assert_response :success
      assert_equal(3, assigns(:changesets).length)
    end
  end

  context "show redirect targets" do
    setup do
      @request.session[:user_id] = 1
    end

    should "render the partial for xhr requests" do
      get :show, params: { id: 1, review_id: 9 }, xhr: true
      assert_response :success
      assert_template "_show"
    end

    should "pass rev_to and drop the path when diff_all is set" do
      review = create(:code_review, project: Project.find(1), rev: "5", rev_to: "6",
                                 file_path: "/aaa/bbb", diff_all: true, repository_id: 1)
      get :show, params: { id: 1, review_id: review.id }
      assert_response :redirect
      assert_match(/review_id=#{review.id}&rev_to=6\z/, response.location)
    end

    should "redirect to the attachment for an attachment review" do
      review = create(:code_review, project: Project.find(1), action_type: "attachment",
                                 attachment_id: 1, file_path: "/aaa/bbb")
      get :show, params: { id: 1, review_id: review.id }
      assert_response :redirect
      assert_match(%r{/attachments/1/#{Attachment.find(1).filename}\?review_id=#{review.id}\z}, response.location)
    end
  end

  context "new with related issues" do
    setup do
      @request.session[:user_id] = 1
    end

    should "relate the review to the assignment issues and add watchers" do
      project = Project.find(1)
      assignment_issue = Issue.generate!(project: project)
      assignment_issue.update_column(:assigned_to_id, 1)
      create(:code_review_assignment, issue: assignment_issue, change_id: 1, file_path: "/aaa/bbb")
      post :new, params: { id: 1, review: { line: 1, change_id: 1, comment: "aaa", subject: "bbb" }, action_type: "diff" }
      assert_response :success
      assert_template "_add_success"
      assert_includes assigns(:review).issue.relations.map { |r| r.other_issue(assigns(:review).issue).id }, assignment_issue.id
      assert_includes Watcher.where(watchable_type: "Issue", watchable_id: assigns(:review).issue.id).pluck(:user_id), assignment_issue.author_id
    end

    should "relate the review to the issue holding the attached file" do
      post :new, params: { id: 1, review: { line: 1, comment: "aaa", subject: "bbb" },
                           action_type: "attachment", attachment_id: 1 }
      assert_response :success
      assert_template "_add_success"
    end

    should "preselect the version of the changeset issue in the form" do
      version = Version.create!(project_id: 1, name: "cov-version", status: "open")
      issue = Issue.generate!(project: Project.find(1), fixed_version: version)
      change = Change.find(3)
      change.changeset.issues << issue
      get :new, params: { id: 1, change_id: 3, action_type: "diff", rev: 5 }
      assert_response :success
      assert_equal version.id, assigns(:default_version_id)
    end

    should "preselect the version of the assignment issue in the form" do
      version = Version.create!(project_id: 1, name: "cov-version", status: "open")
      issue = Issue.generate!(project: Project.find(1), fixed_version: version)
      issue.update_column(:assigned_to_id, 1)
      create(:code_review_assignment, issue: issue, change_id: 1, file_path: "/aaa/bbb")
      get :new, params: { id: 1, change_id: 1, action_type: "diff", rev: 5 }
      assert_response :success
      assert_equal version.id, assigns(:default_version_id)
    end
  end

  context "update_diff_view without path" do
    should "list the reviews of the revision" do
      @request.session[:user_id] = 1
      post :update_diff_view, params: { id: 1, rev: 1 }
      assert_response :success
    end
  end

  context "view markup (no inline scripts, values in data-cr-* attributes)" do
    setup do
      @request.session[:user_id] = 1
    end

    should "render update_revisions_view as a revisions-view marker with the counts per revision" do
      get :update_revisions_view, params: { id: 1, changeset_ids: "1,2,3" }
      assert_response :success
      assert_no_inline_script(response.body)
      marker = cr_marker(response.body, "revisions-view")
      assert_not_empty marker["data-cr-column-title"]
      counts = JSON.parse(marker["data-cr-review-counts"])
      assert_equal 3, counts.size
      counts.each_value do |count|
        assert_equal %w[open progress total], count.keys.sort
      end
    end

    should "render the review index with the toggle action instead of an onchange handler" do
      get :index, params: { id: 1 }
      assert_response :success
      assert_select "#code_review_list script", 0
      assert_select "#code_review_list [onchange]", 0
      assert_select "input#show_closed[data-cr-action=?][data-cr-url]", "toggle-closed"
    end

    should "render update_diff_view as a diff-view marker" do
      post :update_diff_view, params: { id: 1, rev: 1, path: "/a b/it's \"q\" 日本語.rb", action_type: "diff" }
      assert_response :success
      assert_no_inline_script(response.body)
      marker = cr_marker(response.body, "diff-view")
      assert_equal "/a b/it's \"q\" 日本語.rb", marker["data-cr-path"]
      assert_equal "diff", marker["data-cr-action-type"]
      assert_equal "false", marker["data-cr-readonly"]
      assert_equal "true", marker["data-cr-diff"]
      assert_kind_of Array, JSON.parse(marker["data-cr-reviews"])
      assert_match(%r{/code_review/new\z}, marker["data-cr-add-review-url"])
      assert_match(/<img/, marker["data-cr-add-image"])
    end

    should "mark a view without the diff action type as not a diff" do
      post :update_diff_view, params: { id: 1, rev: 1, path: "/a.rb", action_type: "entry" }
      assert_equal "false", cr_marker(response.body, "diff-view")["data-cr-diff"]
    end

    should "mark the view readonly for a user who may not add reviews" do
      @request.session[:user_id] = 2
      post :update_diff_view, params: { id: 1, rev: 1, path: "/a.rb", action_type: "diff" }
      assert_response :success
      assert_equal "true", cr_marker(response.body, "diff-view")["data-cr-readonly"]
    end

    should "pass the reviews of the file with id, line, file_count and closed" do
      review = create(:code_review, project: Project.find(1), rev: "1", file_path: "/test/some/path/in/the/repo",
                                    action_type: "diff", repository_id: 1)
      post :update_diff_view, params: { id: 1, review_id: review.id, rev: 1, path: "/test/some/path/in/the/repo" }
      reviews = JSON.parse(cr_marker(response.body, "diff-view")["data-cr-reviews"])
      assert_not_empty reviews
      reviews.each do |entry|
        assert_equal %w[closed file_count id line], entry.keys.sort
      end
    end

    should "render add_success as a review-added marker" do
      post :new, params: { id: 1, review: { line: 3, change_id: 1, comment: "aaa", subject: "bbb" }, action_type: "diff" }
      assert_template "_add_success"
      assert_no_inline_script(response.body)
      marker = cr_marker(response.body, "review-added")
      assert_match(/\A\d+\z/, marker["data-cr-review-id"])
      assert_equal "3", marker["data-cr-line"]
      assert_match(/\A\d+\z/, marker["data-cr-file-count"])
    end

    should "render the new form with actions instead of handlers" do
      get :new, params: { id: 1, action_type: "diff", rev: 5, path: "it's a path" }
      assert_no_inline_script(response.body)
      actions = cr_actions(response.body)
      assert_includes actions, "submit-review-form"
      assert_includes actions, "cancel-review-form"
      assert_equal "submit-review-form", Nokogiri::HTML.fragment(response.body).at_css("[data-cr-action='submit-review-form']")["data-cr-action"]
    end

    should "offer a tracker reload action when the tracker is chosen in the dialog" do
      CodeReviewProjectSetting.where(project_id: 1).update_all(tracker_in_review_dialog: true)
      get :new, params: { id: 1, action_type: "diff", rev: 5 }
      assert_no_inline_script(response.body)
      assert_includes cr_actions(response.body), "reload-review-form"
    end

    should "render show with actions instead of link_to_function" do
      get :show, params: { id: 1, review_id: 9 }, xhr: true
      assert_no_inline_script(response.body)
      actions = cr_actions(response.body)
      %w[display toggle apply-popup-form].each { |name| assert_includes actions, name }
    end

    should "render update_attachment_view as a diff-view marker" do
      post :update_attachment_view, params: { id: 1, attachment_id: 1 }
      assert_no_inline_script(response.body)
      assert_equal "1", cr_marker(response.body, "diff-view")["data-cr-attachment-id"]
    end
  end

  context "forgery protection" do
    setup do
      ActionController::Base.allow_forgery_protection = true
    end

    teardown do
      ActionController::Base.allow_forgery_protection = false
    end

    should "reject a POST without an authenticity token" do
      @request.session[:user_id] = 1
      assert_no_difference "CodeReview.count" do
        post :new, params: { id: 1, review: { line: 1, change_id: 1, comment: "csrf", subject: "csrf" } }
      end
      assert_response :unprocessable_content
    end
  end
end
