# Code Review plugin for Redmine
# Copyright (C) 2010  Haruyuki Iida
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

class CodeReviewAssignmentTest < ActiveSupport::TestCase
  fixtures :code_review_assignments, :issues, :issue_statuses,
    :projects, :trackers, :projects_trackers, :users, :members, :repositories,
    :enumerations, :enabled_modules, :journals, :journal_details, :roles, :member_roles

  include CodeReviewAccessHelpers

  def setup
    @assignment = CodeReviewAssignment.new
  end

  context "project" do
    setup do
      @issue = Issue.generate!(project: Project.find(1))
      @assignment.issue = @issue
    end

    should "be the project of the change's repository" do
      @assignment.change = create(:change)
      move_issue(@issue, 2)
      assert_equal @assignment.change.changeset.repository.project, @assignment.project
    end

    should "be the project of the changeset's repository" do
      @assignment.changeset = create(:changeset)
      move_issue(@issue, 2)
      assert_equal @assignment.changeset.repository.project, @assignment.project
    end

    should "be the project of the attachment" do
      @assignment.attachment = create(:attachment, container: Issue.generate!(project: Project.find(1)))
      move_issue(@issue, 2)
      assert_equal Project.find(1), @assignment.project
    end

    should "be the project the issue was created in when nothing else is linked" do
      move_issue(@issue, 2)
      move_issue(@issue, 3)
      assert_equal Project.find(1), @assignment.project
    end

    should "be the project of the issue when it has never moved" do
      assert_equal Project.find(1), @assignment.project
    end

    should "be nil when the project the issue was created in no longer exists" do
      move_issue(@issue, 2)
      JournalDetail.where(prop_key: "project_id").update_all(old_value: "999999")
      assert_nil @assignment.project
    end
  end

  def move_issue(issue, project_id)
    issue = Issue.find(issue.id)
    issue.init_journal(User.find(1))
    issue.project = Project.find(project_id)
    issue.save!
    @assignment.issue = issue
  end

  context "is_closed?" do
    should "return false if assignment issue is not closed." do
      @assignment.issue = Issue.new
      assert_not @assignment.is_closed?
    end

    should "return true if assignment issue is closed." do
      @assignment.issue = Issue.new
      @assignment.issue.status = IssueStatus.find(5)
      assert @assignment.is_closed?
    end
  end

  context "path" do
    should "return nil if file_path is nil." do
      @assignment.file_path = nil
      assert_nil @assignment.path
    end

    should "return aaa if file_path is aaa" do
      @assignment.file_path = "aaa"
      assert_equal("aaa", @assignment.path)
    end
  end

  context "revision" do
    should "return '123' if rev is '123'" do
      @assignment.rev = "123"
      assert_equal("123", @assignment.revision)
    end

    should "return '456' if rev is nil and changeset.revision is '456'" do
      changeset = Changeset.new
      changeset.revision = "456"
      @assignment.rev = nil
      @assignment.changeset = changeset
      assert_equal("456", @assignment.revision)
    end

    should "return nil if rev and chageset are nil" do
      @assignment.rev = nil
      @assignment.changeset = nil
      assert_nil(@assignment.revision)
    end
  end

  context "create_with_changeset" do
    setup do
      @project = Project.find(1)
      @setting = CodeReviewProjectSetting.find_or_create(@project)
      @setting.auto_assign_settings.author_id = 1
      @setting.assignment_tracker_id = @project.trackers[0].id
      @setting.save!
    end
    should "create new assignment" do
      @setting.auto_assign_settings.description = "aaa bbb"
      @setting.save!
      count = CodeReviewAssignment.all.length
      changeset = Changeset.new(repository: @project.repository, revision: "5000", comments: "foo")
      assignment = CodeReviewAssignment.create_with_changeset(changeset)
      assert_equal(count + 1, CodeReviewAssignment.all.length)
      assert_equal("aaa bbb", assignment.issue.description)
    end

    should "create new assignment with keyword replacement." do
      @setting.auto_assign_settings.subject = "123 $REV $COMMENTS 456"
      @setting.auto_assign_settings.description = "aaa $REV $COMMENTS bbb"
      @setting.save!
      changeset = Changeset.new(repository: @project.repository, revision: "5001", comments: "foo")
      assignment = CodeReviewAssignment.create_with_changeset(changeset)
      assert_equal("aaa 5001 foo bbb", assignment.issue.description)
      assert_equal("123 5001 foo 456", assignment.issue.subject)
    end
  end

  context "visible?" do
    should "follow the visibility of the ticket" do
      user = member_of(1)
      issue = Issue.generate!(project: Project.find(1))
      @assignment.issue = issue
      assert @assignment.visible?(user)
      issue.update_columns(is_private: true)
      assert_not @assignment.visible?(user)
    end

    should "be false without a ticket" do
      assert_not @assignment.visible?(User.find(1))
    end
  end
end
