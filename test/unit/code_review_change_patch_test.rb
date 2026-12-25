# Code Review plugin for Redmine
# Copyright (C) 2009-2012  Haruyuki Iida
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

class CodeReviewChangePatchTest < ActiveSupport::TestCase
  fixtures :code_reviews, :projects, :users, :repositories, :changesets, :changes, :issues, :issue_statuses, :enumerations, :issue_categories, :trackers, :enabled_modules, :members, :member_roles, :roles, :projects_trackers

  include CodeReviewAccessHelpers

  def setup
    User.current = User.find(1)
  end

  def test_review_count
    change = Change.find(2)
    assert_equal(2, change.review_count)
  end

  def test_open_review_count
    change = Change.find(2)
    assert_equal(2, change.open_review_count)
    issue = Issue.find(1)
    issue.status_id = 5
    issue.save
    change = Change.find(2)
    assert_equal(1, change.open_review_count)
  end

  def test_closed_review_count
    change = Change.find(2)
    assert_equal(0, change.closed_review_count)
    issue = Issue.find(1)
    issue.status_id = 5
    issue.save
    change = Change.find(2)
    assert_equal(1, change.closed_review_count)
  end

  def test_assignment_count
    change = FactoryBot.create(:change)
    assert_equal(0, change.assignment_count)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    assert_equal(1, change.assignment_count)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    assert_equal(2, change.assignment_count)
  end

  def test_open_assignment_count
    change = FactoryBot.create(:change)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    assert_equal(4, change.open_assignment_count)
    close_status = IssueStatus.find(5)
    change.code_review_assignments[0].issue.status = close_status
    assert_equal(3, change.open_assignment_count)
    change.code_review_assignments[2].issue.status = close_status
    assert_equal(2, change.open_assignment_count)
  end

  def test_closed_assignment_count
    change = FactoryBot.create(:change)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    change.code_review_assignments << FactoryBot.create(:code_review_assignment)
    assert_equal(0, change.closed_assignment_count)
    close_status = IssueStatus.find(5)
    change.code_review_assignments[0].issue.status = close_status
    assert_equal(1, change.closed_assignment_count)
    change.code_review_assignments[2].issue.status = close_status
    assert_equal(2, change.closed_assignment_count)
  end

  context "open_assignments" do
    should "return empty array if change has no assignments." do
      change = create(:change)
      assert_equal(0, change.open_assignments.length)
    end

    should "return empty array if change has no open assignments" do
      change = create(:change)
      change.code_review_assignments << create(:code_review_assignment)
      change.code_review_assignments << create(:code_review_assignment)
      close_status = IssueStatus.find(5)
      change.code_review_assignments.each { |assignments|
        assignments.issue.status = close_status
      }
      assert_equal(0, change.open_assignments.length)
    end

    should "return 2 assignments if change has 2 open assignments" do
      change = create(:change)
      change.code_review_assignments << create(:code_review_assignment)
      change.code_review_assignments << create(:code_review_assignment)
      change.code_review_assignments << create(:code_review_assignment)
      close_status = IssueStatus.find(5)
      change.code_review_assignments[0].issue.status = close_status

      assert_equal(2, change.open_assignments.length)
    end

    should "return 2 assignments if change has 2 open assignments which are assigned to user_id 1" do
      change = create(:change)
      change.code_review_assignments << create(:code_review_assignment)
      change.code_review_assignments << create(:code_review_assignment)
      change.code_review_assignments << create(:code_review_assignment)
      change.code_review_assignments << create(:code_review_assignment)
      close_status = IssueStatus.find(5)
      change.code_review_assignments[0].issue.status = close_status
      change.code_review_assignments[0].issue.assigned_to_id = 1
      change.code_review_assignments[1].issue.assigned_to_id = 1
      change.code_review_assignments[2].issue.assigned_to_id = 1
      change.code_review_assignments[3].issue.assigned_to_id = 2
      assert_equal(2, change.open_assignments(1).length)
    end
  end

  context "for a user who may not view some of the tickets" do
    setup do
      User.current = member_of(1)
      @change = create(:change)
      @visible = Issue.generate!(project: Project.find(1))
      @hidden = Issue.generate!(project: Project.find(1), is_private: true)
      @closed_hidden = Issue.generate!(project: Project.find(1), is_private: true, status: IssueStatus.find(5))
    end

    should "count and list the reviews of visible tickets only" do
      [ @visible, @hidden, @closed_hidden ].each do |issue|
        create(:code_review, project: Project.find(1), change: @change, issue: issue)
      end
      change = Change.find(@change.id)
      assert_equal 1, change.review_count
      assert_equal [ @visible.id ], change.open_reviews.map(&:issue_id)
      assert_equal 1, change.open_review_count
      assert_empty change.closed_reviews
      assert_equal 0, change.closed_review_count
    end

    should "count and list the assignments of visible tickets only" do
      [ @visible, @hidden, @closed_hidden ].each do |issue|
        create(:code_review_assignment, change_id: @change.id, issue: issue)
      end
      change = Change.find(@change.id)
      assert_equal 1, change.assignment_count
      assert_equal [ @visible.id ], change.open_assignments.map(&:issue_id)
      assert_equal 1, change.open_assignment_count
      assert_equal 0, change.closed_assignment_count
    end
  end
end
