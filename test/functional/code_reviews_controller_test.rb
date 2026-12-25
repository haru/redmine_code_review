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

class CodeReviewsControllerTest < ActionController::TestCase
  fixtures :code_reviews, :projects, :users, :repositories,
    :changesets, :changes, :members, :member_roles, :roles, :issues, :issue_statuses,
    :enumerations, :issue_categories, :trackers, :projects_trackers,
    :enabled_modules, :code_review_project_settings, :attachments, :workflows,
    :code_review_user_settings

  include CodeReviewAccessHelpers

  def setup
    [ 1, 2 ].each { |id| Project.find(id).enable_module!(:code_review) }
    Role.find_each { |role| role.add_permission!(:view_code_review) }
    User.current = nil
    @request.session[:user_id] = 1
    @project = Project.find(1)
    @repository = @project.repository
  end

  context "show" do
    should "answer 404 for an unknown id" do
      get :show, params: { id: 999_999 }
      assert_response :not_found
    end

    should "render the popup partial for xhr requests" do
      get :show, params: { id: 9 }, xhr: true
      assert_response :success
      assert_template "code_reviews/_show"
    end

    should "redirect to the diff of the file in the repository of the review" do
      review = create_review(rev: "5", rev_to: "6", file_path: "/aaa/bbb", repository_id: @repository.identifier_param)
      get :show, params: { id: review.id }
      assert_redirect_path "/projects/ecookbook/repository/#{@repository.identifier_param}/revisions/5/diff/aaa/bbb"
      assert_equal({ "review_id" => review.id.to_s, "rev_to" => "6" }, redirect_query)
    end

    should "drop the path when the review is on the whole changeset" do
      review = create_review(rev: "5", file_path: "/aaa/bbb", diff_all: true, repository_id: @repository.identifier_param)
      get :show, params: { id: review.id }
      assert_redirect_path "/projects/ecookbook/repository/#{@repository.identifier_param}/revisions/5/diff"
    end

    should "open the main repository of the review project when no repository is recorded" do
      review = create_review(rev: "5", file_path: "/aaa/bbb")
      get :show, params: { id: review.id }
      assert_redirect_path "/projects/ecookbook/repository/#{@repository.identifier_param}/revisions/5/diff/aaa/bbb"
    end

    should "redirect to the revision when the review has no path" do
      review = create_review(rev: "5", repository_id: @repository.identifier_param)
      get :show, params: { id: review.id }
      assert_redirect_path "/projects/ecookbook/repository/#{@repository.identifier_param}/revisions/5"
      assert_equal review.id.to_s, redirect_query["review_id"]
    end

    should "answer 404 when the review has neither a path nor a revision" do
      review = create_review
      get :show, params: { id: review.id }
      assert_response :not_found
    end

    should "redirect to the attachment for an attachment review" do
      review = create_review(action_type: "attachment", attachment_id: 1, file_path: "/aaa/bbb")
      get :show, params: { id: review.id }
      assert_redirect_path "/attachments/1/#{Attachment.find(1).filename}"
      assert_equal review.id.to_s, redirect_query["review_id"]
    end

    should "answer 404 when the attachment is gone" do
      review = create_review(action_type: "attachment", attachment_id: 999_999, file_path: "/aaa/bbb")
      get :show, params: { id: review.id }
      assert_response :not_found
    end

    should "answer 404 instead of guessing the repository when the change is gone" do
      review = create_review(change_id: 999_999, rev: "5", file_path: "/aaa/bbb")
      get :show, params: { id: review.id }
      assert_response :not_found
    end

    should "use the recorded repository when the change is gone" do
      review = create_review(change_id: 999_999, rev: "5", file_path: "/aaa/bbb",
                             repository_id: @repository.identifier_param)
      get :show, params: { id: review.id }
      assert_response :redirect
    end

    should "ignore the project of the ticket" do
      review = create_review(rev: "5", file_path: "/aaa/bbb", repository_id: @repository.identifier_param)
      review.issue.update_column(:project_id, 2)
      get :show, params: { id: review.id }
      assert_match %r{/projects/ecookbook/repository/}, response.location
    end
  end

  context "attachment with a space in its file name" do
    should "redirect to the encoded file name" do
      Attachment.find(1).update_column(:filename, "my patch.diff")
      review = create_review(action_type: "attachment", attachment_id: 1, file_path: "my patch.diff")
      get :show, params: { id: review.id }
      assert_redirect_path "/attachments/1/my%20patch.diff"
      assert_equal review.id.to_s, redirect_query["review_id"]
    end
  end

  context "update" do
    should "update the review with PATCH" do
      review = CodeReview.find(9)
      patch :update, params: { id: 9, review: { comment: "bbb", lock_version: review.lock_version },
                               issue: { lock_version: review.issue.lock_version } }
      assert_response :success
      assert_equal "bbb", CodeReview.find(9).comment
    end

    should "show a conflict and save nothing when the ticket changed in the meantime" do
      review = CodeReview.find(9)
      stale = review.issue.lock_version
      Issue.find(review.issue_id).tap { |issue| issue.init_journal(User.find(2), "other") }.save!
      assert_no_changes -> { snapshot(9) } do
        patch :update, params: { id: 9, review: { subject: "typed subject", comment: "typed comment", lock_version: review.lock_version },
                                 issue: { lock_version: stale } }
      end
      assert_response :success
      assert_not_nil assigns(:error)
      assert_select "input[name='issue[lock_version]'][value=?]", Issue.find(review.issue_id).lock_version.to_s
      assert_select "input[name='review[subject]'][value=?]", "typed subject"
      assert_select "textarea[name='review[comment]']", text: /typed comment/
      assert_select "div#update-form-9[style*=none]", 0
    end

    should "show why the review was not saved" do
      review = CodeReview.find(9)
      assert_no_changes -> { snapshot(9) } do
        patch :update, params: { id: 9, review: { subject: "", comment: "typed comment", lock_version: review.lock_version },
                                 issue: { lock_version: review.issue.lock_version } }
      end
      assert_response :success
      assert_match(/Subject cannot be blank/, assigns(:error))
      assert_select "textarea[name='review[comment]']", text: /typed comment/
    end

    should "not move the review to another change" do
      review = CodeReview.find(9)
      assert_no_changes -> { CodeReview.find(9).change_id } do
        patch :update, params: { id: 9, review: { change_id: 1, lock_version: review.lock_version },
                                 issue: { lock_version: review.issue.lock_version } }
      end
    end
  end

  context "reply" do
    should "create a reply" do
      review = CodeReview.find(9)
      post :reply, params: { id: 9, reply: { comment: "aaa" }, issue: { lock_version: review.issue.lock_version } }
      assert_response :success
      assert_template "code_reviews/_show"
      assert_nil assigns(:error)
      assert_equal "aaa", review.issue.journals.reload.last.notes
    end

    should "show a conflict, save nothing and keep the typed reply" do
      review = CodeReview.find(9)
      current = review.issue.lock_version
      assert_no_changes -> { snapshot(9) } do
        post :reply, params: { id: 9, reply: { comment: "typed reply" }, issue: { lock_version: current + 1 } }
      end
      assert_response :success
      assert_not_nil assigns(:error)
      assert_select "textarea[name='reply[comment]']", text: /typed reply/
      assert_select "input[name='issue[lock_version]'][value=?]", current.to_s
      assert_select "div#reply_9[style*=none]", 0
    end

    should "change the status of the ticket" do
      review = CodeReview.find(9)
      post :reply, params: { id: 9, reply: { comment: "done" }, review: { status_id: 5 },
                             issue: { lock_version: review.issue.lock_version } }
      assert_response :success
      assert_equal 5, Issue.find(review.issue_id).status_id
    end

    should "not rewrite the review" do
      review = CodeReview.find(9)
      assert_no_changes -> { Issue.find(review.issue_id).values_at(:subject, :description, :parent_id) } do
        post :reply, params: { id: 9, reply: { comment: "aaa" }, review: { subject: "forged", comment: "forged", parent_id: 1 },
                               issue: { lock_version: review.issue.lock_version } }
      end
    end

    should "show why the reply was not saved" do
      review = CodeReview.find(9)
      Issue.where(id: review.issue_id).update_all(subject: "")
      assert_no_difference "Journal.count" do
        post :reply, params: { id: 9, reply: { comment: "typed reply" }, issue: { lock_version: review.issue.lock_version } }
      end
      assert_response :success
      assert_match(/Subject cannot be blank/, assigns(:error))
      assert_select "textarea[name='reply[comment]']", text: /typed reply/
    end
  end

  context "destroy" do
    should "delete the review" do
      review = create_review
      assert_difference "CodeReview.count", -1 do
        delete :destroy, params: { id: review.id }
      end
      assert_response :success
    end

    should "answer 404 for an unknown id" do
      delete :destroy, params: { id: 999_999 }
      assert_response :not_found
    end
  end

  context "popup markup" do
    should "address the review by its own URL" do
      get :show, params: { id: 9 }, xhr: true
      assert_no_inline_script(response.body)
      assert_select "form#review_form_9[action='/code_reviews/9'] input[name=_method][value=patch]"
      assert_select "form#message-form-9[action='/code_reviews/9/reply']"
      assert_select "a#delete-review-link[href='/code_reviews/9'][data-method=delete][data-remote=true]"
      assert_select "button[data-cr-action=apply-popup-form][data-cr-url='/code_reviews/9']"
      assert_select "button[data-cr-action=apply-popup-form][data-cr-url='/code_reviews/9/reply']"
      assert_select "input[name=review_id]", 0
      assert_select "div#update-form-9 button[data-cr-action=display][data-cr-hide='#update-form-9']", text: "Cancel"
      actions = cr_actions(response.body)
      %w[display toggle apply-popup-form].each { |name| assert_includes actions, name }
    end
  end

  context "access control" do
    setup do
      @project.update!(is_public: false)
      @review = create_review(rev: "5", file_path: "/secret/path.rb", subject: "Secret subject")
    end

    context "for a user with every review permission in another project only" do
      setup { sign_in_with(2, ALL_PERMISSIONS) }

      should "refuse to show the review without revealing anything about it" do
        get :show, params: { id: @review.id, project_id: 2 }
        assert_refused
        get :show, params: { id: @review.id }, xhr: true
        assert_refused
      end

      should "refuse to change the review" do
        assert_no_changes -> { snapshot } do
          patch :update, params: change_params
          assert_refused
          post :reply, params: change_params
          assert_refused
          delete :destroy, params: { id: @review.id }
          assert_refused
        end
      end
    end

    should "refuse changes by a user who may only view" do
      sign_in_with(1, %i[view_code_review])
      assert_no_changes -> { snapshot } do
        patch :update, params: change_params
        assert_refused
        post :reply, params: change_params
        assert_refused
        delete :destroy, params: { id: @review.id }
        assert_refused
      end
    end

    context "after the ticket moved to another project" do
      setup { @review.issue.update_column(:project_id, 2) }

      should "refuse a user who has permissions in the destination project only" do
        sign_in_with(2, ALL_PERMISSIONS)
        assert_no_changes -> { snapshot } do
          get :show, params: { id: @review.id }
          assert_refused
          patch :update, params: change_params
          assert_refused
          post :reply, params: change_params
          assert_refused
          delete :destroy, params: { id: @review.id }
          assert_refused
        end
      end

      should "refuse a user who has permissions in the review project only" do
        sign_in_with(1, ALL_PERMISSIONS)
        assert_no_changes -> { snapshot } do
          get :show, params: { id: @review.id }
          assert_refused
          patch :update, params: change_params
          assert_refused
          post :reply, params: change_params
          assert_refused
          delete :destroy, params: { id: @review.id }
          assert_refused
        end
      end

      should "allow a user who may also view the moved ticket" do
        user = member_of(1, permissions: %i[view_code_review])
        User.add_to_project(user, Project.find(2), Role.generate!(permissions: %i[view_issues]))
        @request.session[:user_id] = user.id
        get :show, params: { id: @review.id }
        assert_redirect_path "/projects/ecookbook/repository/#{@repository.identifier_param}/revisions/5/diff/secret/path.rb"
      end
    end

    { edit_code_review: :update, add_code_review: :reply, delete_code_review: :destroy }.each do |permission, allowed|
      should "allow only #{allowed} with #{permission}" do
        sign_in_with(1, [ :view_issues, :view_code_review, permission ])
        statuses = {}
        patch :update, params: change_params
        statuses[:update] = response.status
        post :reply, params: change_params
        statuses[:reply] = response.status
        delete :destroy, params: { id: @review.id }
        statuses[:destroy] = response.status
        assert_equal({ update: 403, reply: 403, destroy: 403 }.merge(allowed => 200), statuses)
      end
    end

    should "refuse when the module is disabled in the review project" do
      @project.disable_module!(:code_review)
      get :show, params: { id: @review.id }
      assert_refused
    end

    should "refuse when the review project is archived" do
      sign_in_with(1, %i[view_issues view_code_review])
      @project.update_column(:status, Project::STATUS_ARCHIVED)
      get :show, params: { id: @review.id }
      assert_refused
    end

    should "refuse when the review project no longer exists" do
      @review.update_column(:project_id, 999_999)
      get :show, params: { id: @review.id }
      assert_refused
    end

    should "still show the review of a closed project" do
      sign_in_with(1, %i[view_issues view_code_review])
      @project.close
      get :show, params: { id: @review.id }, xhr: true
      assert_response :success
    end

    should "send an anonymous visitor to the login page" do
      @request.session[:user_id] = nil
      get :show, params: { id: @review.id }
      assert_response :redirect
      assert_match %r{/login\?back_url=.*code_reviews%2F#{@review.id}}, response.location
    end

    should "answer 401 to an anonymous xhr request" do
      @request.session[:user_id] = nil
      get :show, params: { id: @review.id }, xhr: true
      assert_response :unauthorized
    end
  end

  context "ticket visibility" do
    setup do
      @project.update!(is_public: false)
      @review = create_review(rev: "5", file_path: "/secret/path.rb", subject: "Secret subject")
    end

    should "refuse everything on a private ticket the user may not view" do
      @review.issue.update_columns(is_private: true)
      sign_in_with(1, ALL_PERMISSIONS)
      assert_no_changes -> { snapshot } do
        get :show, params: { id: @review.id }
        assert_refused
        get :show, params: { id: @review.id }, xhr: true
        assert_refused
        patch :update, params: change_params
        assert_refused
        post :reply, params: change_params
        assert_refused
        delete :destroy, params: { id: @review.id }
        assert_refused
      end
    end

    should "not require the core permissions to edit or delete issues" do
      sign_in_with(1, ALL_PERMISSIONS)
      patch :update, params: change_params
      assert_response :success
      assert_nil assigns(:error)
      post :reply, params: { id: @review.id, reply: { comment: "ok" },
                             issue: { lock_version: @review.issue.reload.lock_version } }
      assert_response :success
      assert_nil assigns(:error)
      assert_difference "CodeReview.count", -1 do
        delete :destroy, params: { id: @review.id }
      end
    end

    context "with a private note" do
      setup do
        @public = add_note("Public reply", private_notes: false)
        @private = add_note("Private reply", private_notes: true)
      end

      should "hide its text, author and time from a user who may not view private notes" do
        sign_in_with(1, ALL_PERMISSIONS)
        get :show, params: { id: @review.id }, xhr: true
        assert_response :success
        assert_includes response.body, "Public reply"
        assert_not_includes response.body, "Private reply"
        assert_not_includes response.body, @private.user.name
        assert_select "p.author", 2 # the review and the public reply
      end

      should "show every reply to a user who may view private notes" do
        sign_in_with(1, ALL_PERMISSIONS + %i[view_private_notes])
        get :show, params: { id: @review.id }, xhr: true
        assert_includes response.body, "Public reply"
        assert_includes response.body, "Private reply"
      end
    end
  end

  context "routing" do
    should "not offer an update by GET" do
      assert_recognizes({ controller: "code_reviews", action: "show", id: "9" }, { path: "/code_reviews/9", method: :get })
      assert_raises(ActionController::RoutingError) do
        Rails.application.routes.recognize_path("/code_reviews/9/reply", method: :get)
      end
    end
  end

  ALL_PERMISSIONS = %i[view_issues view_code_review add_code_review edit_code_review delete_code_review].freeze

  private

  # Signs in a new user who is a member of project `project_id` only.
  def sign_in_with(project_id, permissions)
    user = User.generate!
    User.add_to_project(user, Project.find(project_id), Role.generate!(permissions: permissions))
    @request.session[:user_id] = user.id
  end

  def change_params
    { id: @review.id, review: { comment: "forged", lock_version: @review.lock_version },
      reply: { comment: "forged" }, issue: { lock_version: @review.issue.lock_version } }
  end

  def snapshot(id = @review.id)
    review = CodeReview.find(id)
    [ review.attributes, review.issue.attributes, review.issue.journals.count ]
  end

  def assert_refused
    assert_response :forbidden
    [ "Secret subject", "/secret/path.rb" ].each { |text| assert_not_includes response.body, text }
    # The page header lists the projects of the signed-in user, so only the content is checked.
    assert_not_includes Nokogiri::HTML(response.body).css("#content").to_html, "ecookbook"
  end

  def add_note(text, private_notes:)
    author = User.generate!(firstname: text.split.first, lastname: "Author")
    Journal.create!(journalized: @review.issue, user: author, notes: text, private_notes: private_notes)
  end

  def create_review(attributes = {})
    FactoryBot.create(:code_review, { project: @project, issue: Issue.generate!(project: @project) }.merge(attributes))
  end

  def assert_redirect_path(path)
    assert_response :redirect
    assert_equal path, URI.parse(response.location).path
  end

  def redirect_query
    Rack::Utils.parse_query(URI.parse(response.location).query)
  end
end
