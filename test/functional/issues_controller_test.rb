# Code Review plugin for Redmine
# Copyright (C) 2009-2018  Haruyuki Iida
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
require "issues_controller"

# Re-raise errors caught by the controller.
class IssuesController; def rescue_action(e) raise e end; end

class IssuesControllerTest < ActionController::TestCase
  fixtures :projects,
           :users,
           :roles,
           :members,
           :member_roles,
           :issues,
           :issue_statuses,
           :versions,
           :trackers,
           :projects_trackers,
           :issue_categories,
           :enabled_modules,
           :enumerations,
           :attachments,
           :workflows,
           :custom_fields,
           :custom_values,
           :custom_fields_trackers,
           :time_entries,
           :journals,
           :journal_details,
           :code_reviews,
           :code_review_assignments,
           :code_review_user_settings,
           :changes,
           :changesets,
           :repositories

  include CodeReviewAccessHelpers

  def setup
    @controller = IssuesController.new
    @request = ActionController::TestRequest.create(self.class.controller_class)
    User.current = nil
    enabled_module = EnabledModule.new
    enabled_module.project_id = 1
    enabled_module.name = "code_review"
    enabled_module.save
    enabled_module = EnabledModule.new
    enabled_module.project_id = 2
    enabled_module.name = "code_review"
    enabled_module.save
    roles = Role.all
    roles.each { |role|
      role.permissions << :view_code_review
      role.save
    }
  end

  def test_show
    @request.session[:user_id] = 1
    project = Project.find(1)
    issue = Issue.generate!(project: project)
    get :show, params: { id: issue.id }
    assert_select "div.attributes > div.attribute", 0

    assignment = create(:code_review_assignment, issue: issue, rev: "aaa", file_path: nil, change_id: 1)
    get :show, params: { id: assignment.issue.id }

    issue = Issue.generate!(project: Project.find(1))
    assignment = create(:code_review_assignment, issue: issue, rev: "aaa", file_path: "/aaa/bbb")
    get :show, params: { id: assignment.issue.id }

    review = create(:code_review, project: project)
    get :show, params: { id: review.issue.id }
  end

  def test_new
    @request.session[:user_id] = 1
    get :new, params: { project_id: 1 }
    assert_response :success
    get :new, params: { project_id: 1, code: { rev: 1, rev_to: 2, path: "/aaa/bbb", action_type: "diff" } }
    assert_response :success
    post :new, params: { project_id: 1,
                        issue: { tracker_id: 1, status_id: 1, subject: "hoge" },
                        code: { rev: 1, rev_to: 2, path: "/aaa/bbb", action_type: "diff" } }

    # TODO: 0.9.xのサポート終了時に以下を有効にする。
    # assert_response :SUCESS
  end

  context "review rows of an issue with both a review and an assignment" do
    should "be rendered as separate attributes like the core ones" do
      @request.session[:user_id] = 1
      project = Project.find(1)
      issue = Issue.generate!(project: project)
      review = create(:code_review, project: project, issue: issue)
      assignment = create(:code_review_assignment, issue: issue, rev: "aaa", file_path: "/aaa/bbb")

      get :show, params: { id: issue.id }

      assert_response :success
      { "/code_reviews/#{review.id}" => I18n.t(:code_review),
        "/code_review_assignments/#{assignment.id}" => I18n.t(:review_assigned_for) }.each do |path, name|
        assert_select "div.attributes > div.attribute:has(> div.value a[href=?])", path, 1 do
          assert_select "> div.label", text: "#{name}:", count: 1
          assert_select "> div.value", 1
        end
      end
      # Direct children only: core renders the "% Done" progress bar as a table.
      assert_select "div.attributes > tr", 0
    end
  end

  context "links of a review issue" do
    setup do
      @request.session[:user_id] = 1
      @project = Project.find(1)
      @changeset = create(:changeset, repository: @project.repository, revision: "4711")
    end

    should "address a moved review by its own id" do
      review = create(:code_review, project: @project, issue: Issue.generate!(project: @project),
                                               rev: "4711", file_path: "/aaa/bbb")
      move_to_other_project(review.issue)
      get :show, params: { id: review.issue.id }
      assert_select "a[href=?]", "/code_reviews/#{review.id}"
      assert_select "a[href*=?]", "code_review/show", 0
    end

    should "address moved assignments by their own id" do
      attachment = create(:attachment, container: Issue.generate!(project: @project))
      [ { changeset: @changeset, file_path: "/aaa/bbb", action_type: "diff" },
        { changeset: @changeset },
        { attachment: attachment } ].each do |attributes|
        assignment = create(:code_review_assignment,
                                       { issue: Issue.generate!(project: @project) }.merge(attributes))
        move_to_other_project(assignment.issue)
        get :show, params: { id: assignment.issue.id }
        assert_select "a[href=?]", "/code_review_assignments/#{assignment.id}"
      end
    end
  end

  context "review rows of a ticket moved out of the review project" do
    setup do
      @project = Project.find(1)
      @project.update!(is_public: false)
      @review = create(:code_review, project: @project, issue: Issue.generate!(project: @project),
                                                rev: "4711", file_path: "/secret/path.rb")
      @assignment = create(:code_review_assignment, issue: Issue.generate!(project: @project),
                                      rev: "4711", file_path: "/secret/path.rb", action_type: "diff",
                                      changeset: create(:changeset, repository: @project.repository))
      move_to_other_project(@review.issue)
      move_to_other_project(@assignment.issue)
    end

    should "be hidden from a user who may not view reviews of that project" do
      user = User.generate!
      User.add_to_project(user, Project.find(2), Role.generate!(permissions: %i[view_issues view_code_review]))
      @request.session[:user_id] = user.id
      [ @review, @assignment ].each do |target|
        get :show, params: { id: target.issue.id }
        assert_response :success
        assert_select "a[href^=?]", "/code_review", 0
        assert_select "div.attributes > div.attribute", 0
        assert_not_includes response.body, "secret/path.rb"
        assert_not_includes response.body, "4711"
      end
    end

    should "be shown when the module is disabled in the destination project" do
      Project.find(2).disable_module!(:code_review)
      @request.session[:user_id] = 1
      get :show, params: { id: @review.issue.id }
      assert_select "a[href=?]", "/code_reviews/#{@review.id}"
      get :show, params: { id: @assignment.issue.id }
      assert_select "a[href=?]", "/code_review_assignments/#{@assignment.id}"
    end
  end

  context "labels of the review links" do
    setup do
      @request.session[:user_id] = 1
      @project = Project.find(1)
      changeset = create(:changeset, repository: @project.repository, revision: "4711")
      attachment = create(:attachment, container: Issue.generate!(project: @project))
      name = attachment.filename
      repository = @project.repository.identifier_param
      @cases = [
        [ :code_review, { rev: "4711", file_path: "/a.rb", repository_id: repository }, "#{repository}:/a.rb@4711:line 10" ],
        [ :code_review, { attachment: attachment, file_path: "/a.rb" }, "#{name}:line 10" ],
        [ :code_review_assignment, { changeset: changeset, file_path: "/a.rb", action_type: "diff" }, "#{repository}:/a.rb@4711" ],
        [ :code_review_assignment, { changeset: changeset }, "4711" ],
        [ :code_review_assignment, { attachment: attachment }, name ]
      ]
    end

    should "name the review project when the ticket is in another one, and only then" do
      @cases.each do |factory, attributes, label|
        attributes = attributes.merge(project: @project) if factory == :code_review
        target = create(factory, attributes.merge(issue: Issue.generate!(project: @project)))
        link = "a[href=?]"
        path = "/#{factory.to_s.pluralize}/#{target.id}"

        get :show, params: { id: target.issue.id }
        assert_select link, path, text: label
        move_to_other_project(target.issue)
        get :show, params: { id: target.issue.id }
        assert_select link, path, text: "ecookbook:#{label}"
      end
    end
  end

  context "paths with characters meaningful in URL encoding" do
    setup do
      @request.session[:user_id] = 1
      @project = Project.find(1)
    end

    should "show them as they are" do
      review = create(:code_review, project: @project, issue: Issue.generate!(project: @project),
                                    rev: "4711", file_path: "/docs/100%+a.md")
      get :show, params: { id: review.issue.id }
      assert_response :success
      assert_select "a[href=?]", "/code_reviews/#{review.id}", text: %r{/docs/100%\+a\.md}
    end

    should "show them as they are for assignments" do
      changeset = create(:changeset, repository: @project.repository, revision: "4711")
      assignment = create(:code_review_assignment, issue: Issue.generate!(project: @project), changeset: changeset,
                                                   file_path: "/docs/100%+a.md", action_type: "diff")
      get :show, params: { id: assignment.issue.id }
      assert_response :success
      assert_select "a[href=?]", "/code_review_assignments/#{assignment.id}", text: %r{/docs/100%\+a\.md}
    end
  end

  context "create" do
    should "create code_review_assignment." do
      @request.session[:user_id] = 1
      assert_difference "CodeReviewAssignment.count" do
        post :create, params: { project_id: 1, issue: { subject: "test" }, code: { change_id: 1, changeset_id: 100 } }
      end
      assert_response :redirect
      assignment = CodeReviewAssignment.order(:id).last
      assert_equal [ 1, 100 ], [ assignment.change_id, assignment.changeset_id ]
    end
  end

  # Project 1 is private and holds the targets; the ticket is created in project 2.
  context "create with a review target" do
    setup do
      Project.find(1).update!(is_public: false)
      Project.find(1).enable_module!(:repository)
    end

    { change_id: 1, changeset_id: 100, attachment_id: 1 }.each do |key, id|
      should "refuse a #{key} the user may not view, and an unknown one" do
        @request.session[:user_id] = member_of(2).id
        [ id, 999_999 ].each do |value|
          assert_no_difference [ "Issue.count", "CodeReviewAssignment.count" ] do
            post :create, params: { project_id: 2, issue: { tracker_id: 1, subject: "forged" }, code: { key => value } }
          end
          assert_response :forbidden
        end
      end

      should "refuse a #{key} the user may not view through the API" do
        user = member_of(2)
        with_settings rest_api_enabled: "1" do
          assert_no_difference [ "Issue.count", "CodeReviewAssignment.count" ] do
            post :create, params: { project_id: 2, issue: { tracker_id: 1, subject: "forged" },
                                    code: { key => id }, key: user.api_key }, format: :json
          end
        end
        assert_response :forbidden
      end

      should "link a visible #{key} of another project" do
        @request.session[:user_id] = member_of(1, 2).id
        assert_difference [ "Issue.count", "CodeReviewAssignment.count" ] do
          post :create, params: { project_id: 2, issue: { tracker_id: 1, subject: "request" }, code: { key => id } }
        end
        assignment = CodeReviewAssignment.order(:id).last
        assert_equal 2, assignment.issue.project_id
        assert_equal id, assignment.public_send(key)
      end
    end
  end

  private

  def move_to_other_project(issue)
    issue.update_column(:project_id, 2)
  end
end
