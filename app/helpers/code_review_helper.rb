# Code Review plugin for Redmine
# Copyright (C) 2009-2023  Haruyuki Iida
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
module CodeReviewHelper
  # URL of the screen showing what a review or a review assignment is about.
  # A repository screen is opened in the project the target belongs to, not in the
  # issue's current project.
  # Returns nil when that screen cannot be determined, so that no other
  # repository or file is shown in its place.
  def code_review_target_url(target)
    return code_review_attachment_url(target) if target.attachment_id
    return nil if code_review_repository_lost?(target)

    repository_id = target.repository_identifier || target.project.repository&.identifier_param
    return nil unless repository_id

    params = { controller: "repositories", id: target.project, repository_id: repository_id, rev: target.revision }
    if target.path.present? && target.action_type.present?
      params[:action] = target.action_type
      params[:path] = target.path.delete_prefix("/") unless target.diff_all
    elsif target.revision
      params[:action] = "revision"
    else
      return nil
    end
    url_for(params.merge(code_review_target_query(target)))
  end

  def show_assignments(assignments, project, options = {})
    html = "#{l(:review_assignments)}:"
    assignments.each do |assignment|
      issue = assignment.issue
      html << link_to("##{issue.id} ", { controller: "issues", action: "show", id: issue.id },
                      class: issue.css_classes, title: "#{issue}(#{issue.status})")
    end if assignments

    link = link_to(l(:button_add), { controller: "code_review",
                                    action: "assign", id: project, action_type: options[:action_type],
                                    rev: options[:rev], rev_to: options[:rev_to], path: options[:path],
                                    change_id: options[:change_id], attachment_id: options[:attachment_id],
                                    changeset_id: options[:changeset_id] }, class: "icon icon-add")

    html << link if link

    html
  end

  # Label of an issue's link to its review or assignment. When the issue has moved
  # away from the project of the code, the label names that project.
  def code_review_link_label(target, issue, label)
    return label if target.project == issue.project
    "#{target.project.identifier}:#{label}"
  end

  private

  def code_review_attachment_url(target)
    attachment = target.attachment
    return nil unless attachment

    # url_for escapes the file name as a path segment (a space must not become "+")
    url_for({ controller: "attachments", action: "show", id: attachment.id, filename: attachment.filename }
              .merge(code_review_target_query(target).slice(:review_id)))
  end

  # True when the target points at a change or changeset that no longer exists
  # and records no repository of its own (deleting a repository leaves this).
  def code_review_repository_lost?(target)
    lost = (target.change_id && !target.change) ||
           (target.is_a?(CodeReviewAssignment) && target.changeset_id && !target.changeset)
    lost && !target.repository_identifier
  end

  # Query of the repository screen: `review_id` opens the review's popup.
  def code_review_target_query(target)
    query = {}
    query[:review_id] = target.id if target.is_a?(CodeReview)
    query[:rev_to] = target.rev_to if target.rev_to.present?
    query
  end
end
