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
class CodeReview < ApplicationRecord
  include Redmine::SafeAttributes
  include CodeReviewTargetVisibility
  belongs_to :project
  belongs_to :change
  belongs_to :issue
  belongs_to :updated_by, class_name: "User"
  belongs_to :attachment

  validates :project_id, :user_id, :updated_by_id, :issue,
    :subject, :action_type, :line, presence: true

  # The reviews whose ticket the user may view, narrowed in SQL so that hidden ones
  # are left out of counts and pages too. Reviews without a ticket are not included.
  scope :visible, ->(user = User.current) { joins(issue: :project).where(Issue.visible_condition(user)) }

  STATUS_OPEN = 0
  STATUS_CLOSED = 1

  # Whether the user may view the ticket holding the review. Permissions of the
  # review project are not included.
  def visible?(user = User.current)
    # A ticket id that names no ticket is broken data and raises
    issue_id.present? && issue.visible?(user)
  end

  def is_closed?
    issue.closed?
    # self.root.status == STATUS_CLOSED
  end

  def close
    issue.status = IssueStatus.find(5)
    # self.root.status = STATUS_CLOSED
  end

  def reopen
    issue.status = IssueStatus.find(1)
    # self.root.status = STATUS_OPEN
  end

  def committer
    changeset.author if changeset
  end

  def path
    return file_path if file_path
    return @path if @path
    if attachment_id
      @path = attachment&.filename
      return @path
    end
    # A review that is not saved yet has no change to resolve a path from
    return unless changeset

    repository = changeset.repository
    url = repository.url
    root_url = repository.root_url
    if url == nil || root_url == nil
      @path = change.path
      return @path
    end
    rootpath = url[root_url.length, url.length - root_url.length]
    if rootpath == "/" || rootpath.blank?
      @path = change.path
    else
      @path = change.path[rootpath.length, change.path.length - rootpath.length]
    end
  end

  def revision
    return rev if rev
    changeset.revision if changeset
  end

  def changeset
    @changeset ||= change.changeset if change
  end

  def target_changeset
    changeset
  end

  def repository
    @repository ||= changeset.repository if changeset
  end

  def repository_identifier
    return repository_id if repository_id
    return nil unless repository
    @repository_identifier ||= repository.identifier_param
  end

  def comment=(str)
    issue.description = str if issue
  end

  def comment
    issue.description if issue
  end

  def before_save
    issue.project_id = project_id unless issue.project_id
  end

  def validate
    unless issue.validate
      false
    end
  end

  def user=(u)
    issue.author = u
  end

  def user_id=(id)
    issue.author_id = id
  end

  def user_id
    issue.author_id
  end

  def user
    issue.author if issue
  end

  delegate :subject=, to: :issue

  delegate :subject, to: :issue

  # Core's parent_issue_id= does not check visibility, so an issue the user may not
  # view is handed over as 0 and rejected exactly like an unknown one. The typed
  # value is kept for the form.
  def parent_id=(value)
    number = value.to_s.strip
    refused = number.present? && !Issue.visible.exists?(id: number[/\A#?(\d+)\z/, 1])
    @refused_parent_id = (value if refused)
    issue.parent_issue_id = refused ? "0" : value
  end

  def parent_id
    @refused_parent_id || issue.parent_issue_id
  end

  delegate :status_id=, to: :issue

  delegate :status_id, to: :issue

  # The tickets of the open requests on this code that are assigned to `user_id`,
  # leaving out those the current user may not view.
  def open_assignment_issues(user_id)
    issues = []
    assignments = []
    assignments = change.code_review_assignments if change
    assignments = assignments + changeset.code_review_assignments if changeset
    assignments = assignments + attachment.code_review_assignments if attachment

    assignments.each { |assignment|
      if assignment.visible? && !assignment.is_closed?
        issues << assignment.issue if user_id == assignment.issue.assigned_to_id
      end
    }

    issues
  end
end
