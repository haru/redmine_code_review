# Code Review plugin for Redmine
# Copyright (C) 2026  Haruyuki Iida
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

# For reviews and review assignments: whether their path, file name or revision
# may be shown. This is separate from the visibility of their ticket.
module CodeReviewTargetVisibility
  def target_visible?(user = User.current)
    # A deleted attachment leaves nothing to hide
    return attachment.nil? || attachment.visible?(user) if attachment_id

    user.allowed_to?(:view_changesets, target_changeset&.repository&.project || project)
  end
end
