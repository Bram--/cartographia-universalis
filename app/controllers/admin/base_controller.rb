# frozen_string_literal: true

class Admin::BaseController < ApplicationController
  layout "admin"
  before_action :require_login

  private

  def require_login
    redirect_to admin_login_path, alert: "Please log in" unless current_user
  end

  def logged_in?
    current_user.present?
  end
  helper_method :logged_in?

  def current_user
    @current_user ||= AdminUser.find_by(id: session[:admin_user_id])
  end
  helper_method :current_user
end
