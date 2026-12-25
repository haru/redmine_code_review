# Code Review plugin for Redmine
# Copyright (C) 2009-  Haruyuki Iida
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
require "redmine"
$LOAD_PATH.unshift "#{File.dirname(__FILE__)}/lib"

require_relative "version"
require "code_review_application_hooks"
require "code_review_change_patch"
require "code_review_changeset_patch"
require "code_review_issue_patch"
require "code_review_issue_hooks"
require "code_review_projects_helper_patch"
require "code_review_attachment_patch"

Redmine::Plugin.register :redmine_code_review do
  name "Redmine Code Review plugin"
  author "Haruyuki Iida"
  author_url "http://twitter.com/haru_iida"
  url "http://www.redmine.org/plugins/redmine_code_review" if respond_to?(:url)
  description "This is a Code Review plugin for Redmine"
  version RedmineCodeReview::VERSION
  requires_redmine version_or_higher: "6.0.0"

  project_module :code_review do
    permission :view_code_review, { code_review: [ :update_diff_view, :update_attachment_view, :update_revisions_view, :index ],
                                    code_reviews: [ :show ], code_review_assignments: [ :show ] }, { read: true }
    permission :add_code_review, { code_review: [ :new, :forward_to_revision, :preview ], code_reviews: [ :reply ] }, require: :member
    permission :edit_code_review, { code_reviews: [ :update ] }, require: :member
    permission :delete_code_review, { code_reviews: [ :destroy ] }, require: :member
    permission :assign_code_review, { code_review: [ :assign ] }, require: :member
    permission :code_review_setting, { code_review_settings: [ :show, :update, :add_filter, :edit_filter, :sort ] }, require: :member
  end

  menu :project_menu, :code_review, { controller: "code_review", action: "index" }, caption: :code_reviews,
                                                                                          if: Proc.new { |project|
                                                                                            setting = CodeReviewProjectSetting.find_or_create(project)
                                                                                            project.repository != nil and setting and !setting.hide_code_review_tab
                                                                                          }, after: :repository

  Redmine::WikiFormatting::Macros.register do
    desc "This is my macro link to code review"
    macro :review do |_obj, args|
      return nil if args.length == 0
      review_id = args[0].to_i
      return nil if review_id == 0
      review = CodeReview.find(review_id)
      return nil unless review
      link_to(l(:label_review) + "#" + review.id.to_s, controller: "code_reviews", action: "show", id: review.id)
    end
  end
end
