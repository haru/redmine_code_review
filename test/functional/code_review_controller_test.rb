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
    :code_review_user_settings, :enabled_modules

  include CodeReviewAccessHelpers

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
    should "list paths as they are, without interpreting their markup" do
      @request.session[:user_id] = 1
      project = Project.find(1)
      project.enable_module!(:code_review)
      create(:code_review, project: project, issue: Issue.generate!(project: project),
                             file_path: "/100%+<b>x</b>.md")
      get :index, params: { id: 1 }
      assert_response :success
      assert_select "td.path a", text: "/100%+<b>x</b>.md"
      assert_select "td.path b", 0
    end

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

  context "show (former URL)" do
    should "redirect to the review whatever project is named" do
      @request.session[:user_id] = 1
      [ 1, 2, "no-such-project" ].each do |project|
        get :show, params: { id: project, review_id: 9 }
        assert_redirected_to "/code_reviews/9"
      end
    end

    should "redirect a user without any permission and leave the check to the destination" do
      get :show, params: { id: 1, review_id: 9 }
      assert_redirected_to "/code_reviews/9"
    end

    should "redirect a POST as well" do
      post :show, params: { id: 1, review_id: 9 }
      assert_redirected_to "/code_reviews/9"
    end

    should "redirect to the assignment, which wins over a review" do
      get :show, params: { id: 1, assignment_id: 1, review_id: 9 }
      assert_redirected_to "/code_review_assignments/1"
    end

    should "answer 404 without any id" do
      get :show, params: { id: 1 }
      assert_response :not_found
    end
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
      assert_select "td.path a[href=?]", "/code_reviews/9"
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
      assert_nil marker["data-cr-show-review-url"]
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
        assert_equal %w[closed file_count id line url], entry.keys.sort
        assert_equal "/code_reviews/#{entry['id']}", entry["url"]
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
      assert_equal "/code_reviews/#{marker['data-cr-review-id']}", marker["data-cr-review-url"]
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

    should "tie a new assignment to the changeset when the file has no change" do
      post :update_diff_view, params: { id: 1, rev: 1, action_type: "diff" }
      link = Nokogiri::HTML.fragment(response.body).at_css("#code-review-assign-link a.icon-add")
      assert_match(/changeset_id=\d+/, link["href"])
    end

    should "tie a new assignment to the change only when the file has one" do
      change = Change.find(1)
      post :update_diff_view, params: { id: 1, rev: change.changeset.revision, path: change.path, action_type: "diff" }
      link = Nokogiri::HTML.fragment(response.body).at_css("#code-review-assign-link a.icon-add")
      assert_match(/change_id=\d+/, link["href"])
      assert_no_match(/changeset_id=\d+/, link["href"])
    end

    should "render update_attachment_view as a diff-view marker" do
      post :update_attachment_view, params: { id: 1, attachment_id: 1 }
      assert_no_inline_script(response.body)
      assert_equal "1", cr_marker(response.body, "diff-view")["data-cr-attachment-id"]
    end
  end

  # Project 1 (A) is private and holds the targets; project 2 (B) is where the requests are made.
  context "targets of another project" do
    setup do
      @source = Project.find(1)
      @source.update!(is_public: false)
      @here = Project.find(2)
      @here.enable_module!(:repository)
      @own_change = create_change_in(@here, comments: "Own comment", path: "/own/path.rb")
      Change.find(1).update_columns(path: "/secret/path.rb")
      Changeset.find(100).update_columns(comments: "Secret comment")
      Attachment.find(1).update_columns(filename: "secret.diff")
      issue = Issue.generate!(project: @source, subject: "Secret subject")
      create(:code_review_assignment, issue: issue, attachment_id: 1)
    end

    { "a member of this project only" => [ 2 ], "a member of both projects" => [ 1, 2 ] }.each do |who, ids|
      should "be refused to #{who}" do
        @request.session[:user_id] = member_of(*ids).id
        assert_no_difference [ "Issue.count", "CodeReview.count", "CodeReviewAssignment.count" ] do
          foreign_requests(change: 1, changeset: 100, attachment: 1).each do |label, request|
            request.call
            assert_refused_target(label)
          end
        end
      end
    end

    should "answer as for ids that do not exist" do
      @request.session[:user_id] = member_of(2).id
      existing = foreign_requests(change: 1, changeset: 100, attachment: 1)
      missing = foreign_requests(change: 999_999, changeset: 999_999, attachment: 999_999)
      existing.each do |label, request|
        request.call
        expected = [ response.status, content_of(response) ]
        missing.fetch(label).call
        assert_equal expected, [ response.status, content_of(response) ], label
      end
    end

    should "send an anonymous visitor to the login page, or answer 401 to xhr" do
      @here.update!(is_public: true)
      Role.anonymous.add_permission!(*CodeReviewAccessHelpers::REVIEW_PERMISSIONS)
      get :assign, params: { id: 2, changeset_id: 100 }
      assert_response :redirect
      assert_match %r{/login\?back_url=}, response.location
      get :new, params: { id: 2, change_id: 1, action_type: "diff" }, xhr: true
      assert_response :unauthorized
    end

    should "leave the targets of this project usable" do
      @request.session[:user_id] = member_of(2).id
      attachment = create(:attachment, container: Issue.generate!(project: @here))
      get :assign, params: { id: 2, change_id: @own_change.id }
      assert_response :redirect
      get :assign, params: { id: 2, changeset_id: @own_change.changeset_id }
      assert_response :redirect
      get :new, params: { id: 2, change_id: @own_change.id, action_type: "diff" }
      assert_response :success
      get :update_attachment_view, params: { id: 2, attachment_id: attachment.id }
      assert_response :success
      assert_difference "CodeReview.count" do
        post :new, params: { id: 2, action_type: "diff",
                             review: { line: 1, change_id: @own_change.id, subject: "own", comment: "own" } }
      end
    end
  end

  context "tickets the user may not view" do
    setup do
      @source = Project.find(1)
      @source.update!(is_public: false)
      @source.enable_module!(:repository)
      @user = member_of(1)
      @request.session[:user_id] = @user.id
      @change = create_change_in(@source, path: "/some/path.rb")
      @changeset = @change.changeset
      @visible = Issue.generate!(project: @source, subject: "Visible ticket")
      @hidden = Issue.generate!(project: @source, subject: "Hidden ticket", is_private: true)
    end

    should "leave them out of the review list and its count, in every sort order" do
      shown = review_on(@visible)
      get :index, params: { id: 1 }
      count = assigns(:review_count)
      review_on(@hidden)
      %w[issues.id issues.status_id issues.subject path updated_at user_id changesets.committer changesets.revision].each do |column|
        get :index, params: { id: 1, sort: column }
        assert_response :success, column
        assert_equal count, assigns(:review_count), column
        assert_select "td.path a[href=?]", "/code_reviews/#{shown.id}"
        assert_not_includes response.body, "Hidden ticket", column
      end
    end

    should "leave them out of the diff view" do
      shown = review_on(@visible)
      review_on(@hidden)
      [ @visible, @hidden ].each { |issue| create(:code_review_assignment, issue: issue, change_id: @change.id) }
      post :update_diff_view, params: { id: 1, repository_id: "access1", rev: @changeset.revision,
                                        path: "/some/path.rb", action_type: "diff" }
      assert_diff_view_shows(shown)
    end

    should "leave them out of the attachment view" do
      attachment = create(:attachment, container: Issue.generate!(project: @source))
      reviews = [ @visible, @hidden ].map do |issue|
        create(:code_review_assignment, issue: issue, attachment_id: attachment.id)
        create(:code_review, project: @source, issue: issue, attachment: attachment, action_type: "attachment")
      end
      post :update_attachment_view, params: { id: 1, attachment_id: attachment.id }
      assert_diff_view_shows(reviews.first)
    end

    should "not count them in the progress of a revision" do
      review_on(@visible)
      review_on(@hidden)
      create(:code_review_assignment, issue: @hidden, changeset_id: @changeset.id)
      counts = revision_counts(@changeset)
      assert_equal [ 1, 1 ], counts.values_at("total", "open")
      assert_includes counts["progress"], "0/1"
    end

    should "show a revision with hidden tickets only like a revision without any" do
      empty = create(:changeset, repository: @changeset.repository)
      expected = revision_counts(empty)
      review_on(@hidden)
      create(:code_review_assignment, issue: @hidden, changeset_id: @changeset.id)
      actual = revision_counts(@changeset)
      actual["progress"] = actual["progress"].gsub("changeset_id=#{@changeset.id}", "changeset_id=#{empty.id}")
                                             .gsub("rev=#{@changeset.revision}", "rev=#{empty.revision}")
      assert_equal expected, actual
    end

    should "not suggest a hidden parent issue" do
      child = Issue.generate!(project: @source, parent_issue_id: @hidden.id)
      @changeset.issues << child
      get :new, params: { id: 1, repository_id: "access1", rev: @changeset.revision, action_type: "diff" }
      assert_response :success
      assert_nil assigns(:parent_candidate)
      assert_not_includes response.body, "Hidden ticket"
    end

    should "not preselect the version of a hidden ticket" do
      version = Version.create!(project_id: 1, name: "hidden-version", status: "open")
      @hidden.update_columns(fixed_version_id: version.id)
      @changeset.issues << @hidden
      elsewhere = Issue.generate!(project: Project.find(2))
      elsewhere.update_columns(assigned_to_id: @user.id, fixed_version_id: version.id)
      create(:code_review_assignment, issue: elsewhere, change_id: @change.id)
      Project.find(2).update!(is_public: false)
      get :new, params: { id: 1, repository_id: "access1", change_id: @change.id, rev: @changeset.revision,
                          action_type: "diff" }
      assert_response :success
      assert_nil assigns(:default_version_id)
    end

    should "answer a hidden parent like an unknown one and change nothing" do
      pages = [ @hidden.id, 999_999 ].map do |parent_id|
        assert_no_difference [ "Issue.count", "CodeReview.count", "IssueRelation.count" ] do
          assert_no_changes -> { Issue.find(@hidden.id).attributes } do
            post_review_with_parent(parent_id)
          end
        end
        assert_response :success
        assert_template "_new_form"
        assert_select "input#review_parent_id[value=?]", parent_id.to_s
        page = Nokogiri::HTML.fragment(response.body)
        page.at_css("#review_parent_id").remove_attribute("value")
        page.at_css("#review_form").remove_attribute("name") # random on every rendering
        page.to_html
      end
      assert_equal pages.last, pages.first
    end

    should "accept a visible parent issue" do
      assert_difference "CodeReview.count" do
        post_review_with_parent(@visible.id)
      end
      assert_equal @visible.id, assigns(:review).issue.reload.parent_id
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

  private

  def review_on(issue)
    create(:code_review, project: @source, issue: issue, change: @change,
                         rev: @changeset.revision, file_path: "/some/path.rb")
  end

  def assert_diff_view_shows(review)
    assert_response :success
    reviews = JSON.parse(cr_marker(response.body, "diff-view")["data-cr-reviews"])
    assert_equal([ review.id ], reviews.map { |r| r["id"] })
    links = Nokogiri::HTML.fragment(response.body).at_css("#code-review-assign-link").to_html
    assert_includes links, "/issues/#{@visible.id}"
    assert_not_includes links, "/issues/#{@hidden.id}"
    assert_not_includes response.body, "Hidden ticket"
  end

  def revision_counts(changeset)
    get :update_revisions_view, params: { id: 1, repository_id: "access1", changeset_ids: changeset.identifier.to_s }
    assert_response :success
    counts = cr_marker(response.body, "revisions-view")["data-cr-review-counts"]
    JSON.parse(counts).fetch(changeset.identifier.to_s)
  end

  def post_review_with_parent(parent_id)
    post :new, params: { id: 1, action_type: "diff",
                         review: { line: 1, change_id: @change.id, subject: "s", comment: "c", parent_id: parent_id } }
  end

  # Every request on project 2 that names a change, a changeset or an attachment.
  def foreign_requests(change:, changeset:, attachment:)
    review = { line: 1, subject: "forged", comment: "forged" }
    {
      "assign change" => -> { get :assign, params: { id: 2, change_id: change } },
      "assign changeset" => -> { get :assign, params: { id: 2, changeset_id: changeset } },
      "assign attachment" => -> { get :assign, params: { id: 2, attachment_id: attachment } },
      "new form change" => -> { get :new, params: { id: 2, change_id: change, action_type: "diff" } },
      "new form review change" => -> { get :new, params: { id: 2, review: { change_id: change } } },
      "new form changeset" => -> { get :new, params: { id: 2, changeset_id: changeset } },
      "new form attachment" => -> { get :new, params: { id: 2, attachment_id: attachment, action_type: "attachment" } },
      "create with change" => -> { post :new, params: { id: 2, review: review.merge(change_id: change) } },
      "create with top change" => -> { post :new, params: { id: 2, change_id: change, review: review } },
      "create with attachment" => -> { post :new, params: { id: 2, attachment_id: attachment, review: review } },
      "attachment view" => -> { get :update_attachment_view, params: { id: 2, attachment_id: attachment } }
    }
  end

  # The page header lists the projects of the signed-in user, so only the content is compared.
  def content_of(response)
    Nokogiri::HTML(response.body).css("#content").to_html
  end

  def assert_refused_target(label)
    assert_response :forbidden, label
    [ "Secret comment", "/secret/path.rb", "secret.diff", "Secret subject" ].each do |text|
      assert_not_includes response.body, text, label
    end
  end
end
