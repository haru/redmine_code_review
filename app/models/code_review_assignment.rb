# Code Review plugin for Redmine
# Copyright (C) 2010-2023  Haruyuki Iida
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

class CodeReviewAssignment < ApplicationRecord
  include CodeReviewTargetVisibility

  belongs_to :issue
  belongs_to :change
  belongs_to :changeset
  belongs_to :attachment
  validates :issue_id, presence: true

  # Whether the user may view the ticket of the request.
  def visible?(user = User.current)
    issue_id.present? && issue.visible?(user)
  end

  def target_changeset
    changeset || change&.changeset
  end

  def is_closed?
    issue.closed?
  end

  def path
    file_path
  end

  def revision
    return rev if rev
    changeset.revision if changeset
  end

  def repository
    @repository ||= change.changeset.repository if change
    @repository ||= changeset.repository if changeset
    @repository
  end

  # The project the review was requested in. Unlike the issue's project, it does
  # not change when the issue moves.
  def project
    return repository.project if repository
    return attachment.project if attachment
    issue_creation_project
  end

  def repository_identifier
    return nil unless repository
    @repository_identifier ||= repository.identifier_param if repository.respond_to?("identifier_param")
  end

  def self.create_with_changeset(changeset) # rubocop:disable Metrics/AbcSize -- legacy method, refactor separately
    project = changeset.project
    setting = CodeReviewProjectSetting.find_or_create(project)
    auto_assign = setting.auto_assign_settings
    assignment = CodeReviewAssignment.new
    issue = Issue.new
    issue.subject = auto_assign.subject
    issue.subject = I18n.t(:code_review_requrest) if issue.subject.blank?
    issue.subject = issue.subject.sub("$REV", changeset.revision)
    issue.subject = issue.subject.sub("$COMMENTS", changeset.comments.split(//u)[0..60].join) if changeset.comments.present?
    issue.tracker_id = setting.assignment_tracker_id
    issue.project = project
    issue.author = User.find(auto_assign.author_id)
    issue.assigned_to_id = auto_assign.select_assign_to(project, changeset.user)
    issue.description = auto_assign.description
    issue.description = issue.description.sub("$REV", changeset.revision) if issue.description.present?
    issue.description = issue.description.sub("$COMMENTS", changeset.comments) if changeset.comments.present?

    issue.save!

    assignment.issue_id = issue.id
    assignment.changeset_id = changeset.id
    assignment.save!
    assignment
  end

  def diff_all
    path.blank?
  end

  private

  # An assignment linked to neither a changeset nor an attachment was requested
  # from the project its issue was created in: the old value of the first move,
  # or the current project when no move is recorded. Redmine records none for a
  # subtask moved with its parent, so such a subtask counts as never moved.
  # Returns nil when that project was deleted, so that access is refused.
  def issue_creation_project
    first_move = JournalDetail.joins(:journal)
                              .where(journals: { journalized_type: "Issue", journalized_id: issue_id },
                                     property: "attr", prop_key: "project_id")
                              .order(:id).first
    return issue.project unless first_move
    Project.find_by(id: first_move.old_value)
  end
end
