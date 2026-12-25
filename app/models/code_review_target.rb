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

# The changes, changesets and attachments a request names by id. Every id must
# point at something that belongs to a project and that the user may view.
class CodeReviewTarget
  KEYS = %i[change_id changeset_id attachment_id].freeze

  # Raises ::Unauthorized, without telling which id was refused, unless every id
  # given in `ids` is allowed. Every target must belong to `project`, unless it is
  # nil, and the user needs `permission` in the target's project, if given.
  def self.authorize!(ids, project:, permission: nil, user: User.current)
    KEYS.each do |key|
      next if ids[key].blank?

      found = project_of(key, ids[key].to_i, user)
      raise ::Unauthorized unless found && (project.nil? || found == project)
      raise ::Unauthorized unless permission.nil? || user.allowed_to?(permission, found)
    end
  end

  # The project of the target, or nil when it does not exist or is not visible.
  def self.project_of(key, id, user)
    case key
    when :change_id
      project_of(:changeset_id, Change.find_by(id: id)&.changeset_id, user)
    when :changeset_id
      Changeset.visible(user).find_by(id: id)&.project
    when :attachment_id
      attachment = Attachment.find_by(id: id)
      attachment.project if attachment&.visible?(user)
    end
  end
  private_class_method :project_of
end
