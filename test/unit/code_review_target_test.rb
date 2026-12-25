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

class CodeReviewTargetTest < ActiveSupport::TestCase
  include CodeReviewAccessHelpers

  fixtures :projects, :users, :repositories, :changesets, :changes, :members, :member_roles, :roles,
    :issues, :issue_statuses, :enumerations, :trackers, :projects_trackers, :enabled_modules, :attachments

  # In project 1 (made private): change 1 belongs to changeset 100, attachment 1 to issue 3.
  TARGETS = { change_id: 1, changeset_id: 100, attachment_id: 1 }.freeze

  setup do
    Project.find(1).update!(is_public: false)
    @member = member_of(1)
    @stranger = member_of(2)
  end

  TARGETS.each do |key, id|
    test "allow a visible #{key} of the project" do
      assert_nothing_raised { authorize({ key => id.to_s }, project: Project.find(1), user: @member) }
    end

    test "allow a visible #{key} of any project when no project is given" do
      assert_nothing_raised { authorize({ key => id }, user: @member) }
    end

    test "refuse a #{key} of another project" do
      assert_refused({ key => id }, project: Project.find(2), user: member_of(1, 2))
    end

    test "refuse a #{key} the user may not view" do
      assert_refused({ key => id }, user: @stranger)
      assert_refused({ key => id }, project: Project.find(1), user: @stranger)
    end

    test "refuse an unknown or malformed #{key}" do
      [ 999_999, "999999", "abc" ].each { |value| assert_refused({ key => value }, user: @member) }
    end
  end

  test "ignore blank ids" do
    assert_nothing_raised { authorize({ change_id: "", changeset_id: nil }, user: @stranger) }
  end

  test "refuse all ids when one of them is not allowed" do
    assert_refused(TARGETS.merge(attachment_id: 999_999), user: @member)
  end

  test "refuse a changeset of a repository the user may not browse" do
    user = member_of(1, permissions: %i[view_issues])
    assert_refused({ changeset_id: 100 }, user: user)
    assert_refused({ change_id: 1 }, user: user)
  end

  test "refuse an attachment of a private issue the user may not view" do
    Attachment.find(1).container.update_columns(is_private: true, author_id: 1, assigned_to_id: nil)
    assert_refused({ attachment_id: 1 }, user: @member)
  end

  test "refuse an attachment that belongs to no project, even to its author" do
    Attachment.find(1).update_columns(container_id: nil, container_type: nil, author_id: @member.id)
    assert_refused({ attachment_id: 1 }, user: @member)
  end

  private

  def authorize(ids, user:, project: nil)
    CodeReviewTarget.authorize!(ids, project: project, user: user)
  end

  def assert_refused(ids, **options)
    assert_raises(::Unauthorized, ids.inspect) { authorize(ids, **options) }
  end
end
