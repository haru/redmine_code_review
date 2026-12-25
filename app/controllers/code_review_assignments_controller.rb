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

# A single review assignment, addressed by its own id. The project is taken from
# the assignment, and permissions are checked in that project.
class CodeReviewAssignmentsController < ApplicationController
  # Redmine already enables this via default_protect_from_forgery; declared
  # explicitly so static analysis (CodeQL) of the plugin alone can see it.
  protect_from_forgery with: :exception, prepend: true
  before_action :find_assignment, :authorize, :check_visibility

  include CodeReviewHelper

  def show
    url = code_review_target_url(@assignment)
    return render_404 unless url
    redirect_to url
  end

  private

  # The redirect names the code, so both the ticket and the code must be visible.
  def check_visibility
    deny_access unless @assignment.visible? && @assignment.target_visible?
  end

  def find_assignment
    @assignment = CodeReviewAssignment.find(params[:id])
    # @project must be set before calling the authorize filter
    @project = @assignment.project
  rescue ActiveRecord::RecordNotFound
    render_404
  end
end
