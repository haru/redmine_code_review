# Code Review plugin for Redmine
# Copyright (C) 2009-2023 Haruyuki Iida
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

class CodeReviewUrlsTest < Redmine::IntegrationTest
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :issues, :issue_statuses,
    :trackers, :projects_trackers, :enumerations, :enabled_modules, :repositories

  setup do
    [ 1, 2 ].each { |id| Project.find(id).enable_module!(:code_review) }
    Role.find_each { |role| role.add_permission!(:view_code_review) }
    @project = Project.find(1)
    @review = FactoryBot.create(:code_review, project: @project, issue: Issue.generate!(project: @project),
                                              rev: "5", file_path: "/aaa/bbb")
  end

  test "the review macro links to the review by its own id" do
    issue = Issue.generate!(project: @project, description: "see {{review(#{@review.id})}}")
    log_user("admin", "admin")
    get "/issues/#{issue.id}"
    assert_select "div.description a[href=?]", "/code_reviews/#{@review.id}"
  end

  test "the review macro links to the absolute URL in mails" do
    issue = Issue.generate!(project: @project, description: "see {{review(#{@review.id})}}")
    with_settings host_name: "redmine.example.net", protocol: "https" do
      mail = Mailer.issue_add(User.find(1), issue)
      assert_include "https://redmine.example.net/code_reviews/#{@review.id}", mail.html_part.body.encoded
    end
  end

  test "the former URLs that change a review are gone" do
    log_user("admin", "admin")
    params = { review_id: @review.id, review: { comment: "forged" }, reply: { comment: "forged" },
               issue: { lock_version: @review.issue.lock_version } }
    %w[update reply destroy].each do |action|
      assert_no_changes -> { [ CodeReview.count, @review.issue.reload.attributes, @review.issue.journals.count ] } do
        get "/projects/ecookbook/code_review/#{action}", params: params
        assert_response :not_found
        post "/projects/ecookbook/code_review/#{action}", params: params
        assert_response :not_found
      end
    end
  end

  test "logging in leads back to the review" do
    @project.update!(is_public: false)
    get "/code_reviews/#{@review.id}"
    assert_response :redirect
    back_url = Rack::Utils.parse_query(URI.parse(response.location).query)["back_url"]
    assert_equal "/code_reviews/#{@review.id}", URI.parse(back_url).path
    post "/login", params: { username: "admin", password: "admin", back_url: back_url }
    assert_redirected_to "/code_reviews/#{@review.id}"
  end

  test "a former URL ends on the repository of the review project" do
    log_user("admin", "admin")
    get "/projects/onlinestore/code_review/show?review_id=#{@review.id}"
    assert_redirected_to "/code_reviews/#{@review.id}"
    follow_redirect!
    assert_match %r{/projects/ecookbook/repository/.*review_id=#{@review.id}}, response.location
  end

  test "a former URL does not borrow the permission of the named project" do
    @project.update!(is_public: false)
    user = User.generate!(password: "password-1234", password_confirmation: "password-1234")
    User.add_to_project(user, Project.find(2), Role.generate!(permissions: %i[view_code_review]))
    log_user(user.login, "password-1234")
    get "/projects/onlinestore/code_review/show?review_id=#{@review.id}"
    follow_redirect!
    assert_response :forbidden
  end

  test "logging in from a former URL leads to the review" do
    @project.update!(is_public: false)
    get "/projects/ecookbook/code_review/show?review_id=#{@review.id}"
    follow_redirect!
    back_url = Rack::Utils.parse_query(URI.parse(response.location).query)["back_url"]
    assert_equal "/code_reviews/#{@review.id}", URI.parse(back_url).path
  end
end
