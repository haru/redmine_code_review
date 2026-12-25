# Code Review plugin for Redmine
# Copyright (C) 2010-2018  Haruyuki Iida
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

require "simplecov"
require "simplecov-cobertura"

SimpleCov.formatter = SimpleCov::Formatter::MultiFormatter.new([
  SimpleCov::Formatter::CoberturaFormatter,
  SimpleCov::Formatter::HTMLFormatter
])

SimpleCov.start do
  root File.expand_path(File.dirname(__FILE__) + "/..")
  add_filter "/test/"
  add_filter "lib/tasks"

  add_group "Controllers", "app/controllers"
  add_group "Models", "app/models"
  add_group "Helpers", "app/helpers"

  add_group "Plugin Features", "lib/redmine_ai_helper"
end

require File.expand_path(File.dirname(__FILE__) + "/../../../test/test_helper")

require "factory_bot"
require "shoulda"

ActiveSupport.on_load(:active_support_test_case) { include FactoryBot::Syntax::Methods }

FactoryBot::SyntaxRunner.class_eval do
  include ActionDispatch::TestProcess
  include ActiveSupport::Testing::FileFixtures
end

include ActionDispatch::TestProcess

fixtures = []
Dir.chdir(File.dirname(__FILE__) + "/fixtures/") do
  fixtures = Dir.glob("*.yml").map { |s| s.gsub(/.yml$/, "") }
end
ActiveRecord::FixtureSet.create_fixtures(File.dirname(__FILE__) + "/fixtures/", fixtures)

include ActiveSupport::Testing::FileFixtures

# Ensure that we are using the temporary fixture path
# ngines::Testing.set_fixture_path

# Mock out a file
def mock_file
  file = "a_file.png"
  file.stubs(:size).returns(32)
  file.stubs(:original_filename).returns("a_file.png")
  file.stubs(:content_type).returns("image/png")
  file.stubs(:read).returns(false)
  file
end

def uploaded_test_file(name, mime)
  fixture_file_upload(Rails.root.to_s + "/test/fixtures/files/#{name}", mime, true)
end

FactoryBot.define do
  factory :attachment do
    container {
      Issue.find(1)
    }
    file {
      uploaded_test_file("hg-export.diff", "text/plain")
    }
    author {
      User.find(1)
    }
  end

  factory :repository do
    project_id { 1 }
    url { "file:///#{Rails.root.join("tmp/test/subversion_repository")}" }
    root_url { "file:///#{Rails.root.join("tmp/test/subversion_repository")}" }
    password { "" }
    login { "" }
    type {
      scm = "Subversion"
      unless Setting.enabled_scm.include?(scm)
        Setting.enabled_scm << scm
      end
      scm
    }
    is_default { true }
  end

  factory :changeset do
    sequence(:revision, 1000)
    committed_on {
      Time.zone.today
    }
    # association :repository
    repository {
      scm = "Subversion"
      unless Setting.enabled_scm.include?(scm)
        Setting.enabled_scm << scm
      end
      Repository.find(10)
    }
  end

  factory :change do
    action {
      "A"
    }
    sequence(:path) { |n|
      "test/dir/aaa#{n}"
    }
    changeset {
      FactoryBot.create(:changeset)
    }
  end

  factory :code_review_assignment do
    issue_id { 1 }
  end

  factory :issue do
    project_id { 1 }
    tracker_id { 1 }
    subject { "hoge" }
    author {
      User.find(1)
    }
    due_date { nil }
  end

  factory :code_review do
    issue_id { 1 }
    updated_by_id { 1 }
    line { 10 }
    action_type { "diff" }
  end

  factory :code_review_project_setting do
    project_id { 1 }
    tracker_id { 1 }
    assignment_tracker_id { 1 }
  end

  factory :enabled_module
end

# Assertions for the "no inline scripts in views" rule (ADR 0005): the plugin's views
# carry no inline scripts or event handlers; values travel in `data-cr-*` attributes
# (see docs/inline-javascript-in-views.md). The only script left is the one
# `wikitoolbar_for` writes.
module CodeReviewMarkupAssertions
  def assert_no_inline_script(html)
    doc = Nokogiri::HTML.fragment(html)
    scripts = doc.css("script").reject { |s| s.text.include?("jsToolBar") }
    assert_empty scripts.map(&:to_html), "unexpected inline <script>"
    handlers = doc.css("*").flat_map { |el| el.attribute_nodes.map(&:name) }.grep(/\Aon/i)
    assert_empty handlers, "unexpected on* attributes"
  end

  # Returns the element carrying data-cr-init="<name>" and fails when absent.
  def cr_marker(html, name)
    el = Nokogiri::HTML.fragment(html).at_css("[data-cr-init='#{name}']")
    assert_not_nil el, "no data-cr-init=#{name} marker"
    el
  end

  def cr_actions(html)
    Nokogiri::HTML.fragment(html).css("[data-cr-action]").map { |el| el["data-cr-action"] }
  end
end

ActiveSupport.on_load(:active_support_test_case) { include CodeReviewMarkupAssertions }

# Users and review targets for the access control tests.
module CodeReviewAccessHelpers
  REVIEW_PERMISSIONS = %i[view_issues add_issues browse_repository view_changesets view_code_review add_code_review
                          edit_code_review delete_code_review assign_code_review].freeze

  # Creates a user who is a member of the given projects only.
  def member_of(*project_ids, permissions: REVIEW_PERMISSIONS)
    user = User.generate!
    role = Role.generate!(permissions: permissions)
    project_ids.each { |id| User.add_to_project(user, Project.find(id), role) }
    user
  end

  # A change in a new repository of the project.
  def create_change_in(project, comments: "Secret comment", path: "/secret/path.rb")
    Setting.enabled_scm = Setting.enabled_scm | [ "Subversion" ]
    url = "file:///#{Rails.root.join('tmp/test/subversion_repository')}"
    repository = Repository::Subversion.create!(project: project, identifier: "access#{project.id}", url: url, root_url: url)
    changeset = FactoryBot.create(:changeset, repository: repository, comments: comments)
    FactoryBot.create(:change, changeset: changeset, path: path)
  end
end
