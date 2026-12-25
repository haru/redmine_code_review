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

RedmineApp::Application.routes.draw do
  # map.connect 'projects/:id/code_review/:action', :controller => 'code_review'
  get "code_reviews/:id", to: "code_reviews#show"
  patch "code_reviews/:id", to: "code_reviews#update"
  delete "code_reviews/:id", to: "code_reviews#destroy"
  post "code_reviews/:id/reply", to: "code_reviews#reply"
  get "code_review_assignments/:id", to: "code_review_assignments#show"
  match "projects/:id/code_review/:action", controller: "code_review", via: [ :get, :post ]
  match "projects/:id/code_review_settings/:action", controller: "code_review_settings", via: [ :get, :post, :put, :patch ]
end
