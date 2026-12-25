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

# A single review, addressed by its own id. The project is taken from the review,
# and permissions are checked in that project. The user must also be able to view
# its ticket.
class CodeReviewsController < ApplicationController
  # Redmine already enables this via default_protect_from_forgery; declared
  # explicitly so static analysis (CodeQL) of the plugin alone can see it.
  protect_from_forgery with: :exception, prepend: true
  before_action :find_review, :authorize, :check_ticket_visibility

  helper :journals
  helper :issues
  include CodeReviewHelper
  helper :custom_fields

  def show
    if request.xhr?
      @allowed_statuses = @issue.new_statuses_allowed_to(User.current)
      render partial: "code_reviews/show"
    else
      return deny_access unless @review.target_visible?
      url = code_review_target_url(@review)
      return render_404 unless url
      redirect_to url
    end
  end

  def reply
    @issue.lock_version = params[:issue][:lock_version]
    journal = @issue.init_journal(User.current, params[:reply][:comment])
    @review.attributes = params.require(:review).permit(:status_id) if params[:review]
    @allowed_statuses = @issue.new_statuses_allowed_to(User.current)

    @issue.save!
    # Notify the user only if something was actually changed
    flash[:notice] = l(:notice_successful_update) unless journal.new_record? # rubocop:disable Rails/ActionControllerFlashBeforeRender -- pre-existing behavior: the flash is shown on the next full page, changing it needs its own test
    render partial: "code_reviews/show"
  rescue ActiveRecord::StaleObjectError
    # Optimistic locking exception
    @reply_draft = params[:reply]
    render_unsaved(l(:notice_locking_conflict))
  rescue ActiveRecord::RecordInvalid => e
    @reply_draft = params[:reply]
    render_unsaved(e.record.errors.full_messages.join(", "))
  end

  def update
    # requires_new: a failure has to undo the review even inside an outer transaction
    CodeReview.transaction(requires_new: true) {
      journal = @issue.init_journal(User.current, nil)
      @allowed_statuses = @issue.new_statuses_allowed_to(User.current)
      @issue.lock_version = params[:issue][:lock_version]
      @review.attributes = params.require(:review).permit(:subject, :comment, :status_id, :lock_version)
      @review.updated_by_id = User.current.id
      @review.save!
      @issue.save!
      @notice = l(:notice_review_updated)
      lang = current_language
      Mailer.deliver_issue_edit(journal) if Setting.notified_events.include?("issue_updated")
      set_language lang if respond_to? "set_language"
      render partial: "code_reviews/show"
    }
  rescue ActiveRecord::StaleObjectError
    # Optimistic locking exception
    @update_draft = params[:review]
    render_unsaved(l(:notice_locking_conflict))
  rescue ActiveRecord::RecordInvalid => e
    @update_draft = params[:review]
    render_unsaved(e.record.errors.full_messages.join(", "))
  end

  def destroy
    @issue.destroy!
    render plain: "delete success."
  end

  private

  def find_review
    load_review
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  # The permissions checked by authorize belong to the review project; the ticket,
  # which holds the content of the review, may be private or moved elsewhere.
  def check_ticket_visibility
    deny_access unless @review.visible?
  end

  def load_review
    @review = CodeReview.find(params[:id])
    @issue = @review.issue
    # @project must be set before calling the authorize filter
    @project = @review.project
  end

  # Shows the popup again after a rejected update or reply: the saved values and
  # the current lock versions, with what the user typed still in the form.
  # Answers 200 because the popup loader drops the body of other statuses.
  def render_unsaved(error)
    @error = error
    load_review
    @allowed_statuses = @issue.new_statuses_allowed_to(User.current)
    render partial: "code_reviews/show"
  end
end
