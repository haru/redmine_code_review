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

class CodeReviewAssignmentsControllerTest < ActionController::TestCase
  fixtures :projects, :users, :repositories, :changesets, :changes, :members, :member_roles,
    :roles, :issues, :issue_statuses, :enumerations, :trackers, :projects_trackers,
    :enabled_modules, :attachments, :code_review_assignments, :journals, :journal_details

  def setup
    [ 1, 2 ].each { |id| Project.find(id).enable_module!(:code_review) }
    Role.find_each { |role| role.add_permission!(:view_code_review) }
    User.current = nil
    @request.session[:user_id] = 1
    @project = Project.find(1)
    @changeset = FactoryBot.create(:changeset, revision: "4711")
    @repository_path = "/projects/ecookbook/repository/#{@changeset.repository.identifier_param}"
  end

  context "show" do
    should "answer 404 for an unknown id" do
      get :show, params: { id: 999_999 }
      assert_response :not_found
    end

    should "redirect to the file of the assignment" do
      assignment = create_assignment(changeset: @changeset, file_path: "/aaa/bbb", action_type: "diff", rev: "4711",
                                     rev_to: "4712")
      get :show, params: { id: assignment.id }
      assert_redirect_path "#{@repository_path}/revisions/4711/diff/aaa/bbb"
      assert_equal({ "rev_to" => "4712" }, redirect_query)
    end

    should "redirect to the revision for an assignment on a whole revision" do
      assignment = create_assignment(changeset: @changeset)
      get :show, params: { id: assignment.id }
      assert_redirect_path "#{@repository_path}/revisions/4711"
    end

    should "keep opening the source repository after the issue moved" do
      assignment = create_assignment(changeset: @changeset)
      assignment.issue.update_column(:project_id, 2)
      get :show, params: { id: assignment.id }
      assert_redirect_path "#{@repository_path}/revisions/4711"
    end

    should "redirect to the attachment" do
      assignment = create_assignment(attachment_id: 1)
      get :show, params: { id: assignment.id }
      assert_redirect_path "/attachments/1/#{Attachment.find(1).filename}"
    end

    should "answer 404 when the attachment is gone" do
      assignment = create_assignment(attachment_id: 999_999)
      get :show, params: { id: assignment.id }
      assert_response :not_found
    end

    should "answer 404 instead of guessing the repository when the changeset is gone" do
      assignment = create_assignment(changeset_id: 999_999, rev: "4711")
      get :show, params: { id: assignment.id }
      assert_response :not_found
    end

    should "answer 404 when there is nothing to show" do
      assignment = create_assignment
      get :show, params: { id: assignment.id }
      assert_response :not_found
    end
  end

  context "access control" do
    setup do
      @project.update!(is_public: false)
      @assignment = create_assignment(changeset: @changeset)
    end

    should "refuse a user who has the permission in another project only" do
      user = User.generate!
      User.add_to_project(user, Project.find(2), Role.generate!(permissions: %i[view_code_review]))
      @request.session[:user_id] = user.id
      get :show, params: { id: @assignment.id }
      assert_response :forbidden
      assert_not_includes response.body, "ecookbook"
    end

    should "refuse a destination project member after the issue moved" do
      @assignment.issue.update_column(:project_id, 2)
      user = User.generate!
      User.add_to_project(user, Project.find(2), Role.generate!(permissions: %i[view_code_review]))
      @request.session[:user_id] = user.id
      get :show, params: { id: @assignment.id }
      assert_response :forbidden
    end

    should "refuse when the module is disabled in the assignment project" do
      @project.disable_module!(:code_review)
      get :show, params: { id: @assignment.id }
      assert_response :forbidden
    end

    should "refuse when the assignment project no longer exists" do
      orphan = create_assignment
      JournalDetail.create!(journal: Journal.create!(journalized: orphan.issue, user_id: 1),
                            property: "attr", prop_key: "project_id", old_value: "999999", value: "1")
      get :show, params: { id: orphan.id }
      assert_response :forbidden
    end

    should "send an anonymous visitor to the login page" do
      @request.session[:user_id] = nil
      get :show, params: { id: @assignment.id }
      assert_response :redirect
      assert_match %r{/login\?back_url=}, response.location
    end
  end

  private

  def create_assignment(attributes = {})
    FactoryBot.create(:code_review_assignment, { issue: Issue.generate!(project: @project) }.merge(attributes))
  end

  def assert_redirect_path(path)
    assert_response :redirect
    assert_equal path, URI.parse(response.location).path
  end

  def redirect_query
    Rack::Utils.parse_query(URI.parse(response.location).query)
  end
end
